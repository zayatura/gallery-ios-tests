import Darwin
import Foundation
@_spi(Bench) import FeatureViewer

/// Test only: each second one line in the Mac's /tmp, with how long the main thread has not answered, what it used and what the page did.
enum Watching {
  nonisolated(unsafe) static var asked = 0.0
  nonisolated(unsafe) static var hasAnswered = true
  static func begin() {
    let main = mach_thread_self(), path = "/tmp/bench-tally.txt"
    if !FileManager.default.fileExists(atPath: path) { FileManager.default.createFile(atPath: path, contents: nil) }
    guard let file = FileHandle(forWritingAtPath: path) else { return }
    _ = try? file.seekToEnd()
    let watcher = Thread {
      while true {
        Thread.sleep(forTimeInterval: 1)
        let now = ProcessInfo.processInfo.systemUptime
        let lag = hasAnswered ? 0 : now - asked
        if hasAnswered {
          asked = now
          hasAnswered = false
          DispatchQueue.main.async { hasAnswered = true }
        }
        var info = thread_basic_info()
        var n = mach_msg_type_number_t(MemoryLayout<thread_basic_info>.size / MemoryLayout<integer_t>.size)
        _ = withUnsafeMutablePointer(to: &info) {
          $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { thread_info(main, thread_flavor_t(THREAD_BASIC_INFO), $0, &n) }
        }
        let used = Double(info.user_time.seconds + info.system_time.seconds) + Double(info.user_time.microseconds + info.system_time.microseconds) / 1e6
        var all = rusage()
        getrusage(RUSAGE_SELF, &all)
        let whole = Double(all.ru_utime.tv_sec + all.ru_stime.tv_sec)
        let did = Tally.take().sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
        let line = String(format: "%.0f lag %.1f main %.2f state %d all %.0f | ", Date().timeIntervalSince1970, lag, used, info.run_state, whole) + did + "\n"
        try? file.write(contentsOf: Data(line.utf8))
      }
    }
    watcher.qualityOfService = .userInteractive
    watcher.start()
  }
}
