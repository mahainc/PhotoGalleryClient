import Dependencies
import Foundation
import PhotoGalleryClient

#if canImport(Photos)
import ImageIO
import Photos
#endif

extension PhotoGalleryClient: DependencyKey {
    public static let liveValue: PhotoGalleryClient = {
        #if canImport(Photos)
            return PhotoGalleryClient(
                authorizationStatus: {
                    let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
                    return AuthorizationStatus(phStatus: status)
                },
                requestAddAuthorization: {
                    let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
                    return AuthorizationStatus(phStatus: status)
                },
                saveImageData: { data in
                    // 1. Ensure we have (or can obtain) add-only permission.
                    var status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
                    if status == .notDetermined {
                        status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
                    }
                    guard AuthorizationStatus(phStatus: status).canWrite else {
                        throw PhotoGalleryError.notAuthorized
                    }

                    // 2. Sanity-check the bytes decode as an image. We pass the
                    // raw bytes to `addResource` below to preserve EXIF metadata.
                    guard !data.isEmpty, isDecodableImage(data) else {
                        throw PhotoGalleryError.invalidImageData
                    }

                    // 3. Perform the change and capture the new asset identifier.
                    return try await withCheckedThrowingContinuation { continuation in
                        let placeholderBox = PlaceholderBox()
                        PHPhotoLibrary.shared().performChanges {
                            let request = PHAssetCreationRequest.forAsset()
                            let options = PHAssetResourceCreationOptions()
                            options.originalFilename = "AIAssistant-\(Int(Date().timeIntervalSince1970)).jpg"
                            request.addResource(with: .photo, data: data, options: options)
                            placeholderBox.identifier = request.placeholderForCreatedAsset?.localIdentifier
                        } completionHandler: { success, error in
                            if success {
                                continuation.resume(
                                    returning: SaveResult(localIdentifier: placeholderBox.identifier ?? "")
                                )
                            } else {
                                let message = error?.localizedDescription ?? "Unknown Photos error."
                                continuation.resume(throwing: PhotoGalleryError.saveFailed(message))
                            }
                        }
                    }
                }
            )
        #else
            return PhotoGalleryClient.noop
        #endif
    }()
}

#if canImport(Photos)
    extension PhotoGalleryClient.AuthorizationStatus {
        init(phStatus: PHAuthorizationStatus) {
            switch phStatus {
            case .notDetermined: self = .notDetermined
            case .restricted: self = .restricted
            case .denied: self = .denied
            case .authorized: self = .authorized
            case .limited: self = .limited
            @unknown default: self = .denied
            }
        }
    }

    /// Lightweight validation so we fail fast on non-image `Data`. Uses
    /// `CGImageSourceCreateWithData` so we never need a UIKit dependency.
    private func isDecodableImage(_ data: Data) -> Bool {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return false
        }
        return CGImageSourceGetCount(source) > 0
    }

    /// Reference box so the `performChanges` closure (which is `@Sendable` in
    /// strict concurrency) can write the placeholder identifier out to the
    /// enclosing continuation closure without capturing a mutable var.
    private final class PlaceholderBox: @unchecked Sendable {
        var identifier: String?
    }
#endif
