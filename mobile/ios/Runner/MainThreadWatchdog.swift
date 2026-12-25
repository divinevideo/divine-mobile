// ABOUTME: Samples the main thread's call stack while it is blocked.
// ABOUTME: Dart logs the samples with the hang they belong to (AppHangMonitor).

import Flutter
import Foundation

/// Watches the main run loop from a background queue and samples the main
/// thread once it has been stuck in one pass for `blockedAfter`.
///
/// Dart runs on the main thread, so a sample shows whichever of Dart, a plugin
/// or UIKit is holding it.
final class MainThreadWatchdog {
  static let channelName = "org.openvine/main_thread_stacks"

  /// How long the main thread is stuck before it is sampled, and how often
  /// it is sampled from then on.
  static let blockedAfter: UInt64 = 500_000_000

  /// Ten seconds' worth. The first samples of a longer hang are kept.
  static let maximumSamples = 20
  /// Building or laying out a deep widget tree nests hundreds of calls, and
  /// comparing samples needs their outermost ones. Dart knows this limit too:
  /// `MainThreadSample.maximumFrames`.
  static let maximumFrames = 1024

  private struct Sample {
    let takenAt: UInt64
    let addresses: [UInt]
  }

  private let lock = NSLock()
  /// When the run loop last made progress, or nil while it waits for work.
  private var busySince: UInt64?
  private var sampledHang: UInt64?
  private var samples: [Sample] = []

  private var observers: [CFRunLoopObserver] = []
  private var timer: DispatchSourceTimer?

  deinit { stop() }

  /// Starts watching. Call on the main thread.
  func start() {
    guard timer == nil else { return }
    MainThreadStackSamplerAttach()
    // UIKit lays out and draws in observers of `beforeWaiting`, so the thread
    // only counts as waiting after the last of those: hence two observers.
    observe(.allActivities, order: .min, waiting: false)
    observe(.beforeWaiting, order: .max, waiting: true)

    let timer = DispatchSource.makeTimerSource(
      queue: DispatchQueue(label: "org.openvine.main-thread-watchdog", qos: .userInitiated)
    )
    timer.schedule(
      deadline: .now() + .nanoseconds(Int(Self.blockedAfter)),
      repeating: .nanoseconds(Int(Self.blockedAfter)),
      leeway: .milliseconds(50)
    )
    timer.setEventHandler { [weak self] in self?.sampleIfBlocked() }
    timer.resume()
    self.timer = timer
  }

  func stop() {
    timer?.cancel()
    timer = nil
    for observer in observers {
      CFRunLoopRemoveObserver(CFRunLoopGetMain(), observer, .commonModes)
    }
    observers = []
    lock.lock()
    busySince = nil
    lock.unlock()
  }

  /// Returns the latest hang's samples, oldest first, and forgets them. Looking
  /// up the names takes time, so call it off the main thread.
  func take() -> [[String: Any]] {
    lock.lock()
    let taken = samples
    samples = []
    lock.unlock()
    var names: [UInt: String] = [:]
    let stacks = taken.map { sample in
      sample.addresses.map { address -> String in
        if let name = names[address] { return name }
        let name = Self.describe(address)
        names[address] = name
        return name
      }
    }
    // Read last, or the ages would leave out the time the names took.
    let now = DispatchTime.now().uptimeNanoseconds
    return zip(taken, stacks).map { sample, frames in
      ["age_ms": Int((now - sample.takenAt) / 1_000_000), "frames": frames]
    }
  }

  private func observe(_ activity: CFRunLoopActivity, order: CFIndex, waiting: Bool) {
    guard let observer = CFRunLoopObserverCreateWithHandler(
      nil, activity.rawValue, true, order, { [weak self] _, _ in
        self?.recordProgress(waiting: waiting)
      }
    ) else { return }
    CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
    observers.append(observer)
  }

  private func recordProgress(waiting: Bool) {
    lock.lock()
    busySince = waiting ? nil : DispatchTime.now().uptimeNanoseconds
    lock.unlock()
  }

  private func sampleIfBlocked() {
    lock.lock()
    let hang = busySince
    let isFull = hang == sampledHang && samples.count >= Self.maximumSamples
    lock.unlock()
    guard let hang, !isFull,
          DispatchTime.now().uptimeNanoseconds - hang >= Self.blockedAfter
    else { return }

    var addresses = [UInt](repeating: 0, count: Self.maximumFrames)
    let count = Int(MainThreadStackSamplerCapture(&addresses, Int32(addresses.count)))
    guard count > 0 else { return }
    let sample = Sample(
      takenAt: DispatchTime.now().uptimeNanoseconds,
      addresses: Array(addresses.prefix(count))
    )
    lock.lock()
    if sampledHang != hang {
      sampledHang = hang
      samples = []
    }
    samples.append(sample)
    lock.unlock()
  }

  /// `App+0x1a2b3c`, an offset to look up in the symbols of the build or of
  /// the iOS version. iPhones hide the names of most system functions; those
  /// they do have are added, as in `UIKitCore+0x1a2b3c -[UIView layoutSubviews]`.
  static func describe(_ address: UInt) -> String {
    var info = Dl_info()
    guard let pointer = UnsafeRawPointer(bitPattern: address),
          dladdr(pointer, &info) != 0, let path = info.dli_fname, let base = info.dli_fbase
    else { return "0x" + String(address, radix: 16) }
    let image = String(cString: path)
    let offset = (image as NSString).lastPathComponent
      + "+0x" + String(address - UInt(bitPattern: base), radix: 16)
    // The app's own names are stripped: the nearest left would be a wrong one.
    guard !image.contains("/\(Bundle.main.bundleURL.lastPathComponent)/"),
          let symbol = info.dli_sname.map({ String(cString: $0) }), symbol != "<redacted>"
    else { return offset }
    return "\(offset) \(symbol)"
  }
}

/// Lets Dart start and stop a `MainThreadWatchdog` and take its samples.
enum MainThreadWatchdogChannel {
  static func setup(messenger: FlutterBinaryMessenger) {
    let watchdog = MainThreadWatchdog()
    let channel = FlutterMethodChannel(
      name: MainThreadWatchdog.channelName,
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "start":
        watchdog.start()
        result(nil)
      case "stop":
        watchdog.stop()
        result(nil)
      case "take":
        DispatchQueue.global(qos: .userInitiated).async {
          let samples = watchdog.take()
          DispatchQueue.main.async { result(samples) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
