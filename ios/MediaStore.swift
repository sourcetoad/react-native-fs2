import Foundation
import NitroModules

/// Every method is Android-only.
///
/// The throws happen inside `.async` rather than synchronously from the method body.
/// A synchronous throw out of a `throws -> any Promise<T>` reaches JS as
/// `MediaStore.mediaStoreQueryFile(...): ENOTSUP: ...` - Nitro prefixes the method name -
/// which breaks the `err.message.startsWith('ENOTSUP')` contract the rest of this module
/// keeps. Rejecting the promise instead delivers the message verbatim.
///
/// Stateless, so `@unchecked Sendable` is trivially true; it cannot be checked because the
/// generated `HybridMediaStoreSpec_base` superclass is not `Sendable`.
final class MediaStore: HybridMediaStoreSpec, @unchecked Sendable {
  func mediaStoreCreateFile(fileDescription: FileDescription, mediaCollection: MediaCollectionType) -> any Promise<String> {
    return .async {
      throw RuntimeError("ENOTSUP: MediaStore is not supported on iOS")
    }
  }
  
  func mediaStoreUpdateFile(uri: String, fileDescription: FileDescription, mediaCollection: MediaCollectionType) -> any Promise<String> {
    return .async {
      throw RuntimeError("ENOTSUP: MediaStore is not supported on iOS")
    }
  }
  
  func mediaStoreWriteToFile(uri: String, sourceFilePath: String) -> any Promise<Void> {
    return .async {
      throw RuntimeError("ENOTSUP: MediaStore is not supported on iOS")
    }
  }
  
  func mediaStoreCopyFromFile(sourceFilePath: String, fileDescription: FileDescription, mediaCollection: MediaCollectionType) -> any Promise<String> {
    return .async {
      throw RuntimeError("ENOTSUP: MediaStore is not supported on iOS")
    }
  }
  
  func mediaStoreQueryFile(searchOptions: MediaStoreSearchOptions) -> any Promise<MediaStoreFile?> {
    return .async {
      throw RuntimeError("ENOTSUP: MediaStore is not supported on iOS")
    }
  }
  
  func mediaStoreDeleteFile(uri: String) -> any Promise<Bool> {
    return .async {
      throw RuntimeError("ENOTSUP: MediaStore is not supported on iOS")
    }
  }
}
