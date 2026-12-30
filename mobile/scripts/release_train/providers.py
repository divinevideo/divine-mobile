"""Small explicit store clients. Never retry a mutation after an ambiguous response.

Google Play drafts are the only exception, because nothing in an uncommitted
edit is released: see Play.edit and Play._stage_bundle.
"""

from __future__ import annotations

import base64
import hashlib
import http.client
import io
import json
import logging
import lzma
import re
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile
import zlib
from pathlib import Path

from release_train.coordinator import (
    resolve_store_submission_target,
    version_ack_key,
)

APP_ID = "6747959501"
PACKAGE = "co.openvine.app"
PLAY_EDIT_RETRY_DELAYS = (5, 15, 30)
# Wear OS bundles share the package and use version codes from here up
# (mobile/android/wear/build.gradle.kts).
WEAR_VERSION_CODE_OFFSET = 1_000_000_000


class ProviderError(RuntimeError):
    def __init__(self, message, *, diagnostic=None):
        super().__init__(message)
        # Provider response details are private diagnostic data, never log text.
        self.diagnostic = diagnostic


class ResponseUnavailable(ProviderError):
    """No usable response arrived. A write may have succeeded."""


class BeforeStoreMutationError(ProviderError):
    """Preparation failed before any submission or publication write was attempted."""


class InvalidAndroidBundleError(BeforeStoreMutationError):
    """A bundle failed its Flutter library check."""


class DeferredReview(ProviderError):
    pass


class ConsoleReviewRequired(ProviderError):
    """Google Play requires manual review submission from Play Console."""


class NotFound(ProviderError):
    pass


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def validate_artifact_url(url, *, authenticated=False):
    error = (
        "Unexpected authenticated artifact origin" if authenticated
        else "Unexpected signed artifact origin"
    )
    if not isinstance(url, str):
        raise ProviderError(error)
    try:
        parsed = urllib.parse.urlsplit(url)
        port = parsed.port
    except ValueError:
        raise ProviderError(error) from None
    host = parsed.hostname or ""
    if (
        parsed.scheme != "https"
        or parsed.username is not None
        or parsed.password is not None
        or port not in {None, 443}
    ):
        raise ProviderError(error)
    if authenticated:
        if host not in {"api.codemagic.io", "codemagic.io"} or not parsed.path.startswith("/artifacts/"):
            raise ProviderError(error)
    elif host not in {"codemagic.io", "storage.googleapis.com"} and not host.endswith(
        (".codemagic.io", ".storage.googleapis.com")
    ):
        raise ProviderError(error)


class ArtifactRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        validate_artifact_url(newurl)
        # A signed storage URL may be returned by the authenticated provider.
        # No provider credentials accompany that redirect, including same-origin.
        return urllib.request.Request(newurl, method="GET")


def request_json(method, url, headers=None, body=None, *, timeout=60):
    headers = dict(headers or {})
    if isinstance(body, bytes):
        data = body
    elif body is not None:
        data = json.dumps(body).encode()
        headers["Content-Type"] = "application/json"
    else:
        data = None
    request = urllib.request.Request(url, headers=headers, data=data, method=method)
    try:
        with urllib.request.build_opener(NoRedirect).open(
            request, timeout=timeout
        ) as response:
            raw = response.read()
            if not raw and method == "GET":
                raise ProviderError("Provider returned an empty response")
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        status = error.code
        try:
            raw = error.read(100000)
        except (OSError, http.client.HTTPException):
            # A cut-off error body still has a status; diagnose without it.
            raw = b""
        error.close()
        diagnostic = None
        try:
            payload = json.loads(raw)
            if isinstance(payload, dict) and isinstance(payload.get("error"), dict):
                detail = payload["error"]
                reasons = [
                    d.get("reason")
                    for d in detail.get("details", []) + detail.get("errors", [])
                    if isinstance(d, dict)
                ]
                # Retain only error fields; no headers, request bodies or metadata.
                diagnostic = {
                    "code": status,
                    "status": str(detail.get("status", ""))[:100],
                    "message": str(detail.get("message", ""))[:2000],
                    "reasons": [r[:100] for r in reasons if isinstance(r, str)][:20],
                }
            elif isinstance(payload, dict) and isinstance(payload.get("errors"), list):
                # Apple App Store Connect error envelope: {"errors": [{"status", "code", "title", "detail"}]}
                apple_errors = [e for e in payload["errors"] if isinstance(e, dict)]
                codes = [
                    str(e.get("code", ""))[:100]
                    for e in apple_errors
                    if isinstance(e.get("code"), str) and e.get("code")
                ]
                titles = [
                    str(e.get("title", ""))[:200]
                    for e in apple_errors
                    if isinstance(e.get("title"), str) and e.get("title")
                ]
                details = [
                    str(e.get("detail", ""))[:500]
                    for e in apple_errors
                    if isinstance(e.get("detail"), str) and e.get("detail")
                ]
                reasons = codes
                diagnostic = {
                    "code": status,
                    "status": str(apple_errors[0].get("status", status))[:100] if apple_errors else str(status),
                    "message": "; ".join(details or titles)[:2000],
                    "reasons": codes[:20],
                }
            else:
                reasons = []
        except (ValueError, TypeError, AttributeError):
            reasons = []
        if (
            status == 400
            and urllib.parse.urlsplit(url).hostname == "androidpublisher.googleapis.com"
            and diagnostic
            and "Changes cannot be sent for review automatically." in diagnostic["message"]
            and "changesNotSentForReview" in diagnostic["message"]
        ):
            raise ConsoleReviewRequired(
                "Google Play requires review submission from Play Console; "
                "inspect pending or rejected changes before retrying. "
                "Its required commit parameter is changesNotSentForReview=true.",
                diagnostic=diagnostic,
            ) from None
        if "CHANGES_ALREADY_IN_REVIEW" in reasons:
            raise DeferredReview("CHANGES_ALREADY_IN_REVIEW", diagnostic=diagnostic) from None
        if (status == 410 or status >= 500) and diagnostic is None:
            # Expired artifacts and gateway errors can return an empty or
            # non-JSON error body.
            diagnostic = {"code": status}
        if status == 404:
            raise NotFound("Provider resource not found (HTTP 404)", diagnostic=diagnostic) from None
        raise ProviderError(
            f"Provider request failed (HTTP {status}); inspect credentials, agreements, metadata or rate limits",
            diagnostic=diagnostic,
        ) from None
    except (OSError, ValueError, urllib.error.URLError, http.client.HTTPException) as error:
        timed_out = isinstance(error, TimeoutError) or isinstance(
            getattr(error, "reason", None), TimeoutError
        )
        detail = "Provider request timed out" if timed_out else "Provider response unavailable"
        raise ResponseUnavailable(
            detail + "; reconcile any mutation before retrying"
        ) from None


def b64(value):
    return base64.urlsafe_b64encode(value).rstrip(b"=").decode()


def signed_jwt(key, header, payload):
    """OpenSSL keeps private keys out of argv, logs and inherited environment."""
    text = (
        b64(json.dumps(header, separators=(",", ":")).encode())
        + "."
        + b64(json.dumps(payload, separators=(",", ":")).encode())
    )
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "key.pem"
        path.write_text(key.replace("\\n", "\n"))
        path.chmod(0o600)
        result = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", str(path)],
            input=text.encode(),
            capture_output=True,
            check=False,
        )
        if result.returncode:
            raise ProviderError("Could not sign provider authentication token")
        signature = result.stdout
    if header["alg"] == "ES256":
        # OpenSSL returns DER SEQUENCE(INTEGER r, INTEGER s); JWT uses fixed raw r||s.
        if signature[0] != 48 or signature[2] != 2:
            raise ProviderError("Invalid ECDSA signature")
        size = signature[3]
        r = signature[4 : 4 + size]
        position = 4 + size
        if signature[position] != 2:
            raise ProviderError("Invalid ECDSA signature")
        s = signature[position + 2 : position + 2 + signature[position + 1]]
        signature = r.lstrip(b"\0").rjust(32, b"\0") + s.lstrip(b"\0").rjust(32, b"\0")
        if len(signature) != 64:
            raise ProviderError("Invalid ECDSA signature length")
    return text + "." + b64(signature)


def apple_token(env):
    now = int(time.time())
    return signed_jwt(
        env["APP_STORE_CONNECT_PRIVATE_KEY"],
        {"alg": "ES256", "kid": env["APP_STORE_CONNECT_KEY_ID"], "typ": "JWT"},
        {
            "iss": env["APP_STORE_CONNECT_ISSUER_ID"],
            "iat": now,
            "exp": now + 1190,
            "aud": "appstoreconnect-v1",
        },
    )


def play_token(credentials, request=request_json):
    credentials = json.loads(credentials)
    now = int(time.time())
    assertion = signed_jwt(
        credentials["private_key"],
        {"alg": "RS256", "typ": "JWT"},
        {
            "iss": credentials["client_email"],
            "scope": "https://www.googleapis.com/auth/androidpublisher",
            "aud": "https://oauth2.googleapis.com/token",
            "iat": now,
            "exp": now + 3500,
        },
    )
    body = urllib.parse.urlencode(
        {
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": assertion,
        }
    ).encode()
    result = request(
        "POST",
        "https://oauth2.googleapis.com/token",
        {"Content-Type": "application/x-www-form-urlencoded"},
        body,
    )
    if not result.get("access_token"):
        raise ProviderError("Play authentication returned no access token")
    return result["access_token"]


def verify_flutter_libraries(source):
    """Check a signed AAB on disk or the exact payload prepared for retry."""
    # ELF class and e_machine. A directory can exist solely for a native plugin.
    targets = {"armeabi-v7a": (1, 40), "arm64-v8a": (2, 183), "x86_64": (2, 62)}
    # zipfile can turn a failed disk read or seek into BadZipFile. Read
    # first so only errors in the bytes permanently disqualify a build.
    contents = io.BytesIO(source if isinstance(source, bytes) else Path(source).read_bytes())
    try:
        with zipfile.ZipFile(contents) as bundle:
            for abi, (elf_class, machine) in targets.items():
                for library in ("libflutter.so", "libapp.so"):
                    name = f"base/lib/{abi}/{library}"
                    try:
                        with bundle.open(name) as stream:
                            header = stream.read(64)
                    except KeyError:
                        raise InvalidAndroidBundleError(f"Missing Android library: {name}") from None
                    except (RuntimeError, EOFError, OSError, zlib.error, lzma.LZMAError):
                        # These reads are from memory. A bzip2 decoder can
                        # report bad compressed data as OSError.
                        raise InvalidAndroidBundleError(f"Unreadable Android library: {name}") from None
                    if (
                        len(header) < (52 if elf_class == 1 else 64)
                        or header[:6] != b"\x7fELF" + bytes([elf_class, 1])
                        or int.from_bytes(header[16:18], "little") != 3  # ET_DYN
                        or int.from_bytes(header[18:20], "little") != machine
                    ):
                        raise InvalidAndroidBundleError(f"Invalid Android library for {abi}: {name}")
    except (zipfile.BadZipFile, NotImplementedError, ValueError, OverflowError):
        # The central directory itself can require an unsupported extractor
        # version or contain a malformed filename or ZIP64 offset.
        raise InvalidAndroidBundleError("Unreadable Android app bundle") from None


def verify_bundle(path, digest):
    if not isinstance(digest, str) or not re.fullmatch("[0-9a-f]{64}", digest):
        raise ProviderError("Missing build-recorded AAB digest")
    try:
        raw = path if isinstance(path, bytes) else Path(path).read_bytes()
    except OSError:
        raise ProviderError(
            "Retained signed AAB is missing or expired; queue stopped"
        ) from None
    if hashlib.sha256(raw).hexdigest() != digest:
        raise ProviderError(
            "Retained signed AAB digest differs from build-recorded identity; queue stopped"
        )
    return raw


class Play:
    def __init__(self, token, request=request_json, sleep=time.sleep):
        self.request = request
        self.sleep = sleep
        self.headers = {"Authorization": "Bearer " + token}
        self.base = (
            "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/"
            + PACKAGE
        )

    def call(self, method, path, body=None):
        try:
            return self.request(method, self.base + path, self.headers, body)
        except DeferredReview:
            raise
        except ProviderError as error:
            # Fixed operation labels locate failures without exposing edit IDs.
            operation = (
                "commit edit" if ":commit" in path else
                "validate edit" if ":validate" in path else
                "internal track" if path.endswith("/tracks/internal") else
                "production track" if path.endswith("/tracks/production") else
                "bundle inventory" if path.endswith("/bundles") else
                "track inventory" if path.endswith("/tracks") else "edit"
            )
            error_cls = (
                ConsoleReviewRequired
                if isinstance(error, ConsoleReviewRequired)
                else ProviderError
            )
            raise error_cls(
                f"Google Play {operation} failed: {error}", diagnostic=error.diagnostic
            ) from None

    def release_states(self):
        """Return successful review reads and per-track errors without an edit."""
        states, errors = {}, {}
        for track in ["internal", "production"]:
            try:
                result = self.call("GET", f"/tracks/{track}/releases")
                if not isinstance(result, dict) or (
                    result and not isinstance(result.get("releases"), list)
                ):
                    raise ProviderError("Malformed Google Play release-state response")
                states[track] = result.get("releases", [])
            except ProviderError as error:
                errors[track] = error.diagnostic or {"message": str(error)}
        return states, errors

    def release_statuses(self):
        """Normalize actual availability, keeping independent track read failures."""
        raw, errors = self.release_states()
        result = {}
        known = {"DRAFT", "NOT_SENT_FOR_REVIEW", "IN_REVIEW",
                 "APPROVED_NOT_PUBLISHED", "NOT_APPROVED", "PUBLISHED"}
        for track, releases in raw.items():
            try:
                normalized = []
                for release in releases:
                    if not isinstance(release, dict) or release.get("track") != track:
                        raise ProviderError("Malformed Google Play release identity")
                    state = release.get("releaseLifecycleState")
                    if (not isinstance(state, str) or not state.startswith("RELEASE_LIFECYCLE_STATE_")
                            or state.removeprefix("RELEASE_LIFECYCLE_STATE_") not in known):
                        raise ProviderError("Unknown Google Play release lifecycle state")
                    state = state.removeprefix("RELEASE_LIFECYCLE_STATE_")
                    artifacts = release.get("activeArtifacts", [])
                    if not isinstance(artifacts, list) or any(
                        not isinstance(a, dict) or type(a.get("versionCode")) is not int
                        or not 0 < a["versionCode"] <= 2100000000 for a in artifacts
                    ):
                        raise ProviderError("Malformed Google Play release artifacts")
                    numbers = sorted({a["versionCode"] for a in artifacts})
                    if not numbers and state in {"PUBLISHED", "NOT_APPROVED"}:
                        raise ProviderError("Google Play release has no active artifacts")
                    normalized.append({"state": state, "numbers": numbers})
                result[track] = normalized
            except ProviderError as error:
                errors[track] = {"message": str(error)}
        return result, errors

    def diagnose_upload(self, *, notes):
        """Validate retained notes against an existing bundle; never commit/upload."""
        from release_train.release_notes import PLAY_LOCALES, validate_localizations

        notes = validate_localizations(notes, limit=500, required=PLAY_LOCALES)
        report = {"stage": "inventory review states"}
        edit = None
        try:
            report["release_states"], report["release_state_errors"] = self.release_states()
            report["stage"] = "create temporary edit"
            edit = self.edit()
            report["stage"] = "inventory tracks"
            tracks = self.call("GET", f"/edits/{edit}/tracks")["tracks"]
            report["tracks"] = {
                track["track"]: [
                    {"status": release["status"], "versionCodes": release.get("versionCodes", [])}
                    for release in track.get("releases", [])
                ] for track in tracks
            }
            report["stage"] = "inventory bundles"
            report["bundles"] = sorted(int(bundle["versionCode"]) for bundle in
                                       self.call("GET", f"/edits/{edit}/bundles").get("bundles", []))
            report["stage"] = "validate current edit"
            self.call("POST", f"/edits/{edit}:validate")
            internal = [int(code) for release in report["tracks"].get("internal", [])
                        for code in release["versionCodes"]]
            if not internal:
                raise ProviderError("No existing internal bundle available to validate retained notes")
            report["notes_validation_build"] = max(internal)
            report["stage"] = "set retained notes in temporary edit"
            self.track(edit, "internal", max(internal), notes=notes)
            report["stage"] = "validate retained notes"
            self.call("POST", f"/edits/{edit}:validate")
            report["stage"] = "complete"
        except ProviderError as error:
            report["error"] = error.diagnostic or {"message": str(error)}
        finally:
            if edit is not None:
                try:
                    self.call("DELETE", f"/edits/{edit}")
                except ProviderError as error:
                    report["cleanup_error"] = str(error)
        return report

    def edit(self):
        """Open an edit, waiting out short Google outages (HTTP 5xx).

        Retrying is safe: an open edit is a private draft, and a new one
        invalidates any edit a failed request left behind.
        """
        for delay in PLAY_EDIT_RETRY_DELAYS:
            try:
                return self._open_edit()
            except ProviderError as error:
                if (error.diagnostic or {}).get("code", 0) < 500:
                    raise
            self.sleep(delay)
        return self._open_edit()

    def _open_edit(self):
        reply = self.call("POST", "/edits", {})
        edit = reply.get("id") if isinstance(reply, dict) else None
        if not isinstance(edit, str) or not edit:
            raise ProviderError("Google Play edit failed: no edit ID in the response")
        return edit

    def commit(self, edit, *, changes_not_sent_for_review=False):
        query = "changesInReviewBehavior=ERROR_IF_IN_REVIEW"
        if changes_not_sent_for_review:
            query += "&changesNotSentForReview=true"
        return self.call("POST", f"/edits/{edit}:commit?{query}")

    def tracks(self):
        edit = self.edit()
        try:
            return self.call("GET", f"/edits/{edit}/tracks")["tracks"]
        finally:
            self.call("DELETE", f"/edits/{edit}")

    def track(self, edit, track, number, *, notes):
        from release_train.release_notes import PLAY_LOCALES, validate_localizations

        notes = validate_localizations(notes, limit=500, required=PLAY_LOCALES)
        return self.call(
            "PUT",
            f"/edits/{edit}/tracks/{track}",
            {
                "track": track,
                "releases": [
                    {
                        "status": "completed",
                        "versionCodes": [str(number)],
                        "releaseNotes": notes,
                    }
                ],
            },
        )

    def promote(self, number, *, notes):
        from release_train.release_notes import PLAY_LOCALES, validate_localizations

        notes = validate_localizations(notes, limit=500, required=PLAY_LOCALES)
        edit = self.edit()
        try:
            self.track(edit, "production", number, notes=notes)
            self.call("POST", f"/edits/{edit}:validate")
        except ProviderError as error:
            # An uncommitted edit cannot send a release for review. Discard it
            # without letting a cleanup failure hide the original failure.
            try:
                self.call("DELETE", f"/edits/{edit}")
            except ProviderError:
                pass
            if isinstance(error, DeferredReview):
                raise error from None
            raise BeforeStoreMutationError(
                f"{error}. Nothing was committed.", diagnostic=error.diagnostic
            ) from None
        return self.commit(edit)

    def _send_bundle(self, edit, raw):
        url = (
            "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/"
            + PACKAGE
            + f"/edits/{edit}/bundles?uploadType=media"
        )
        # Large AAB uploads need more time than small metadata requests.
        # Google recommends at least two minutes for edits.bundles.upload.
        return self.request(
            "POST",
            url,
            self.headers | {"Content-Type": "application/octet-stream"},
            raw,
            timeout=300,
        )

    def _draft_bundle(self, edit, number, digest):
        """Return this exact bundle if Play lists it, or None if it is absent.

        Raises ProviderError when the inventory is unreadable, the digest
        differs or a newer phone bundle exists.
        """
        result = self.call("GET", f"/edits/{edit}/bundles")
        bundles = result.get("bundles") if isinstance(result, dict) else None
        if not isinstance(bundles, list) or any(
            not isinstance(b, dict) or type(b.get("versionCode")) is not int for b in bundles
        ):
            raise ProviderError("Cannot verify Play draft inventory")
        current = [
            b for b in bundles if int(number) <= b["versionCode"] < WEAR_VERSION_CODE_OFFSET
        ]
        if not current:
            return None
        if (len(current) == 1 and current[0]["versionCode"] == int(number)
                and current[0].get("sha256") == digest):
            return current[0]
        raise ProviderError("Conflicting or newer bundle in Play draft")

    def _stage_bundle(self, edit, raw, number, digest):
        # No track changes or commit have been attempted. Limit recovery to
        # this draft stage and at most one additional upload of verified bytes.
        try:
            return edit, self._send_bundle(edit, raw)
        except ProviderError as error:
            detail = error.diagnostic or {}
            lost = isinstance(error, ResponseUnavailable)
            if not lost and (
                detail.get("code") != 400
                or not re.match(r"^(?:this )?edit has expired\b", detail.get("message", ""), re.I)
            ):
                raise
            first = str(error)
        try:
            return self._recover_bundle(edit, raw, number, digest, lost=lost)
        except ProviderError as stop:
            raise ProviderError(
                f"{first}. Recovery stopped: {stop}", diagnostic=stop.diagnostic
            ) from None

    def _recover_bundle(self, edit, raw, number, digest, *, lost):
        """Find a lost upload in its draft, or send it once more in a new one."""
        if lost:
            present = self._draft_bundle(edit, number, digest)
            if present is not None:
                logging.getLogger(__name__).warning(
                    "Google Play upload response was lost; the exact bundle was "
                    "found in its draft. Continuing."
                )
                return edit, present
            # Fence off a late upload before starting a replacement draft.
            self.call("DELETE", f"/edits/{edit}")

        fresh = self.edit()
        if self._draft_bundle(fresh, number, digest) is not None:
            raise ProviderError("Bundle already present outside the original Play draft")
        logging.getLogger(__name__).warning(
            "Google Play upload was lost or its draft expired; sending the same "
            "bundle once more in a new draft."
        )
        return fresh, self._send_bundle(fresh, raw)

    def upload(self, path, number, digest, *, notes, allow_console_review=False):
        from release_train.release_notes import PLAY_LOCALES, validate_localizations

        notes = validate_localizations(notes, limit=500, required=PLAY_LOCALES)
        raw = verify_bundle(path, digest)
        edit = self.edit()
        try:
            edit, bundle = self._stage_bundle(edit, raw, number, digest)
        except ProviderError as error:
            raise ProviderError("Google Play bundle upload failed: " + str(error),
                                diagnostic=error.diagnostic) from None
        if not isinstance(bundle, dict) or str(bundle.get("versionCode")) != str(number):
            raise ProviderError(
                "Uploaded AAB versionCode differs from authenticated release identity"
            )
        self.track(edit, "internal", number, notes=notes)
        try:
            return self.commit(edit)
        except ConsoleReviewRequired:
            if not allow_console_review:
                raise
            # When Google Play requires review submission from Play Console
            # (for example after a prior rejection), committing an internal
            # bundle upload with changesNotSentForReview=true still places the
            # signed AAB in the App Bundle Library and internal track without
            # sending anything for review automatically.
            result = self.commit(edit, changes_not_sent_for_review=True)
            logging.getLogger(__name__).warning(
                "Google Play internal edit committed without sending for review; "
                "submit it for review in Play Console when ready."
            )
            return result


class Apple:
    def __init__(self, token, group, request=request_json):
        self.request = request
        self.headers = {"Authorization": "Bearer " + token}
        self.group = group
        self.base = "https://api.appstoreconnect.apple.com/v1"
        self.groups = [group]

    def call(self, method, path, body=None):
        try:
            return self.request(method, self.base + path, self.headers, body)
        except (NotFound, BeforeStoreMutationError, DeferredReview):
            raise
        except ProviderError as error:
            # Fixed operation labels + validated Apple error codes locate failures
            # without exposing resource IDs or free-form provider prose.
            operation = (
                "beta localization" if "/betaBuildLocalizations" in path else
                "beta build detail" if "/buildBetaDetail" in path else
                "beta review submission" if "/betaAppReviewSubmissions" in path else
                "beta group attachment" if "/relationships/builds" in path else
                "beta group lookup" if "/betaGroups" in path else
                "version build attachment" if "/appStoreVersions/" in path and "/relationships/build" in path else
                "phased release" if "PhasedRelease" in path else
                "version localization" if "/appStoreVersionLocalizations" in path else
                "app store version" if "/appStoreVersions" in path else
                "review submission item" if "/reviewSubmissionItems" in path else
                "review submission" if "/reviewSubmissions" in path else
                "app info" if "/appInfos" in path else
                "build inventory" if path.startswith("/builds") else "request"
            )
            safe_codes = [
                code
                for code in (error.diagnostic or {}).get("reasons", [])
                if isinstance(code, str) and re.fullmatch(r"[A-Z0-9_.-]{1,100}", code)
            ]
            suffix = f" [{', '.join(safe_codes[:3])}]" if safe_codes else ""
            raise ProviderError(
                f"App Store Connect {operation} failed: {error}{suffix}",
                diagnostic=error.diagnostic,
            ) from None

    def pages(self, path):
        return self.pages_including(path)[0]

    def pages_including(self, path):
        found = []
        included = {}
        seen = set()
        while path:
            if path in seen or len(seen) >= 1000:
                raise ProviderError("Apple pagination incomplete")
            seen.add(path)
            page = self.call("GET", path)
            found.extend(page["data"])
            for resource in page.get("included", []):
                included[(resource["type"], resource["id"])] = resource
            link = page.get("links", {}).get("next")
            if link and not link.startswith(self.base + "/"):
                raise ProviderError("Unexpected Apple pagination origin")
            path = link[len(self.base) :] if link else None
        return found, included

    def beta_detail(self, build_id, included):
        if included is not None:
            return included
        return self.call("GET", "/builds/" + build_id + "/buildBetaDetail").get("data")

    def resource(self, kind, identifier=None, attributes=None, relationships=None):
        data = {"type": kind}
        if identifier:
            data["id"] = identifier
        if attributes is not None:
            data["attributes"] = attributes
        if relationships:
            data["relationships"] = relationships
        return {"data": data}

    def relationship(self, kind, identifier):
        return {"data": {"type": kind, "id": identifier}}

    def set_beta_notes(self, build, notes):
        """Update translated beta copy without submitting review or changing groups."""
        from release_train.release_notes import validate_localizations

        try:
            notes = validate_localizations(notes, limit=4000)
            localizations = self.pages("/builds/" + build["id"] + "/betaBuildLocalizations")
            required = self.localization_languages(localizations)
            notes = validate_localizations(notes, limit=4000, required=required)
        except ProviderError as error:
            raise BeforeStoreMutationError(str(error)) from None
        by_language = {note["language"]: note["text"] for note in notes}
        existing = {loc["attributes"]["locale"]: loc for loc in localizations}
        for language, text in by_language.items():
            if language in existing:
                identifier = existing[language]["id"]
                self.call(
                    "PATCH", "/betaBuildLocalizations/" + identifier,
                    self.resource("betaBuildLocalizations", identifier, {"whatsNew": text}),
                )
            else:
                self.call(
                    "POST", "/betaBuildLocalizations",
                    self.resource(
                        "betaBuildLocalizations",
                        attributes={"locale": language, "whatsNew": text},
                        relationships={"build": self.relationship("builds", build["id"])},
                    ),
                )

    def localization_languages(self, localizations):
        languages = [loc.get("attributes", {}).get("locale") for loc in localizations]
        if any(not isinstance(locale, str) or not locale for locale in languages):
            raise ProviderError("Apple localization inventory has no verifiable locale")
        if len(languages) != len(set(languages)):
            raise ProviderError("Apple localization inventory has duplicate locales")
        return languages

    def submit_beta(self, build, notes):
        self.set_beta_notes(build, notes)
        if build.get("beta_detail_id"):
            identifier = build["beta_detail_id"]
            self.call(
                "PATCH", "/buildBetaDetails/" + identifier,
                self.resource("buildBetaDetails", identifier, {"autoNotifyEnabled": True}),
            )
        if build.get("external") not in {
            "BETA_APPROVED",
            "READY_FOR_BETA_TESTING",
            "IN_BETA_TESTING",
            "WAITING_FOR_BETA_REVIEW",
            "IN_BETA_REVIEW",
        }:
            self.call(
                "POST",
                "/betaAppReviewSubmissions",
                self.resource(
                    "betaAppReviewSubmissions",
                    relationships={"build": self.relationship("builds", build["id"])},
                ),
            )
        self.attach_groups(build)

    def attach_groups(self, build):
        for group in self.groups:
            if group in build.get("groups", []):
                continue
            self.call(
                "POST",
                f"/betaGroups/{group}/relationships/builds",
                {"data": [{"type": "builds", "id": build["id"]}]},
            )

    def submit_store(self, build, versions, acknowledged, *, notes, reviews=None, platform="ios"):
        from release_train.release_notes import validate_localizations

        logical_platform = "macos" if platform in {"macos", "MAC_OS"} else "ios"
        asc_platform = "MAC_OS" if logical_platform == "macos" else "IOS"
        has_released = any(
            v["state"] in {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION"}
            for v in versions
        )
        # Apple rejects `whatsNew` (HTTP 409) on the very first App Store
        # version of a new platform (e.g. initial macOS 1.0 submission).
        send_whats_new = logical_platform == "ios" or has_released

        # These checks only read provider state. Failure cannot imply an
        # ambiguous submission; writes start below, outside this classification.
        try:
            if (
                logical_platform == "ios"
                and build.get("version") == "1.0.30"
                and str(build.get("number")) == "916"
            ):
                raise ProviderError("iOS 1.0.30+916 is prohibited from App Store submission")
            notes = validate_localizations(notes, limit=4000)
            editable_version, existing_review, ownership_error = (
                resolve_store_submission_target(
                    build, versions, reviews, acknowledged, logical_platform
                )
            )
            if ownership_error:
                raise ProviderError(ownership_error)
            editable = [editable_version] if editable_version is not None else []
            # Read every existing locale before any version, build or rollout mutation.
            if editable:
                localizations = self.pages(
                    f"/appStoreVersions/{editable[0]['id']}/appStoreVersionLocalizations"
                )
                required = self.localization_languages(localizations)
                if not required:
                    raise ProviderError("Apple storefront locale inventory is empty")
            else:
                localizations = None
                infos = self.pages(f"/apps/{APP_ID}/appInfos")
                required = set()
                for info in infos:
                    required.update(self.localization_languages(self.pages(
                        f"/appInfos/{info['id']}/appInfoLocalizations"
                    )))
                if not required:
                    raise ProviderError("Apple configured storefront locale inventory is empty")
            notes = validate_localizations(notes, limit=4000, required=required)
            by_language = {note["language"]: note["text"] for note in notes}
        except ProviderError as error:
            raise BeforeStoreMutationError(str(error)) from None
        attrs = {"versionString": build["version"], "releaseType": "AFTER_APPROVAL"}
        if editable:
            identifier = editable[0]["id"]
            self.call(
                "PATCH",
                "/appStoreVersions/" + identifier,
                self.resource("appStoreVersions", identifier, attrs),
            )
        else:
            result = self.call(
                "POST",
                "/appStoreVersions",
                self.resource(
                    "appStoreVersions",
                    attributes=attrs | {"platform": asc_platform},
                    relationships={"app": self.relationship("apps", APP_ID)},
                ),
            )
            identifier = result["data"]["id"]
        if localizations is None:
            localizations = self.pages(
                f"/appStoreVersions/{identifier}/appStoreVersionLocalizations"
            )
            if not localizations:
                raise ProviderError("New Apple version has no storefront localizations")
            validate_localizations(
                notes, limit=4000, required=self.localization_languages(localizations)
            )
        self.call(
            "PATCH",
            f"/appStoreVersions/{identifier}/relationships/build",
            self.relationship("builds", build["id"]),
        )
        try:
            phased = self.call(
                "GET", f"/appStoreVersions/{identifier}/appStoreVersionPhasedRelease"
            ).get("data")
        except NotFound:
            phased = None
        if phased:
            self.call(
                "PATCH",
                "/appStoreVersionPhasedReleases/" + phased["id"],
                self.resource(
                    "appStoreVersionPhasedReleases",
                    phased["id"],
                    {"phasedReleaseState": "INACTIVE"},
                ),
            )
        if send_whats_new:
            for loc in localizations:
                self.call(
                    "PATCH",
                    "/appStoreVersionLocalizations/" + loc["id"],
                    self.resource(
                        "appStoreVersionLocalizations",
                        loc["id"],
                        {"whatsNew": by_language[loc["attributes"]["locale"]]},
                    ),
                )
        if existing_review:
            review = existing_review["id"]
            items = existing_review.get("items", [])
        else:
            result = self.call(
                "POST",
                "/reviewSubmissions",
                self.resource(
                    "reviewSubmissions",
                    attributes={"platform": asc_platform},
                    relationships={"app": self.relationship("apps", APP_ID)},
                ),
            )
            review = result["data"]["id"]
            items = []
        if items:
            item = items[0]
            if item["state"] == "REJECTED":
                self.call(
                    "PATCH",
                    "/reviewSubmissionItems/" + item["id"],
                    self.resource(
                        "reviewSubmissionItems", item["id"], {"resolved": True}
                    ),
                )
        else:
            self.call(
                "POST",
                "/reviewSubmissionItems",
                self.resource(
                    "reviewSubmissionItems",
                    relationships={
                        "reviewSubmission": self.relationship(
                            "reviewSubmissions", review
                        ),
                        "appStoreVersion": self.relationship(
                            "appStoreVersions", identifier
                        ),
                    },
                ),
            )
        self.call(
            "PATCH",
            "/reviewSubmissions/" + review,
            self.resource("reviewSubmissions", review, {"submitted": True}),
        )
        return identifier
