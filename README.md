# PhotoGalleryClient

A TCA dependency client that saves images to the user's Photos library on iOS via add-only `PHPhotoLibrary` authorization. Non-iOS platforms compile but route to a no-op.

## Layout

- **`PhotoGalleryClient`** — interface: authorization status, request-add-authorization, save-image-data with EXIF preservation.
- **`PhotoGalleryClientLive`** — `PHPhotoLibrary` wrapper guarded by `#if canImport(Photos)`; registers the live `DependencyKey`.

## Installation

```swift
.package(url: "https://github.com/mahainc/PhotoGalleryClient.git", from: "0.1.0"),
```

Add `PhotoGalleryClient` to feature targets that need to save images; add `PhotoGalleryClientLive` to the app target.

## Permissions

The live impl requests **add-only** Photos authorization on demand. Declare the matching usage description in your app's `Info.plist`:

```xml
<key>NSPhotoLibraryAddUsageDescription</key>
<string>Save generated images to your photo library.</string>
```

## Usage

```swift
import PhotoGalleryClient
import ComposableArchitecture

@Reducer
struct ImageDetailFeature {
    @ObservableState
    struct State {
        var imageData: Data
        var saveError: String?
    }

    enum Action {
        case saveTapped
        case saveSucceeded(PhotoGalleryClient.SaveResult)
        case saveFailed(String)
    }

    @Dependency(\.photoGalleryClient) var photoGalleryClient

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .saveTapped:
                return .run { [imageData = state.imageData] send in
                    do {
                        let result = try await photoGalleryClient.saveImageData(imageData)
                        await send(.saveSucceeded(result))
                    } catch {
                        await send(.saveFailed(error.localizedDescription))
                    }
                }

            case .saveSucceeded:
                return .none

            case .saveFailed(let message):
                state.saveError = message
                return .none
            }
        }
    }
}
```

## Errors

- `PhotoGalleryError.notAuthorized` — user declined or restricted Photos add-only permission.
- `PhotoGalleryError.invalidImageData` — bytes don't decode via `CGImageSourceCreateWithData`.
- `PhotoGalleryError.saveFailed(message)` — `PHPhotoLibrary` rejected the change.

## Testing

`@DependencyClient` generates unimplemented `testValue` defaults:

```swift
let store = TestStore(initialState: ImageDetailFeature.State(imageData: pngData)) {
    ImageDetailFeature()
} withDependencies: {
    $0.photoGalleryClient.saveImageData = { _ in .init(localIdentifier: "test-id") }
}
```

## Dependencies

- `swift-composable-architecture` from 1.25.5

## Platform support

- iOS 17+ (full functionality)
- macOS 14+ (compiles, Live falls back to `.noop`)

## License

MIT — see [LICENSE](./LICENSE).
