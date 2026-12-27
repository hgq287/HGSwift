import Foundation
import Domain

/// Standard API error payload returned by the backend.
private struct APIErrorEnvelope: Decodable {
    let error: APIErrorDetail?
    let message: String?

    struct APIErrorDetail: Decodable {
        let code: String?
        let message: String?
    }

    var resolvedMessage: String? {
        error?.message ?? message
    }
}

/// Async/await HTTP client built on URLSession with auth header injection and 401 token refresh.
public final class URLSessionHTTPClient: HTTPClient {
    private let baseURL: URL
    private let apiNamespace: String
    private let session: URLSession
    private let tokenProvider: (any AuthTokenProvider)?
    private let logger: AppLogger

    public init(
        baseURL: URL,
        apiNamespace: String = "api/v1",
        session: URLSession = .shared,
        tokenProvider: (any AuthTokenProvider)? = nil,
        logger: AppLogger = AppLogger(category: .network)
    ) {
        self.baseURL = baseURL
        self.apiNamespace = apiNamespace
        self.session = session
        self.tokenProvider = tokenProvider
        self.logger = logger
    }

    public func send<T: Decodable & Sendable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        let data = try await execute(endpoint, allowRetry: true)
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .custom { decoder in
                let container = try decoder.singleValueContainer()
                let raw = try container.decode(String.self)
                let withFraction = ISO8601DateFormatter()
                withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                if let date = withFraction.date(from: raw) {
                    return date
                }
                let standard = ISO8601DateFormatter()
                standard.formatOptions = [.withInternetDateTime]
                if let date = standard.date(from: raw) {
                    return date
                }
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO-8601 date: \(raw)")
            }
            return try decoder.decode(T.self, from: data)
        } catch {
            logger.error("Decoding failed for \(endpoint.path): \(error.localizedDescription)")
            throw AppError.decodingFailed
        }
    }

    public func send(_ endpoint: Endpoint) async throws {
        _ = try await execute(endpoint, allowRetry: true)
    }

    private func execute(_ endpoint: Endpoint, allowRetry: Bool) async throws -> Data {
        var request = try buildRequest(for: endpoint)

        if endpoint.requiresAuth, let token = await tokenProvider?.accessToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        logger.debug("\(endpoint.method.rawValue) \(request.url?.absoluteString ?? endpoint.path)")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            logger.error("Network error for \(endpoint.path): \(urlError.localizedDescription)")
            throw mapURLError(urlError)
        } catch {
            throw AppError.unknown(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.unknown("Invalid response from server.")
        }

        // Retry once after refreshing the token when a protected endpoint returns 401.
        if httpResponse.statusCode == 401,
           endpoint.requiresAuth,
           allowRetry,
           let tokenProvider,
           let refreshedToken = try? await tokenProvider.refreshAccessToken(),
           !refreshedToken.isEmpty {
            logger.info("Refreshed token after 401; retrying \(endpoint.path)")
            return try await execute(endpoint, allowRetry: false)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw mapStatusCode(httpResponse.statusCode, data: data)
        }

        return data
    }

    private func buildRequest(for endpoint: Endpoint) throws -> URLRequest {
        let trimmedNamespace = apiNamespace.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let trimmedPath = endpoint.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        var url = baseURL
        if !trimmedNamespace.isEmpty {
            url = url.appendingPathComponent(trimmedNamespace)
        }
        if !trimmedPath.isEmpty {
            url = url.appendingPathComponent(trimmedPath)
        }

        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw AppError.invalidInput("Invalid request URL.")
        }
        if !endpoint.queryItems.isEmpty {
            components.queryItems = endpoint.queryItems
        }
        guard let finalURL = components.url else {
            throw AppError.invalidInput("Invalid request URL components.")
        }

        var request = URLRequest(url: finalURL)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = endpoint.body
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if endpoint.body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        for (key, value) in endpoint.headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        return request
    }

    private func mapStatusCode(_ statusCode: Int, data: Data) -> AppError {
        let envelope = try? JSONDecoder().decode(APIErrorEnvelope.self, from: data)
        let message = envelope?.resolvedMessage

        switch statusCode {
        case 400, 422:
            return .invalidInput(message ?? "Please check your input and try again.")
        case 401:
            return .unauthorized
        case 403:
            return .forbidden
        case 404:
            return .notFound
        case 409:
            return .conflict(message ?? "This resource already exists.")
        default:
            return .serverError(statusCode: statusCode, message: message)
        }
    }

    private func mapURLError(_ error: URLError) -> AppError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost, .timedOut, .cannotFindHost:
            return .networkUnavailable
        default:
            return .unknown(error.localizedDescription)
        }
    }
}
