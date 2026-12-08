// ABOUTME: The Watch's HTTPS requests to Divine's servers.
// ABOUTME: watchOS allows an ordinary app HTTPS only, so nothing here opens a socket.

import Foundation

/// Fetches `url` and returns the body with the response. Injected so tests
/// answer from fixtures.
typealias WatchHTTPGet = @Sendable (URL) async throws -> (Data, HTTPURLResponse)

enum WatchHTTP {
  /// No cookies, no cache and no credentials: every request is anonymous.
  private static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.timeoutIntervalForRequest = 20
    configuration.timeoutIntervalForResource = 40
    configuration.urlCache = nil
    configuration.httpCookieStorage = nil
    return URLSession(configuration: configuration)
  }()

  private static let userAgent: String = {
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    return "DivineWatch/\(version ?? "0")"
  }()

  /// A JSON GET. Throws unless the answer comes over HTTPS from the host that
  /// was asked, so a redirect cannot stand in for one of Divine's servers.
  static let get: WatchHTTPGet = { url in
    var request = URLRequest(url: url)
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
    let (data, response) = try await session.data(for: request)
    try Task.checkCancellation()
    guard let http = response as? HTTPURLResponse,
      http.url?.scheme?.lowercased() == "https",
      http.url?.host?.lowercased() == url.host?.lowercased()
    else { throw WatchFeedError.invalidResponse }
    return (data, http)
  }
}
