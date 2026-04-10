import Dependencies

extension PhotoGalleryClient: TestDependencyKey {
    /// Test value — unimplemented, fails if called without explicit override.
    public static let testValue = PhotoGalleryClient()

    /// Preview value — silent no-op so previews don't hit the real library.
    public static let previewValue = PhotoGalleryClient.noop
}

extension PhotoGalleryClient {
    /// A no-op client that reports `.authorized` and returns an empty
    /// identifier for every save attempt.
    public static let noop = PhotoGalleryClient(
        authorizationStatus: { .authorized },
        requestAddAuthorization: { .authorized },
        saveImageData: { _ in PhotoGalleryClient.SaveResult(localIdentifier: "") }
    )
}

extension DependencyValues {
    public var photoGalleryClient: PhotoGalleryClient {
        get { self[PhotoGalleryClient.self] }
        set { self[PhotoGalleryClient.self] = newValue }
    }
}
