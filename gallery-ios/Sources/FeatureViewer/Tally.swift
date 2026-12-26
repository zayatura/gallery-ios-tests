import Foundation

/// Test only: how often the page's parts are asked to do something.
@_spi(Bench) public enum Tally {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var counts: [String: Int] = [:]
  public static func add(_ name: String) { lock.withLock { counts[name, default: 0] += 1 } }
  public static func take() -> [String: Int] {
    lock.withLock {
      let all = counts
      counts = [:]
      return all
    }
  }
}
