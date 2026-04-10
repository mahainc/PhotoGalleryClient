import Foundation

extension PhotoGalleryClient {
    /// Mirrors `PHAuthorizationStatus` for add-only access without forcing
    /// the Photos framework onto the interface target.
    public enum AuthorizationStatus: String, Sendable, Equatable, CaseIterable {
        case notDetermined
        case denied
        case restricted
        case authorized
        case limited

        /// Whether the status permits adding new assets to the library.
        public var canWrite: Bool {
            switch self {
            case .authorized, .limited: true
            case .notDetermined, .denied, .restricted: false
            }
        }
    }

    /// Describes a single successful save.
    public struct SaveResult: Sendable, Equatable {
        /// The `PHAsset.localIdentifier` of the newly created asset, when
        /// available. Empty on platforms without a real Photos library.
        public let localIdentifier: String

        public init(localIdentifier: String) {
            self.localIdentifier = localIdentifier
        }
    }
}

public enum PhotoGalleryError: Error, Sendable, Equatable {
    /// The user denied or restricted add-only access to the Photos library.
    case notAuthorized
    /// The supplied image bytes could not be decoded.
    case invalidImageData
    /// The Photos framework failed to persist the asset.
    case saveFailed(String)
}

extension PhotoGalleryError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Photo Library access denied. Enable it in Settings to save images."
        case .invalidImageData:
            return "The image could not be decoded."
        case .saveFailed(let message):
            return "Couldn't save to Photos: \(message)"
        }
    }
}
