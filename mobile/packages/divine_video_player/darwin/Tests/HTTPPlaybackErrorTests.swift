import AVFoundation
import Foundation

@main
enum HTTPPlaybackErrorTests {
    static func main() async throws {
        let url = URL(string: "https://example.test/clip.mp4")!
        try await checkLeftoverDownloadsAreRemoved()
        for (status, expected) in [
            (202, "media_processing"), (401, "auth_required"),
            (403, "forbidden"), (404, "not_found"), (410, "http_client_error"),
            (500, "http_server_error"), (502, "http_server_error"),
            (503, "service_unavailable"), (504, "http_server_error")
        ] {
            let loaderError = responseError(url: url, status: status)
            precondition(playbackNetworkErrorCode(in: loaderError) == expected)
            precondition(playbackNetworkErrorCode(in: wrapping(loaderError)) == expected)
        }

        for (code, expected) in [
            (NSURLErrorTimedOut, "timeout"),
            (NSURLErrorCannotFindHost, "network_error"),
            (NSURLErrorDNSLookupFailed, "network_error"),
            (NSURLErrorCannotConnectToHost, "network_error"),
            (NSURLErrorNetworkConnectionLost, "network_error")
        ] {
            let transport = NSError(domain: NSURLErrorDomain, code: code)
            precondition(playbackNetworkErrorCode(in: transport) == expected)
            precondition(playbackNetworkErrorCode(in: wrapping(wrapping(transport))) == expected)
        }
        let denied = [(401, "auth_required"), (403, "forbidden"), (404, "not_found")]
        for (status, expected) in denied {
            let denial = responseError(url: url, status: status)
            let timedOut = NSError(
                domain: NSURLErrorDomain,
                code: NSURLErrorTimedOut,
                userInfo: [NSUnderlyingErrorKey: denial]
            )
            precondition(playbackNetworkErrorCode(in: timedOut) == expected)
        }

        // AVURLAsset.load(.duration) reports these statuses without an HTTPURLResponse.
        for (urlCode, mediaCode, status, expected) in [
            (NSURLErrorUserAuthenticationRequired, -16840, "401: Unauthorized", "auth_required"),
            (NSURLErrorNoPermissionsToReadFile, -12660, "403: Forbidden", "forbidden"),
            (NSURLErrorFileDoesNotExist, -12938, "404: File Not Found", "not_found"),
            (NSURLErrorResourceUnavailable, -12668, "410: Gone", "http_client_error"),
            (NSURLErrorResourceUnavailable, -16845, "429: (unhandled)", "http_client_error"),
            (NSURLErrorResourceUnavailable, -16848, "502: Bad Gateway", "http_server_error"),
            (NSURLErrorResourceUnavailable, -16849, "503: Service Unavailable", "service_unavailable"),
            (NSURLErrorResourceUnavailable, -16850, "504: Gateway Timeout", "http_server_error")
        ] {
            let error = NSError(
                domain: NSURLErrorDomain,
                code: urlCode,
                userInfo: [NSUnderlyingErrorKey: coreMediaResponseError(code: mediaCode, status: status)]
            )
            let actual = playbackNetworkErrorCode(in: wrapping(error))
            precondition(actual == expected, "HTTP \(status) classified as \(actual ?? "nil")")
        }

        let processing = coreMediaResponseError(code: -12667, status: "202: (unhandled)")
        precondition(playbackNetworkErrorCode(in: processing) == "media_processing")
        precondition(playbackNetworkErrorCode(in: wrapping(processing)) == "media_processing")
        let legacyProcessing = NSError(
            domain: "AVFoundationErrorDomain",
            code: -11800,
            userInfo: [NSLocalizedDescriptionKey: "The operation failed with HTTP 202"]
        )
        precondition(playbackNetworkErrorCode(in: legacyProcessing) == "media_processing")

        let typedFailure = responseError(
            url: url, status: 503, underlying: responseError(url: url, status: 410)
        )
        precondition(
            playbackNetworkErrorCode(in: typedFailure) == "http_client_error",
            "A captured HTTP 503 must not mask a later HTTP 410"
        )
        precondition(!playbackErrorCanUseProxyHTTPStatus(503, in: typedFailure))
        precondition(playbackErrorCanUseProxyHTTPStatus(403, in: typedFailure))
        precondition(playbackErrorCanUseProxyHTTPStatus(410, in: responseError(url: url, status: 503)))

        let coreMediaDenial = coreMediaResponseError(code: -12660, status: "403: Forbidden")
        for status in [410, 503] {
            let wrapped = responseError(url: url, status: status, underlying: coreMediaDenial)
            precondition(playbackNetworkErrorCode(in: wrapped) == "forbidden")
        }
        let coreMediaServiceFailure = coreMediaResponseError(
            code: -16849, status: "503: Service Unavailable", underlying: coreMediaDenial
        )
        precondition(playbackNetworkErrorCode(in: coreMediaServiceFailure) == "forbidden")
        let typedDenial = responseError(url: url, status: 404, underlying: coreMediaDenial)
        precondition(playbackNetworkErrorCode(in: typedDenial) == "not_found")

        let strippedProxyError = NSError(domain: NSOSStatusErrorDomain, code: NSURLErrorBadServerResponse)
        precondition(playbackErrorCanUseProxyHTTPStatus(503, in: wrapping(strippedProxyError)))
        let typedAuthError = NSError(domain: NSURLErrorDomain, code: NSURLErrorUserAuthenticationRequired)
        precondition(
            playbackNetworkErrorCode(in: responseError(url: url, status: 503, underlying: typedAuthError))
                == "auth_required",
            "A captured HTTP 503 must not mask a typed authentication denial"
        )
        let wrappedAuthError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorBadServerResponse,
            userInfo: [NSUnderlyingErrorKey: typedAuthError]
        )
        precondition(!playbackErrorCanUseProxyHTTPStatus(503, in: wrappedAuthError))
        let proxyTimeout = NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut)
        precondition(playbackErrorCanUseProxyHTTPStatus(404, in: proxyTimeout))
        precondition(!playbackErrorCanUseProxyHTTPStatus(503, in: proxyTimeout))
        let cancelledProxyError = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorCancelled,
            userInfo: [NSUnderlyingErrorKey: strippedProxyError]
        )
        precondition(!playbackErrorCanUseProxyHTTPStatus(403, in: cancelledProxyError))

        let unrelatedDescription = NSError(
            domain: "UnrelatedErrorDomain",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "HTTP 403: Forbidden"]
        )
        precondition(playbackNetworkErrorCode(in: unrelatedDescription) == nil)
        let malformed = coreMediaResponseError(code: -12938, status: "4040: File Not Found")
        precondition(playbackNetworkErrorCode(in: malformed) == nil)
        let misleadingReason = coreMediaResponseError(
            code: -16848,
            status: "502: Bad Gateway - HTTP 503: Service Unavailable"
        )
        precondition(playbackNetworkErrorCode(in: misleadingReason) == "http_server_error")
        for code in [NSURLErrorNoPermissionsToReadFile, NSURLErrorFileDoesNotExist, NSURLErrorResourceUnavailable] {
            let urlError = NSError(domain: NSURLErrorDomain, code: code)
            precondition(playbackNetworkErrorCode(in: urlError) == nil)
        }

        var deeplyNested = NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut)
        for _ in 0..<8 {
            deeplyNested = wrapping(deeplyNested)
        }
        precondition(playbackNetworkErrorCode(in: deeplyNested) == nil)
        let cancelled = NSError(domain: NSURLErrorDomain, code: NSURLErrorCancelled)
        precondition(playbackNetworkErrorCode(in: wrapping(cancelled)) == nil)
        let badCertificate = NSError(domain: NSURLErrorDomain, code: NSURLErrorServerCertificateUntrusted)
        precondition(playbackNetworkErrorCode(in: wrapping(badCertificate)) == nil)

        checkIdleFeedDownloadDemand()
        try await checkResourceLoaderHTTPDenials()
        try await checkDroppedSuspendedDownloadRecovers(supportsRanges: true)
        try await checkDroppedSuspendedDownloadRecovers(supportsRanges: false)
        try await checkTailProbe(supportsRanges: true)
        try await checkTailProbe(supportsRanges: false)
        try await checkTailProbe(supportsRanges: true, probeFailure: 416)
        try await checkTailProbe(supportsRanges: true, probeFailure: 503)

        print("HTTP playback error tests passed")
    }
}

private func wrapping(_ error: NSError) -> NSError {
    NSError(domain: "AVFoundationErrorDomain", code: -11800, userInfo: [NSUnderlyingErrorKey: error])
}

private func responseError(url: URL, status: Int, underlying: NSError? = nil) -> NSError {
    let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
    var userInfo: [String: Any] = ["NSURLErrorFailingURLResponseErrorKey": response]
    userInfo[NSUnderlyingErrorKey] = underlying
    return NSError(
        domain: NSURLErrorDomain,
        code: NSURLErrorBadServerResponse,
        userInfo: userInfo
    )
}

private func coreMediaResponseError(code: Int, status: String, underlying: NSError? = nil) -> NSError {
    var userInfo: [String: Any] = [
        "NSDescription": "The operation couldn’t be completed. (CoreMediaErrorDomain error \(code) - HTTP \(status))"
    ]
    userInfo[NSUnderlyingErrorKey] = underlying
    return NSError(
        domain: "CoreMediaErrorDomain",
        code: code,
        userInfo: userInfo
    )
}


/// Exercise URLSession and AVFoundation together: AVFoundation can drop the
/// HTTPURLResponse while propagating a resource loader failure.
private func checkResourceLoaderHTTPDenials() async throws {
    let server = Process()
    let stdout = Pipe()
    server.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    server.arguments = ["python3", "-u", "-c", """
        from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

        class Fixture(BaseHTTPRequestHandler):
            def do_GET(self):
                status = 401 if self.path == "/age-gated.mp4" else 404
                self.send_response(status)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", "0")
                self.end_headers()

        with ThreadingHTTPServer(("127.0.0.1", 0), Fixture) as http:
            print(http.server_port)
            http.serve_forever()
        """]
    server.standardOutput = stdout
    try server.run()
    defer {
        server.terminate()
        server.waitUntilExit()
    }
    let port = String(decoding: stdout.fileHandleForReading.availableData, as: UTF8.self)
        .trimmingCharacters(in: .whitespacesAndNewlines)

    for (file, expected) in [("age-gated.mp4", "auth_required"), ("missing.mp4", "not_found")] {
        let url = URL(string: "http://127.0.0.1:\(port)/\(file)")!
        for headers in [["Cache-Control": "no-store"], [:]] {
            let loader = CachingAssetLoader(remoteURL: url, headers: headers)!
            defer { loader.cancel() }
            do {
                _ = try await loader.asset.load(.duration)
                preconditionFailure("The fixture must deny playback")
            } catch {
                let failure = loader.preservedHTTPFailure(for: error as NSError) ?? error as NSError
                let actual = playbackNetworkErrorCode(in: failure)
                let mode = headers.isEmpty ? "kept download" : "proxy"
                guard actual == expected else {
                    throw NSError(
                        domain: "HTTPPlaybackErrorTests",
                        code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "\(mode): expected \(expected), got \(actual ?? "nil")"]
                    )
                }
            }
        }
    }
}

/// A run killed while it played leaves its kept downloads behind. The next
/// run deletes those, and nothing written after it started.
private func checkLeftoverDownloadsAreRemoved() async throws {
    let files = FileManager.default
    func write(_ name: String) -> URL {
        let file = files.temporaryDirectory
            .appendingPathComponent("\(name)\(UUID().uuidString).mp4")
        precondition(files.createFile(atPath: file.path, contents: Data([1])))
        return file
    }
    let leftover = write("divine-loop-")
    let unrelated = write("other-loop-")
    defer { [leftover, unrelated].forEach { try? files.removeItem(at: $0) } }

    CachingAssetLoader.removeLeftoverDownloads()
    let deadline = Date().addingTimeInterval(5)
    while files.fileExists(atPath: leftover.path), Date() < deadline {
        try await Task.sleep(nanoseconds: 20_000_000)
    }
    precondition(!files.fileExists(atPath: leftover.path), "leftover download kept")
    precondition(files.fileExists(atPath: unrelated.path), "unrelated file removed")

    let current = write("divine-loop-")
    defer { try? files.removeItem(at: current) }
    CachingAssetLoader.removeLeftoverDownloads()
    try await Task.sleep(nanoseconds: 300_000_000)
    precondition(files.fileExists(atPath: current.path), "this run's download removed")
}

private func checkIdleFeedDownloadDemand() {
    var suspends = 0
    var resumes = 0
    var demand = KeptDownloadDemand()
    func update(_ complete: Bool, _ requested: Bool, _ received: Bool = false) {
        demand.update(wantsCompleteFile: complete, hasPendingRequest: requested,
            receivedWholeBody: received, suspend: { suspends += 1 }, resume: { resumes += 1 })
    }
    precondition(!demand.hasSuspended)
    update(false, false)
    update(false, false)
    precondition(suspends == 1 && resumes == 0 && demand.hasSuspended)
    update(false, true) // AVFoundation needs the first frame or seek data.
    update(false, true)
    precondition(suspends == 1 && resumes == 1)
    update(false, false)
    update(true, false) // Playback now needs the complete loop file.
    precondition(suspends == 2 && resumes == 2)
    update(false, false, true) // Let URLSession finish the fully received body.
    precondition(suspends == 2)
}

private func withFixtureServer(
    fixture: URL, supportsRanges: Bool, dropDownload: Bool,
    probeFailure: Int = 0,
    test: (URL) async throws -> Void
) async throws {
    let server = Process()
    let stdout = Pipe()
    server.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    server.arguments = ["python3", "-u", "-c", """
        import re, socket, sys, time
        from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

        body = open(sys.argv[1], "rb").read()
        supports_ranges = sys.argv[2] == "true"
        drop_download = sys.argv[3] == "true"
        probe_failure = int(sys.argv[4])
        # The moov atom ends at byte 1840, so the duration loads from this.
        cut = 2400

        class Fixture(BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_GET(self):
                match = re.match(r"bytes=(\\d+)-(\\d*)", self.headers.get("Range", ""))
                if match is None or not supports_ranges:
                    self.send_response(200)
                    self.send_header("Content-Type", "video/mp4")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    if not drop_download:
                        try:
                            for i in range(0, len(body), 16384):
                                self.wfile.write(body[i:i + 16384])
                                self.wfile.flush()
                                time.sleep(0.01)
                        except (BrokenPipeError, ConnectionResetError):
                            pass  # The loader cancelled a redundant probe.
                        return
                    if match is not None:
                        self.wfile.write(body)
                        return
                    self.wfile.write(body[:cut])
                    self.wfile.flush()
                    time.sleep(1)
                    self.connection.shutdown(socket.SHUT_RDWR)
                    return
                start = int(match.group(1))
                if probe_failure:
                    self.send_error(probe_failure)
                    return
                end = int(match.group(2)) if match.group(2) else len(body) - 1
                self.send_response(206)
                self.send_header("Content-Type", "video/mp4")
                self.send_header("Content-Range", f"bytes {start}-{end}/{len(body)}")
                self.send_header("Content-Length", str(end - start + 1))
                self.end_headers()
                self.wfile.write(body[start:end + 1])

        with ThreadingHTTPServer(("127.0.0.1", 0), Fixture) as http:
            print(http.server_port)
            http.serve_forever()
        """, fixture.path, String(supportsRanges), String(dropDownload), String(probeFailure)]
    server.standardOutput = stdout
    try server.run()
    defer {
        server.terminate()
        server.waitUntilExit()
    }
    let port = String(decoding: stdout.fileHandleForReading.availableData, as: UTF8.self)
        .trimmingCharacters(in: .whitespacesAndNewlines)
    let url = URL(string: "http://127.0.0.1:\(port)/clip.mp4")!
    try await test(url)
}

/// The tail metadata must load without consuming a second full response
/// when the server ignores Range. Count bytes received by the loader.
private func checkTailProbe(supportsRanges: Bool, probeFailure: Int = 0) async throws {
    let directory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("../../../../assets/seed_media/videos")
        .standardizedFileURL
    let clips = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
    let fixture = try clips.first { url in
        guard url.pathExtension == "mp4" else { return false }
        let data = try Data(contentsOf: url)
        return (data.range(of: Data("moov".utf8))?.lowerBound ?? 0) > 512 * 1024
    }!
    let size = try Data(contentsOf: fixture).count
    try await withFixtureServer(
        fixture: fixture, supportsRanges: supportsRanges, dropDownload: false, probeFailure: probeFailure
    ) { url in
        let (samples, continuation) = AsyncStream<Int>.makeStream()
        let loader = CachingAssetLoader(
            remoteURL: url,
            headers: ["X-Playback-Load-ID": "12345678-1234-4123-8123-123456789abc"],
            wantsCompleteFile: false,
            onPlaybackNetwork: { sample in
                if let bytes = sample["network_bytes"] as? Int { continuation.yield(bytes) }
            }
        )!
        defer { loader.cancel() }
        let duration = try await loader.asset.load(.duration)
        precondition(duration.seconds > 0)
        loader.onDownloaded = { _ in continuation.finish() }
        loader.setWantsCompleteFile(true)
        let timeout = Task {
            try await Task.sleep(nanoseconds: 10_000_000_000)
            continuation.finish()
        }
        defer { timeout.cancel() }
        var bytes = 0
        var requests = 0
        for await count in samples {
            requests += 1
            bytes += count
        }
        precondition(requests >= 2, "expected a tail probe alongside the sequential download")
        if supportsRanges && probeFailure == 0 {
            precondition(bytes > size, "the range response must supply the tail before the kept GET finishes")
        }
        precondition(bytes >= size && bytes < size + 128 * 1024, "unexpected bytes for tail probe: \(bytes)")
    }
}

/// A feed neighbour's kept GET can sit suspended for minutes, long enough for
/// the server or the network to drop it. What arrived must still play, and
/// the rest must come from ranged requests rather than failing the item.
private func checkDroppedSuspendedDownloadRecovers(supportsRanges: Bool) async throws {
    let fixture = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("../../test/fixtures/desktop_audio_portrait.mp4")
        .standardizedFileURL
    try await withFixtureServer(fixture: fixture, supportsRanges: supportsRanges, dropDownload: true) { url in
        try await checkRecoveredPlayback(url: url, fixture: fixture, supportsRanges: supportsRanges)
    }
}

private func checkRecoveredPlayback(url: URL, fixture: URL, supportsRanges: Bool) async throws {
    let loader = CachingAssetLoader(remoteURL: url, headers: [:], wantsCompleteFile: false)!
    defer { loader.cancel() }

    let duration = try await loader.asset.load(.duration)
    // Idle with nothing requested, the kept GET is suspended while the
    // server drops it.
    try await Task.sleep(nanoseconds: 2_000_000_000)

    let item = AVPlayerItem(asset: loader.asset)
    let player = AVPlayer(playerItem: item)
    player.isMuted = true
    defer { player.replaceCurrentItem(with: nil) }
    let deadline = Date().addingTimeInterval(15)
    while Date() < deadline {
        if item.status == .failed {
            throw NSError(
                domain: "HTTPPlaybackErrorTests",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "dropped suspended download failed the item: \(String(describing: item.error))"]
            )
        }
        let buffered = item.loadedTimeRanges.map { $0.timeRangeValue.end }.max() ?? .zero
        if item.status == .readyToPlay, CMTimeCompare(buffered, duration) >= 0 {
            if !supportsRanges {
                let frameTime = CMTimeMultiplyByFloat64(duration, multiplier: 0.75)
                let actual = AVAssetImageGenerator(asset: loader.asset)
                let expected = AVAssetImageGenerator(asset: AVURLAsset(url: fixture))
                for generator in [actual, expected] {
                    generator.requestedTimeToleranceBefore = .zero
                    generator.requestedTimeToleranceAfter = .zero
                }
                let actualFrame = try await actual.image(at: frameTime)
                let expectedFrame = try await expected.image(at: frameTime)
                guard let actualPixels = actualFrame.image.dataProvider?.data,
                    let expectedPixels = expectedFrame.image.dataProvider?.data,
                    actualPixels == expectedPixels
                else {
                    throw NSError(
                        domain: "HTTPPlaybackErrorTests",
                        code: 4,
                        userInfo: [NSLocalizedDescriptionKey: "recovered frame differs from the original file"]
                    )
                }
            }
            return
        }
        try await Task.sleep(nanoseconds: 50_000_000)
    }
    throw NSError(
        domain: "HTTPPlaybackErrorTests",
        code: 3,
        userInfo: [NSLocalizedDescriptionKey: "dropped suspended download never buffered to the end (status \(item.status.rawValue))"]
    )
}
