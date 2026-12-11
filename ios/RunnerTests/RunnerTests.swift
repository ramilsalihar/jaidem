import Flutter
import UIKit
import UserNotifications
import XCTest

class RunnerTests: XCTestCase {

  func testLaunchCreatesFlutterWindowScene() throws {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    )
    XCTAssertTrue(scene.delegate is FlutterSceneDelegate)
    let controller = try XCTUnwrap(
      scene.windows.compactMap { $0.rootViewController as? FlutterViewController }.first
    )
    XCTAssertNotNil(controller.engine)
  }

  func testPluginsRegisterWithImplicitEngine() {
    XCTAssertTrue(UIApplication.shared.delegate is FlutterImplicitEngineDelegate)
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    let controller = scene?.windows.compactMap {
      $0.rootViewController as? FlutterViewController
    }.first
    XCTAssertTrue(controller?.engine.hasPlugin("FLTFirebaseCorePlugin") == true)
    XCTAssertTrue(controller?.engine.hasPlugin("FLTFirebaseMessagingPlugin") == true)
    XCTAssertTrue(controller?.engine.hasPlugin("FlutterLocalNotificationsPlugin") == true)
    XCTAssertTrue(
      UNUserNotificationCenter.current().delegate === UIApplication.shared.delegate
    )
  }

  func testLaunchDisplaysFlutterFrameBeforeNotificationPermission() throws {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    )
    let controller = try XCTUnwrap(
      scene.windows.compactMap { $0.rootViewController as? FlutterViewController }.first
    )
    let frame = XCTNSPredicateExpectation(
      predicate: NSPredicate { _, _ in controller.isDisplayingFlutterUI }, object: nil
    )
    XCTAssertEqual(XCTWaiter.wait(for: [frame], timeout: 20), .completed)
  }

}
