import Dependencies
import DependenciesMacros
import Foundation

/// A dependency client for saving images to the user's Photos library.
///
/// Usage in a reducer:
/// ```swift
/// @Dependency(\.photoGalleryClient) var photoGalleryClient
///
/// case .saveTapped:
///     return .run { [photoGalleryClient] send in
///         do {
///             _ = try await photoGalleryClient.saveImageData(data)
///             await send(.saveSucceeded)
///         } catch {
///             await send(.saveFailed(error.localizedDescription))
///         }
///     }
/// ```
///
/// On iOS the live implementation routes through `PHPhotoLibrary` and
/// requests add-only authorization on demand. On other platforms the client
/// falls back to a no-op.
@DependencyClient
public struct PhotoGalleryClient: Sendable {
    /// Returns the current add-only authorization status.
    public var authorizationStatus: @Sendable () -> PhotoGalleryClient.AuthorizationStatus = { .notDetermined }

    /// Prompts the user for add-only authorization if needed. Returns the
    /// resulting authorization status.
    public var requestAddAuthorization: @Sendable () async -> PhotoGalleryClient.AuthorizationStatus = {
        .notDetermined
    }

    /// Saves the given encoded image data (PNG, JPEG, HEIC, etc.) to the
    /// user's Photos library. Preserves the original file's EXIF metadata.
    ///
    /// Throws `PhotoGalleryError.notAuthorized` if the user denies permission,
    /// `PhotoGalleryError.invalidImageData` if the data cannot be interpreted
    /// as an image, or `PhotoGalleryError.saveFailed` if the Photos framework
    /// rejects the save.
    public var saveImageData: @Sendable (_ data: Data) async throws -> PhotoGalleryClient.SaveResult
}
