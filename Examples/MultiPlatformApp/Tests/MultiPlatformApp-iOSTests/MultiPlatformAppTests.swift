import XCTest
import Core

final class MultiPlatformAppIOSTests: XCTestCase {
    func testAppConfigHasValidDefaults() {
        let config = AppConfig.fromBundle()
        XCTAssertFalse(config.databaseName.isEmpty)
        XCTAssertFalse(config.apiNamespace.isEmpty)
    }
}
