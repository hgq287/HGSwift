import XCTest
import Core

final class MultiPlatformAppMacOSTests: XCTestCase {
    func testAppConfigHasValidDefaults() {
        let config = AppConfig.fromBundle()
        XCTAssertFalse(config.databaseName.isEmpty)
        XCTAssertFalse(config.apiNamespace.isEmpty)
    }
}
