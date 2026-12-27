import Foundation

/// Typed app configuration read safely from Info.plist (populated by xcconfig files).
public struct AppConfig: Sendable, Equatable {
    public let environment: AppEnvironment
    public let apiBaseURL: URL
    public let apiNamespace: String
    public let databaseName: String
    public let appVersion: String
    public let buildNumber: String
    public let bundleIdentifier: String

    public init(
        environment: AppEnvironment = .mock,
        apiBaseURL: URL = URL(string: "http://localhost:4010")!,
        apiNamespace: String = "api/v1",
        databaseName: String = "MultiPlatformApp.sqlite",
        appVersion: String = "1.0.0",
        buildNumber: String = "1",
        bundleIdentifier: String = "com.hgswift.MultiPlatformApp"
    ) {
        self.environment = environment
        self.apiBaseURL = apiBaseURL
        self.apiNamespace = apiNamespace
        self.databaseName = databaseName
        self.appVersion = appVersion
        self.buildNumber = buildNumber
        self.bundleIdentifier = bundleIdentifier
    }

    /// Reads configuration from the given bundle with safe defaults and no force-unwraps.
    public static func fromBundle(_ bundle: Bundle = .main) -> AppConfig {
        let info = bundle.infoDictionary ?? [:]

        let envRaw = (info["API_ENVIRONMENT"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let environment = envRaw.flatMap(AppEnvironment.init(rawValue:)) ?? .mock

        let baseURLString = (info["API_BASE_URL"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let defaultURL = URL(string: "http://localhost:4010")!
        let apiBaseURL = baseURLString.flatMap { $0.isEmpty ? nil : URL(string: $0) } ?? defaultURL

        let namespaceRaw = (info["API_NAMESPACE"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiNamespace = (namespaceRaw?.isEmpty == false) ? namespaceRaw! : "api/v1"

        let dbNameRaw = (info["DATABASE_NAME"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let databaseName = (dbNameRaw?.isEmpty == false) ? dbNameRaw! : "MultiPlatformApp.sqlite"

        let appVersion = (info["CFBundleShortVersionString"] as? String) ?? "1.0.0"
        let buildNumber = (info["CFBundleVersion"] as? String) ?? "1"
        let bundleIdentifier = bundle.bundleIdentifier ?? "com.hgswift.MultiPlatformApp"

        return AppConfig(
            environment: environment,
            apiBaseURL: apiBaseURL,
            apiNamespace: apiNamespace,
            databaseName: databaseName,
            appVersion: appVersion,
            buildNumber: buildNumber,
            bundleIdentifier: bundleIdentifier
        )
    }

    /// Safe path for the local SQLite database inside Application Support.
    public func databaseURL(fileManager: FileManager = .default) -> URL? {
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let appFolder = appSupport.appendingPathComponent(bundleIdentifier, isDirectory: true)
        try? fileManager.createDirectory(at: appFolder, withIntermediateDirectories: true)
        return appFolder.appendingPathComponent(databaseName)
    }
}
