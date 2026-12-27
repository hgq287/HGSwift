import Foundation

/// Shared error type used across all layers of the app.
public enum AppError: Error, LocalizedError, Equatable, Sendable {
    case invalidInput(String)
    case unauthorized
    case forbidden
    case notFound
    case conflict(String)
    case networkUnavailable
    case serverError(statusCode: Int, message: String?)
    case decodingFailed
    case storageFailed(String)
    case unknown(String)

    public var errorDescription: String? {
        switch self {
        case .invalidInput(let message):
            return message
        case .unauthorized:
            return "Your session has expired or your credentials are not valid. Please sign in again."
        case .forbidden:
            return "You do not have permission to perform this action."
        case .notFound:
            return "The item you are looking for could not be found."
        case .conflict(let message):
            return message
        case .networkUnavailable:
            return "Cannot reach the server. Please check your internet connection."
        case .serverError(let statusCode, let message):
            if let message, !message.isEmpty {
                return message
            }
            return "The server returned an error (HTTP \(statusCode))."
        case .decodingFailed:
            return "Could not read the response from the server."
        case .storageFailed(let message):
            return "Local storage error: \(message)"
        case .unknown(let message):
            return message.isEmpty ? "Something went wrong. Please try again." : message
        }
    }
}
