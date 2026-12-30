import hashlib
import http.client
import io
import json
import tempfile
import unittest
import urllib.error
from pathlib import Path
from unittest.mock import patch

import release_train_fakes  # adds repository scripts to sys.path
from release_train.providers import (
    Apple,
    BeforeStoreMutationError,
    ConsoleReviewRequired,
    DeferredReview,
    Play,
    ProviderError,
    ResponseUnavailable,
    WEAR_VERSION_CODE_OFFSET,
    request_json,
    verify_bundle,
)


class FakeHTTP:
    def __init__(self):
        self.calls = []
        self.responses = []

    def __call__(self, method, url, headers=None, body=None, **_kwargs):
        self.calls.append((method, url, headers, body))
        result = self.responses.pop(0) if self.responses else {"id": "edit"}
        if isinstance(result, Exception):
            raise result
        return result


class ProviderTest(unittest.TestCase):
    def test_all_play_commits_guard_review_races(self):
        http = FakeHTTP()
        http.responses = [DeferredReview("CHANGES_ALREADY_IN_REVIEW")]
        play = Play("token", request=http)
        with self.assertRaises(DeferredReview):
            play.commit("edit")
        self.assertTrue(
            http.calls[0][1].endswith(
                ":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW"
            )
        )
        self.assertEqual(len(http.calls), 1)

    def test_production_promotes_exact_tested_code_full_rollout(self):
        http = FakeHTTP()
        play = Play("token", request=http)
        play.promote(123, notes=play_notes())
        payload = next(c[3] for c in http.calls if c[0] == "PUT")
        self.assertEqual(payload["releases"][0]["versionCodes"], ["123"])
        self.assertEqual(payload["releases"][0]["status"], "completed")
        self.assertFalse(any(c[0] == "DELETE" for c in http.calls))
        self.assertEqual([call[0] for call in http.calls], ["POST", "PUT", "POST", "POST"])
        self.assertTrue(http.calls[2][1].endswith("/edits/edit:validate"))
        self.assertIn(":commit?", http.calls[3][1])

    def test_play_validation_failure_discards_edit_without_committing(self):
        for cleanup in [{}, ProviderError("cleanup failed")]:
            with self.subTest(cleanup=cleanup):
                http = FakeHTTP()
                diagnostic = {"code": 400, "message": "private provider detail"}
                invalid = ProviderError("invalid", diagnostic=diagnostic)
                http.responses = [{"id": "edit"}, {}, invalid, cleanup]
                with self.assertRaisesRegex(BeforeStoreMutationError, "validate edit") as failure:
                    Play("token", request=http).promote(123, notes=play_notes())
                self.assertEqual(failure.exception.diagnostic, diagnostic)
                self.assertNotIn(diagnostic["message"], str(failure.exception))
                self.assertEqual([call[0] for call in http.calls], ["POST", "PUT", "POST", "DELETE"])
                self.assertNotIn(":commit", " ".join(call[1] for call in http.calls))

    def test_play_in_review_deferral_before_commit_stays_a_deferral(self):
        http = FakeHTTP()
        http.responses = [{"id": "edit"}, {}, DeferredReview("CHANGES_ALREADY_IN_REVIEW"), {}]
        with self.assertRaises(DeferredReview) as deferral:
            Play("token", request=http).promote(123, notes=play_notes())
        self.assertNotIsInstance(deferral.exception, BeforeStoreMutationError)
        self.assertEqual([call[0] for call in http.calls], ["POST", "PUT", "POST", "DELETE"])
        self.assertNotIn(":commit", " ".join(call[1] for call in http.calls))

    def test_play_refusal_says_nothing_was_committed(self):
        http = FakeHTTP()
        http.responses = [{"id": "edit"}, {}, ProviderError("timed out"), {}]
        with self.assertRaisesRegex(BeforeStoreMutationError, "Nothing was committed"):
            Play("token", request=http).promote(123, notes=play_notes())

    def test_play_commit_failure_is_not_reclassified_as_a_preflight_failure(self):
        http = FakeHTTP()
        http.responses = [{"id": "edit"}, {}, {}, DeferredReview("in review")]
        with self.assertRaises(DeferredReview):
            Play("token", request=http).promote(123, notes=play_notes())
        self.assertEqual([call[0] for call in http.calls], ["POST", "PUT", "POST", "POST"])

    def test_play_upload_retries_commit_with_changes_not_sent_for_review_when_console_required(self):
        with tempfile.TemporaryDirectory() as d:
            bundle = Path(d) / "app-release.aab"
            bundle.write_bytes(b"signed bundle")
            digest = hashlib.sha256(bundle.read_bytes()).hexdigest()
            http = FakeHTTP()
            http.responses = [
                {"id": "edit-1"},
                {"versionCode": 981},
                {},
                ConsoleReviewRequired(
                    "Google Play requires review submission from Play Console",
                    diagnostic={"code": 400, "status": "INVALID_ARGUMENT"},
                ),
                {"id": "edit-1"},
            ]
            result = Play("token", request=http).upload(
                bundle, 981, digest, notes=play_notes(), allow_console_review=True
            )
            self.assertEqual(result, {"id": "edit-1"})
            commit_urls = [c[1] for c in http.calls if ":commit" in c[1]]
            self.assertEqual(
                commit_urls,
                [
                    "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/co.openvine.app/edits/edit-1:commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW",
                    "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/co.openvine.app/edits/edit-1:commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW&changesNotSentForReview=true",
                ],
            )
            # Bundle upload ran only once; retry reused the open edit.
            self.assertEqual(
                sum(1 for c in http.calls if "/bundles?uploadType=media" in c[1]), 1
            )

    def test_play_upload_retries_only_opted_in_console_submission_errors(self):
        cases = [
            (DeferredReview("CHANGES_ALREADY_IN_REVIEW"), {"allow_console_review": True}),
            (ProviderError("HTTP 500"), {"allow_console_review": True}),
            (ConsoleReviewRequired("Play Console submission required"), {}),
        ]
        for failure, options in cases:
            with self.subTest(failure=type(failure).__name__), tempfile.TemporaryDirectory() as d:
                bundle = Path(d) / "app-release.aab"
                bundle.write_bytes(b"signed bundle")
                digest = hashlib.sha256(bundle.read_bytes()).hexdigest()
                http = FakeHTTP()
                http.responses = [{"id": "edit-1"}, {"versionCode": 981}, {}, failure]
                with self.assertRaises(type(failure)):
                    Play("token", request=http).upload(
                        bundle, 981, digest, notes=play_notes(), **options
                    )
                commit_urls = [c[1] for c in http.calls if ":commit" in c[1]]
                self.assertEqual(len(commit_urls), 1)
                self.assertNotIn("changesNotSentForReview", commit_urls[0])

    def test_play_promote_never_falls_back_to_changes_not_sent_for_review(self):
        http = FakeHTTP()
        http.responses = [
            {"id": "edit-1"},
            {},
            {},
            ConsoleReviewRequired(
                "Google Play requires review submission from Play Console",
                diagnostic={"code": 400, "status": "INVALID_ARGUMENT"},
            ),
        ]
        with self.assertRaises(ConsoleReviewRequired):
            Play("token", request=http).promote(981, notes=play_notes())
        commit_urls = [c[1] for c in http.calls if ":commit" in c[1]]
        self.assertEqual(len(commit_urls), 1)
        self.assertNotIn("changesNotSentForReview", commit_urls[0])

    def test_digest_mismatch_and_missing_artifact_fail_closed(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "bundle.aab"
            p.write_bytes(b"signed bundle")
            verify_bundle(p, hashlib.sha256(p.read_bytes()).hexdigest())
            for digest in ["a" * 64, "invalid"]:
                with self.assertRaises(ProviderError):
                    verify_bundle(p, digest)
            with self.assertRaises(ProviderError):
                verify_bundle(Path(d) / "missing", "a" * 64)

    def test_public_beta_never_changes_group_audience(self):
        http = FakeHTTP()
        http.responses = [
            {"data": []},
            {"data": {"id": "loc"}},
            {"data": {"id": "review"}},
            {"data": {}},
        ]
        apple = Apple("token", "group", request=http)
        apple.submit_beta({"id": "10"}, [{"language": "en-US", "text": "Changes"}])
        self.assertFalse(
            any("/betaGroups/group" in c[1] and c[0] == "PATCH" for c in http.calls)
        )
        self.assertTrue(any("/betaAppReviewSubmissions" in c[1] for c in http.calls))


class _TruncatedBody(io.RawIOBase):
    def read(self, *args):
        raise http.client.IncompleteRead(b"{", 10)


class RequestJsonTruncationTest(unittest.TestCase):
    def open_returning(self, outcome):
        class Transport:
            def open(self, request, timeout):
                if isinstance(outcome, Exception):
                    raise outcome
                return outcome

        return patch("release_train.providers.urllib.request.build_opener",
                     return_value=Transport())

    def test_truncated_response_is_a_provider_error(self):
        with (
            self.open_returning(_TruncatedBody()),
            self.assertRaisesRegex(ProviderError, "Provider response unavailable"),
        ):
            request_json("GET", "https://api.example/x")

    def test_truncated_error_body_keeps_the_http_status(self):
        error = urllib.error.HTTPError(
            "https://api.example/x", 502, "Bad Gateway", {}, _TruncatedBody())
        with (
            self.open_returning(error),
            self.assertRaisesRegex(ProviderError, "HTTP 502"),
        ):
            request_json("GET", "https://api.example/x")


class ArtifactRedirectTest(unittest.TestCase):
    def test_download_redirect_strips_provider_credentials(self):
        from urllib.request import Request

        from release_train.providers import ArtifactRedirect

        request = Request(
            "https://api.codemagic.io/artifacts/original",
            headers={"x-auth-token": "private", "Authorization": "private"},
        )
        redirected = ArtifactRedirect().redirect_request(
            request, None, 302, "", {}, "https://storage.googleapis.com/signed-artifact"
        )
        self.assertFalse(redirected.headers)
        for url in (
            "http://storage.googleapis.com/signed-artifact",
            "https://unexpected.example/signed-artifact",
            "https://storage.googleapis.com:8443/signed-artifact",
        ):
            with self.subTest(url=url), self.assertRaises(ProviderError):
                ArtifactRedirect().redirect_request(request, None, 302, "", {}, url)


if __name__ == "__main__":
    unittest.main()


PLAY_LANGUAGES = ('en-US', 'es-419', 'pt-BR', 'fr-FR', 'de-DE', 'it-IT', 'nl-NL', 'pl-PL', 'sv-SE', 'ro', 'bg', 'tr-TR', 'ar', 'ur', 'ja-JP', 'ko-KR', 'zh-CN', 'vi', 'id', 'ms', 'fil', 'am', 'te-IN')


def play_notes():
    return [{'language': language, 'text': release_train_fakes.TRANSLATED_SEARCH_NOTES[language]} for language in PLAY_LANGUAGES]


class LocalizedNotesTest(unittest.TestCase):
    def test_play_promotion_preserves_all_localized_text(self):
        http = FakeHTTP()
        notes = play_notes()
        notes[3]['text'] = 'Retrouvez vos vidéos.'
        Play('token', request=http).promote(123, notes=notes)
        payload = next(c[3] for c in http.calls if c[0] == 'PUT')
        self.assertEqual(payload['releases'][0]['releaseNotes'], notes)

    def test_play_missing_or_oversized_notes_fail_before_edit_creation(self):
        for notes in [[], play_notes()[:-1], play_notes() + [play_notes()[0]],
                      [n | {'text': 'x' * 501} for n in play_notes()]]:
            with self.subTest(notes=notes):
                http = FakeHTTP()
                with self.assertRaises(ProviderError):
                    Play('token', request=http).promote(123, notes=notes)
                self.assertEqual(http.calls, [])

    def test_beta_note_update_matches_locale_and_never_changes_review_or_groups(self):
        http = FakeHTTP()
        http.responses = [{'data': [
            {'id': 'english', 'attributes': {'locale': 'en-US'}},
            {'id': 'french', 'attributes': {'locale': 'fr-FR'}},
        ]}]
        Apple('token', 'group', request=http).set_beta_notes({'id': '10'}, [
            {'language': 'en-US', 'text': 'Try recording a loop.'},
            {'language': 'fr-FR', 'text': 'Essayez une nouvelle vidéo.'},
        ])
        writes = [c for c in http.calls if c[0] != 'GET']
        self.assertEqual([(c[0], c[1].rsplit('/', 1)[-1], c[3]['data']['attributes']) for c in writes], [
            ('PATCH', 'english', {'whatsNew': 'Try recording a loop.'}),
            ('PATCH', 'french', {'whatsNew': 'Essayez une nouvelle vidéo.'}),
        ])

    def test_beta_missing_locale_fails_before_auto_notify_or_other_mutation(self):
        http = FakeHTTP()
        http.responses = [{'data': [{'id': 'french', 'attributes': {'locale': 'fr-FR'}}]}]
        with self.assertRaises(ProviderError):
            Apple('token', 'group', request=http).submit_beta(
                {'id': '10', 'beta_detail_id': 'detail'},
                [{'language': 'en-US', 'text': 'Try a loop.'}],
            )
        self.assertTrue(all(c[0] == 'GET' for c in http.calls))

    def test_store_missing_locale_fails_before_build_or_release_changes(self):
        http = FakeHTTP()
        http.responses = [{'data': [{'id': 'french', 'attributes': {'locale': 'fr-FR'}}]}]
        with self.assertRaises(ProviderError):
            Apple('token', 'group', request=http).submit_store(
                {'id': '10', 'version': '1.0.31'},
                [{'id': 'v', 'version': '1.0.31', 'state': 'PREPARE_FOR_SUBMISSION'}], [],
                notes=[{'language': 'en-US', 'text': 'Videos load more smoothly.'}],
            )
        self.assertTrue(all(c[0] == 'GET' for c in http.calls))

    def test_store_localizations_preserve_each_translation(self):
        calls = []
        def http(method, url, headers=None, body=None):
            calls.append((method, url, body))
            if url.endswith('/appStoreVersionLocalizations'):
                return {'data': [{'id': 'english', 'attributes': {'locale': 'en-US'}},
                                 {'id': 'french', 'attributes': {'locale': 'fr-FR'}}]}
            return {'data': None if method == 'GET' else {'id': 'review'}}
        Apple('token', 'group', request=http).submit_store(
            {'id': '10', 'version': '1.0.31'},
            [{'id': 'v', 'version': '1.0.31', 'state': 'PREPARE_FOR_SUBMISSION'}], [],
            notes=[{'language': 'en-US', 'text': 'Videos load more smoothly.'},
                   {'language': 'fr-FR', 'text': 'Les vidéos se chargent mieux.'}],
        )
        self.assertEqual({url.rsplit('/', 1)[-1]: body['data']['attributes']['whatsNew']
                          for method, url, body in calls if method == 'PATCH' and '/appStoreVersionLocalizations/' in url},
                         {'english': 'Videos load more smoothly.', 'french': 'Les vidéos se chargent mieux.'})

    def test_new_store_version_missing_configured_locale_never_creates_version(self):
        http = FakeHTTP()
        http.responses = [{'data': [{'id': 'info'}]},
                          {'data': [{'id': 'french', 'attributes': {'locale': 'fr-FR'}}]}]
        with self.assertRaises(ProviderError):
            Apple('token', 'group', request=http).submit_store(
                {'id': '10', 'version': '1.0.31'}, [], [],
                notes=[{'language': 'en-US', 'text': 'Videos load more smoothly.'}],
            )
        self.assertTrue(all(c[0] == 'GET' for c in http.calls))

    def test_held_916_cannot_be_submitted_to_app_store(self):
        http = FakeHTTP()
        with self.assertRaises(ProviderError):
            Apple('token', 'group', request=http).submit_store(
                {'id': '916', 'number': 916, 'version': '1.0.30'}, [], [],
                notes=[{'language': 'en-US', 'text': 'Videos load more smoothly.'}],
            )
        self.assertEqual(http.calls, [])

    def test_play_upload_validates_notes_before_edit_or_artifact_access(self):
        http = FakeHTTP()
        with self.assertRaises(ProviderError):
            Play('token', request=http).upload('not-an-artifact', 10, 'a' * 64, notes=[])
        self.assertEqual(http.calls, [])

    def test_empty_store_locale_inventory_stops_before_existing_version_mutation(self):
        http = FakeHTTP()
        http.responses = [{'data': []}]
        with self.assertRaises(ProviderError):
            Apple('token', 'group', request=http).submit_store(
                {'id': '10', 'version': '1.0.31'},
                [{'id': 'v', 'version': '1.0.31', 'state': 'PREPARE_FOR_SUBMISSION'}], [],
                notes=[{'language': 'en-US', 'text': 'Videos load more smoothly.'}],
            )
        self.assertTrue(all(c[0] == 'GET' for c in http.calls))


class PlayEditRetryTest(unittest.TestCase):
    def transport(self, failures, *, fail_on='/edits'):
        """Fail matching requests with each (status, body), then succeed."""
        calls = self.calls = []
        failures = list(failures)

        class GoogleTransport:
            def open(self, request, timeout):
                url = request.full_url
                calls.append(url)
                if url.partition('?')[0].endswith(fail_on) and failures:
                    status, body = failures.pop(0)
                    raise urllib.error.HTTPError(url, status, 'error', {}, io.BytesIO(body))
                response = {'versionCode': 123} if '/bundles?' in url else {'id': 'edit'}
                return io.BytesIO(json.dumps(response).encode())

        return patch('release_train.providers.urllib.request.build_opener',
                     return_value=GoogleTransport())

    def upload(self):
        self.waits = []
        with tempfile.TemporaryDirectory() as directory:
            artifact = Path(directory) / 'signed.aab'
            artifact.write_bytes(b'original signed artifact')
            digest = hashlib.sha256(artifact.read_bytes()).hexdigest()
            Play('token', sleep=self.waits.append).upload(artifact, 123, digest, notes=play_notes())

    def opened(self):
        return sum(url.endswith('/edits') for url in self.calls)

    def test_upload_survives_a_short_google_outage(self):
        unavailable = json.dumps({'error': {
            'code': 503, 'status': 'UNAVAILABLE',
            'message': 'The service is currently unavailable.',
        }}).encode()
        # A gateway error carries an HTML body instead of Google's JSON error.
        with self.transport([(503, unavailable), (502, b'<html>Bad Gateway</html>')]):
            self.upload()
        self.assertEqual(self.waits, [5, 15])
        self.assertEqual(self.opened(), 3)
        self.assertEqual(sum('/bundles?' in url for url in self.calls), 1)
        self.assertIn(':commit?', self.calls[-1])

    def test_lasting_outage_still_fails_before_any_upload(self):
        with (
            self.transport([(503, b'')] * 10),
            self.assertRaisesRegex(ProviderError, r'Google Play edit failed.*HTTP 503') as failure,
        ):
            self.upload()
        self.assertEqual(failure.exception.diagnostic, {'code': 503})
        self.assertEqual(self.waits, [5, 15, 30])
        self.assertEqual(self.opened(), 4)
        self.assertEqual(len(self.calls), 4)

    def test_refused_edit_is_not_retried(self):
        for status in (400, 401, 403, 429):
            with (
                self.subTest(status=status),
                self.transport([(status, b'')]),
                self.assertRaisesRegex(ProviderError, f'HTTP {status}'),
            ):
                self.upload()
            self.assertEqual(self.waits, [])
            self.assertEqual(self.opened(), 1)

    def test_outage_after_the_edit_opened_is_never_retried(self):
        for step in ('/bundles', '/tracks/internal', ':commit'):
            with (
                self.subTest(step=step),
                self.transport([(503, b'')], fail_on=step),
                self.assertRaisesRegex(ProviderError, 'HTTP 503'),
            ):
                self.upload()
            self.assertEqual(self.waits, [])
            self.assertEqual(sum(url.partition('?')[0].endswith(step) for url in self.calls), 1)


class StrictHTTP(FakeHTTP):
    """Reject unplanned requests, which FakeHTTP answers with an edit."""

    def __call__(self, method, url, headers=None, body=None, **kwargs):
        if not self.responses:
            raise AssertionError(f"unexpected {method} {url}")
        return super().__call__(method, url, headers, body, **kwargs)


class PlayDraftRecoveryTest(unittest.TestCase):
    payload = b'signed bundle'
    digest = hashlib.sha256(payload).hexdigest()
    older = {"bundles": [{"versionCode": 9}]}
    # Google's own wording.
    expired = ProviderError("bad request", diagnostic={
        "code": 400, "message": "This edit has expired, please create a new Edit."})

    def setUp(self):
        self.http = StrictHTTP()

    def run_upload(self, *responses):
        self.http.responses = [{"id": "first"}, *responses]
        Play("token", request=self.http).upload(self.payload, 10, self.digest, notes=play_notes())

    def test_expired_draft_restarts_once_with_same_signed_bytes(self):
        with self.assertLogs("release_train.providers", "WARNING") as logs:
            self.run_upload(self.expired, {"id": "fresh"}, self.older, {"versionCode": 10}, {}, {})
        self.assertIn("once more in a new draft", logs.output[0])
        calls = self.http.calls
        self.assertEqual([c[0] for c in calls], ["POST", "POST", "POST", "GET", "POST", "PUT", "POST"])
        self.assertEqual(calls[1][3], calls[4][3])
        self.assertTrue(all("/edits/fresh" in c[1] for c in calls[3:]))
        self.assertIn(":commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW", calls[-1][1])

    def test_lost_response_recovers_exact_bundle_without_reupload(self):
        with self.assertLogs("release_train.providers", "WARNING") as logs:
            self.run_upload(ResponseUnavailable("lost"), {
                "bundles": [{"versionCode": 10, "sha256": self.digest}]
            }, {}, {})
        self.assertIn("found in its draft", logs.output[0])
        self.assertEqual([c[0] for c in self.http.calls], ["POST", "POST", "GET", "PUT", "POST"])
        self.assertTrue(self.http.calls[2][1].endswith("/edits/first/bundles"))
        self.assertTrue(self.http.calls[3][1].endswith("/edits/first/tracks/internal"))

    def test_lost_upload_restarts_only_after_discard_and_fresh_inventory(self):
        self.run_upload(ResponseUnavailable("lost"), self.older, {}, {"id": "fresh"},
                        self.older, {"versionCode": 10}, {}, {})
        self.assertEqual([c[0] for c in self.http.calls],
                         ["POST", "POST", "GET", "DELETE", "POST", "GET", "POST", "PUT", "POST"])
        self.assertTrue(self.http.calls[3][1].endswith("/edits/first"))
        self.assertTrue(self.http.calls[5][1].endswith("/edits/fresh/bundles"))

    def test_unverified_draft_or_changed_inventory_stops_before_retry(self):
        lost = ResponseUnavailable("lost")
        match = {"versionCode": 10, "sha256": self.digest}
        for responses in [
            (lost, ProviderError("unreadable")),
            (lost, {}),
            (lost, {"bundles": [{"versionCode": "10"}]}),
            (lost, {"bundles": [{"versionCode": 10, "sha256": "0" * 64}]}),
            (lost, {"bundles": [{"versionCode": 10}]}),
            (lost, {"bundles": [match, {"versionCode": 11}]}),
            (lost, self.older, ProviderError("discard failed")),
            (lost, self.older, {}, {"id": "fresh"}, {"bundles": [{"versionCode": 11}]}),
            (lost, self.older, {}, {"id": "fresh"}, {"bundles": [{"versionCode": 10}]}),
            (lost, self.older, {}, {"id": "fresh"}, {"bundles": [match]}),
            (ProviderError("invalid", diagnostic={"code": 400, "message": "bad bundle"}),),
            (ProviderError("invalid", diagnostic={
                "code": 400, "message": "The upload certificate has expired."}),),
            (ProviderError("denied", diagnostic={"code": 403, "message": "Edit has expired."}),),
        ]:
            with self.subTest(responses=responses), self.assertRaises(ProviderError):
                self.http = StrictHTTP()
                self.run_upload(*responses)
            self.assertEqual(sum("/bundles?" in c[1] for c in self.http.calls), 1)
            self.assertFalse(any("/tracks/" in c[1] or ":commit" in c[1] for c in self.http.calls))

    def test_failed_replacement_upload_is_never_recovered(self):
        lost = ResponseUnavailable("lost")
        for first in [(self.expired,), (lost, self.older, {})]:
            for second in [self.expired, lost]:
                with self.subTest(first=first, second=second):
                    self.http = StrictHTTP()
                    with self.assertRaises(ProviderError):
                        self.run_upload(*first, {"id": "fresh"}, self.older, second)
                    self.assertEqual(sum("/bundles?" in c[1] for c in self.http.calls), 2)
                    self.assertFalse(any(":commit" in c[1] for c in self.http.calls))

    def test_wear_bundle_does_not_stop_recovery(self):
        # The watch app shares the package; its codes start at this offset.
        gradle = Path(__file__).resolve().parents[3] / "mobile/android/wear/build.gradle.kts"
        self.assertIn(f"wearVersionCodeOffset = {WEAR_VERSION_CODE_OFFSET:_}\n", gradle.read_text())
        wear = {"versionCode": WEAR_VERSION_CODE_OFFSET + 9}
        older = {"bundles": [{"versionCode": 9}, wear]}
        landed = {"bundles": [{"versionCode": 10, "sha256": self.digest}, wear]}
        lost = ResponseUnavailable("lost")
        for responses in [
            (lost, landed),
            (lost, older, {}, {"id": "fresh"}, older, {"versionCode": 10}),
            (self.expired, {"id": "fresh"}, older, {"versionCode": 10}),
        ]:
            with self.subTest(responses=responses):
                self.http = StrictHTTP()
                self.run_upload(*responses, {}, {})
                self.assertIn(":commit?", self.http.calls[-1][1])

    def test_stopped_recovery_names_the_first_error_and_the_reason(self):
        lost = ResponseUnavailable("lost")
        denied = ProviderError("HTTP 403", diagnostic={"code": 403})
        conflict = {"bundles": [{"versionCode": 10, "sha256": "0" * 64}]}
        match = {"bundles": [{"versionCode": 10, "sha256": self.digest}]}
        for first, replies, reason, stop in [
            (lost, (conflict,), "Conflicting or newer bundle", None),
            (lost, (denied,), "bundle inventory failed: HTTP 403", denied),
            (lost, (self.older, denied), "edit failed: HTTP 403", denied),
            (lost, (self.older, {}, denied), "edit failed: HTTP 403", denied),
            (self.expired, (denied,), "edit failed: HTTP 403", denied),
            (self.expired, ({"id": "fresh"}, match), "already present outside", None),
            (self.expired, ({"id": "fresh"}, self.older, denied), "HTTP 403", denied),
        ]:
            with self.subTest(first=first, replies=replies), self.assertRaisesRegex(
                ProviderError, f"upload failed: {first}. Recovery stopped: .*{reason}"
            ) as failure:
                self.http = StrictHTTP()
                self.run_upload(first, *replies)
            self.assertEqual(failure.exception.diagnostic, stop and stop.diagnostic)

    def test_edit_reply_without_an_id_is_a_provider_error(self):
        for reply in [{}, {"id": None}, [], None]:
            with self.subTest(reply=reply), self.assertRaisesRegex(ProviderError, "no edit ID"):
                self.http = StrictHTTP()
                self.run_upload(ResponseUnavailable("lost"), self.older, {}, reply)

    def test_unexpected_upload_reply_reaches_no_track(self):
        for reply in [{"versionCode": 11}, {}, []]:
            with self.subTest(reply=reply), self.assertRaisesRegex(ProviderError, "versionCode differs"):
                self.http = StrictHTTP()
                self.run_upload(reply)


class PlayUploadTransportTest(unittest.TestCase):
    def test_slow_bundle_upload_can_finish_after_one_minute(self):
        calls = []

        class GoogleTransport:
            def open(self, request, timeout):
                url = request.full_url
                calls.append((request.method, url, timeout, request.data))
                if '/bundles?' in url:
                    # Simulate a successful upload taking 90 seconds. No real wait.
                    if timeout < 90:
                        raise TimeoutError('upload response exceeded socket timeout')
                    response = {'versionCode': 123}
                else:
                    response = {'id': 'edit'}
                return io.BytesIO(json.dumps(response).encode())

        with tempfile.TemporaryDirectory() as directory:
            artifact = Path(directory) / 'signed.aab'
            artifact.write_bytes(b'original signed artifact')
            digest = hashlib.sha256(artifact.read_bytes()).hexdigest()
            with patch('release_train.providers.urllib.request.build_opener',
                       return_value=GoogleTransport()):
                Play('token').upload(artifact, 123, digest, notes=play_notes())
        self.assertEqual([c[0] for c in calls], ['POST', 'POST', 'PUT', 'POST'])
        self.assertTrue(calls[-1][1].endswith(
            ':commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW'))
        self.assertTrue(all(c[2] == 60 for c in calls if '/bundles?' not in c[1]))

    def test_upload_timeout_keeps_mutation_ambiguous_and_does_not_commit(self):
        # urllib wraps a timeout while sending the bundle in URLError; a timeout
        # while waiting for Google to process the uploaded bundle is not wrapped.
        for failure in (
            urllib.error.URLError(TimeoutError('secret transport details must not be logged')),
            TimeoutError('secret transport details must not be logged'),
        ):
            with self.subTest(failure=type(failure).__name__):
                calls = []

                class UnavailableGoogleTransport:
                    def open(self, request, timeout):
                        calls.append(request.full_url)
                        if '/bundles?' in request.full_url:
                            raise failure
                        return io.BytesIO(b'{"id":"edit"}')

                with tempfile.TemporaryDirectory() as directory:
                    artifact = Path(directory) / 'signed.aab'
                    artifact.write_bytes(b'original signed artifact')
                    digest = hashlib.sha256(artifact.read_bytes()).hexdigest()
                    with (
                        patch('release_train.providers.urllib.request.build_opener',
                              return_value=UnavailableGoogleTransport()),
                        self.assertRaisesRegex(ProviderError, 'Google Play bundle upload.*timed out') as error,
                    ):
                        Play('token').upload(artifact, 123, digest, notes=play_notes())
                self.assertNotIn('secret transport details', str(error.exception))
                self.assertEqual(len(calls), 3)
                self.assertTrue(calls[-1].endswith('/edits/edit/bundles'))


class AppleErrorDiagnosticTest(unittest.TestCase):
    def test_request_json_parses_apple_errors_array_into_diagnostic(self):
        payload = json.dumps({
            'errors': [{
                'status': '409',
                'code': 'ENTITY_ERROR.ATTRIBUTE.INVALID',
                'title': 'An attribute value is invalid.',
                'detail': 'Private Apple review prose that must not leak into logs',
            }]
        }).encode()
        http_error = urllib.error.HTTPError(
            'https://api.appstoreconnect.apple.com/v1/reviewSubmissions',
            409,
            'Conflict',
            {},
            io.BytesIO(payload),
        )

        class Transport:
            def open(self, request, timeout):
                raise http_error

        with (
            patch('release_train.providers.urllib.request.build_opener', return_value=Transport()),
            self.assertRaises(ProviderError) as ctx,
        ):
            request_json('POST', 'https://api.appstoreconnect.apple.com/v1/reviewSubmissions')
        self.assertIn('Provider request failed (HTTP 409)', str(ctx.exception))
        self.assertEqual(ctx.exception.diagnostic['code'], 409)
        self.assertEqual(ctx.exception.diagnostic['reasons'], ['ENTITY_ERROR.ATTRIBUTE.INVALID'])
        self.assertEqual(ctx.exception.diagnostic['status'], '409')
        self.assertNotIn('Private Apple review prose', str(ctx.exception))

    def test_apple_call_includes_safe_operation_and_validated_code_only(self):
        for code, expect_code in [
            ('ENTITY_ERROR.ATTRIBUTE.INVALID', True),
            ('BAD CODE WITH SPACES / PROSE', False),
        ]:
            with self.subTest(code=code):
                def fail_http(method, url, headers=None, body=None, *, code=code):
                    raise ProviderError(
                        'Provider request failed (HTTP 409)',
                        diagnostic={'code': 409, 'status': '409', 'reasons': [code], 'message': 'Sensitive prose'},
                    )

                apple = Apple('token', 'group', request=fail_http)
                with self.assertRaises(ProviderError) as ctx:
                    apple.call('POST', '/reviewSubmissions', {'data': {}})
                message = str(ctx.exception)
                self.assertIn('App Store Connect review submission failed', message)
                self.assertIn('HTTP 409', message)
                self.assertNotIn('Sensitive prose', message)
                self.assertEqual(code in message, expect_code)
