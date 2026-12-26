import XCTest

/// Moves to film, for the pull request. Not part of the change.
final class RecordTests: XCTestCase {
  private var app = XCUIApplication()

  private func swipe(from: Double, by y: Double, speed: Double, x: Double = 0) {
    let at = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x < 0 ? 0.85 : x > 0 ? 0.15 : 0.6, dy: from))
    at.press(
      forDuration: 0.02, thenDragTo: at.withOffset(CGVector(dx: x, dy: y)), withVelocity: XCUIGestureVelocity(rawValue: speed),
      thenHoldForDuration: 0)
  }

  private func open(_ photo: Int = 3) {
    app.launchArguments = ["-show", "\(photo)"]
    app.launchWhole()
    XCTAssertTrue(app.buttons["Share"].waitToExist(timeout: 60))
    sleep(2)
  }

  func testPhoto() {
    open(5)
    swipe(from: 0.7, by: -230, speed: 700)
    sleep(1)
    swipe(from: 0.75, by: -300, speed: 800)
    sleep(1)
    swipe(from: 0.5, by: 330, speed: 900)
    sleep(1)
    swipe(from: 0.45, by: 300, speed: 900)
    sleep(2)
  }

  func testSideways() {
    open()
    swipe(from: 0.7, by: -230, speed: 700)
    sleep(2)
    swipe(from: 0.7, by: 0, speed: 900, x: -280)
    sleep(2)
    swipe(from: 0.7, by: 0, speed: 900, x: -280)
    sleep(2)
    swipe(from: 0.92, by: 0, speed: 900, x: 280)
    sleep(2)
  }

  func testTurn() {
    open(5)
    swipe(from: 0.7, by: -230, speed: 700)
    sleep(1)
    for to in [UIDeviceOrientation.landscapeLeft, .portrait] {
      XCUIDevice.shared.orientation = to
      sleep(3)
    }
  }

  func testLongRow() {
    app.launchArguments = ["-show", "5", "-manyPeople", "1"]
    app.launchWhole()
    XCTAssertTrue(app.buttons["Share"].waitToExist(timeout: 60))
    swipe(from: 0.7, by: -200, speed: 1500)
    sleep(1)
    let person = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ann'")).firstMatch
    let at = Double(person.frame.midY / app.windows.firstMatch.frame.height)
    for _ in 0..<5 {
      swipe(from: at, by: 0, speed: 900, x: -220)
      sleep(2)
    }
  }

  /// By the button, by a swipe, and slowly with the finger, there and back.
  func testRise() {
    for photo in [3, 5] {
      open(photo)
      app.buttons["Details"].firstMatch.tap()
      sleep(2)
      app.buttons["Back"].firstMatch.tap()
      sleep(2)
      swipe(from: 0.7, by: -200, speed: 1500)
      sleep(2)
      app.buttons["Back"].firstMatch.tap()
      sleep(2)
      swipe(from: 0.75, by: -260, speed: 120)
      sleep(2)
      // Pulled down by the details: the picture has to go exactly as far as the finger.
      let at = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5))
      at.press(forDuration: 0.05, thenDragTo: at.withOffset(CGVector(dx: 0, dy: 150)), withVelocity: XCUIGestureVelocity(rawValue: 100), thenHoldForDuration: 2)
      sleep(2)
    }
  }

  func testSpeeds() {
    for photo in [3, 5] {
      open(photo)
      for speed in [600.0, 750, 900, 1050, 1300] {
        for _ in 0..<3 {
          if app.buttons["Share"].exists {
            app.buttons["Details"].firstMatch.tap()
            sleep(1)
          }
          if let f = fopen("/tmp/kblog.txt", "a") {
            fputs("photo \(photo) swipe \(Int(speed))\n", f)
            fclose(f)
          }
          swipe(from: 0.5, by: 250, speed: speed)
          sleep(1)
          if let f = fopen("/tmp/kblog.txt", "a") {
            fputs(app.buttons["Share"].exists ? "  closed\n" : "  back at the stop\n", f)
            fclose(f)
          }
        }
      }
    }
  }
}
