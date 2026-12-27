import XCTest
import Core

final class TPLProjectNameIOSTests: XCTestCase {
    func testAppConfigHasValidDefaults() {
        let config = AppConfig.fromBundle()
        XCTAssertFalse(config.databaseName.isEmpty)
        XCTAssertFalse(config.apiNamespace.isEmpty)
    }
}
