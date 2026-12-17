import XCTest
@testable import AppLanguage

final class BridgeTests: XCTestCase {
    func testDevices() {
        let devices = Device.parse("List of devices attached\nA unauthorized transport_id:42\nemulator-5554 device model:Test_Phone transport_id:3\n")
        XCTAssertEqual(devices.count, 2)
        XCTAssertFalse(devices[0].online)
        XCTAssertEqual(Bridge.bundled.target(devices[1]), ["-t", "3"])
        XCTAssertEqual(devices[1].model, "Test Phone")
    }
    func testPreferences() {
        XCTAssertEqual(Bridge.preference("Locales for a for user 0 are []"), "")
        XCTAssertEqual(Bridge.preference("Locales for a for user 0 are [zh-Hant-TW,en-US]"), "zh-Hant-TW,en-US")
        XCTAssertNil(Bridge.preference("Error []"))
        XCTAssertTrue(Bridge.validPackage("com.example_app.debug"))
        XCTAssertFalse(Bridge.validPackage("com.example; reboot"))
        XCTAssertFalse(Bridge.validTag("en-US\n"))
    }
    func testFallbackArtwork() {
        let text = "PKG\ta.b\tQDEyMyAtPiBDT1JPUw==\tAQID\nPKG\tc.d\t\t\nPKG\te.f\tQQ==\t"
        let rows = Bridge.parseArtwork(text, ids: ["a.b", "c.d"])
        XCTAssertEqual(rows["a.b"]?.name, "COROS")
        XCTAssertEqual(rows["a.b"]?.icon, Data([1, 2, 3]))
        XCTAssertNil(rows["c.d"]?.icon)
        XCTAssertNil(rows["c.d"]?.name)
        XCTAssertNil(rows["e.f"])
    }
}
