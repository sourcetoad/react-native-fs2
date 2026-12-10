# Upgrading

## Migrating from v4.x to v5.0

v5.0 moves to [Nitro Modules](https://github.com/mrousavy/nitro) 1.0 so that react-native-fs2 links in
React Native apps that build iOS with Swift Package Manager (SwiftPM), the default from React Native 0.89.
Your JavaScript does not change (one type tightened, below); your app's build setup does.

> **CocoaPods apps stay on 4.x.** Nitro 1.0 ships no CocoaPods sources, so 5.x cannot be built with CocoaPods.
> `RNFS2.podspec` in 5.x is an empty stub: a CocoaPods app that upgrades gets an empty pod and a runtime error
> that the native module is not registered. 4.x will be maintained with fixes on a `4.x` branch.

See the [compatibility table](./README.md#compatibility) in the README to pick a version.

### Requirements

- React Native `>=0.88.0`.
- `react-native-nitro-modules` and `nitro-core` at exactly `1.0.0-nightly.141.gd8c0fd3b1c0d`. Nightlies change between builds, so do not use a `^` or `~` range.
- iOS: SwiftPM, Xcode 27 / Swift 6.4 (the library's `Package.swift` uses `swift-tools-version: 6.4`), iOS 16+.

### Upgrade checklist

1. **Upgrade React Native to 0.88 or newer.** The example app is on 0.89.0.
2. **Install the library and the Nitro nightly:**
   ```bash
   npm i --save react-native-fs2@5.0.0-alpha.0
   npm i --save --save-exact react-native-nitro-modules@1.0.0-nightly.141.gd8c0fd3b1c0d nitro-core@1.0.0-nightly.141.gd8c0fd3b1c0d
   ```
3. **Convert iOS to SwiftPM.** In your app directory:
   ```bash
   npx react-native spm add --deintegrate
   ```
   If `pod deintegrate` crashes with a Ruby `Encoding::CompatibilityError`, run it with a UTF-8 locale:
   ```bash
   LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 npx react-native spm add --deintegrate
   ```
   The log should show `Self-managed: RNFS2 → … (using its own Package.swift)`.
4. **Check every other native dependency ships a `Package.swift`.** A dependency without one fails the SwiftPM setup with `Package.swift is missing`. For example, `react-native-safe-area-context` 5.9.1 fails; 5.11.1 works.
5. **Adopt the UIScene life cycle (iOS 27 SDK).** Apps built with the iOS 27 SDK must use a scene delegate: add a `SceneDelegate` that creates the window and starts React Native, and a `UIApplicationSceneManifest` entry in `Info.plist` pointing at it. See [`example/ios/Fs2Example/AppDelegate.swift`](./example/ios/Fs2Example/AppDelegate.swift) and [`example/ios/Fs2Example/Info.plist`](./example/ios/Fs2Example/Info.plist).
6. **Remove any `sourceURL(for bridge:)` override** from your `AppDelegate`. React Native 0.89 dropped the bridge API.
7. **Android on React Native 0.89: work around a Nitro nightly build failure.** `react-native-nitro-modules` 1.0 nightly fails to compile with `'folly/folly-config.h' file not found`, because React Native 0.89's prefab no longer exports `FOLLY_NO_CONFIG`. RNFS2's own native code is not affected. Until Nitro fixes it upstream, add this to your app's `android/build.gradle` (as the example does):
   ```gradle
   // Workaround: react-native-nitro-modules 1.0 nightly misses FOLLY_NO_CONFIG with RN 0.89 prefab; remove when fixed upstream.
   subprojects { p ->
       if (p.name == "react-native-nitro-modules") {
           p.plugins.withId("com.android.library") {
               p.android.defaultConfig.externalNativeBuild.cmake.cppFlags("-DFOLLY_NO_CONFIG=1")
           }
       }
   }
   ```

### Breaking Changes

#### `DownloadEventResult.headers` is typed `Record<string, string>`

Nitro 1.0 removed `AnyMap`, so the `headers` field of the event passed to `downloadFile`'s callbacks (`begin`, `progress`, …) is now typed
`Record<string, string>`. The runtime value is the same plain object of header names to values; only code that relied
on the `AnyMap` type needs updating. The rest of the public JS API is unchanged.

### Other changes

- (iOS) The privacy manifest now ships in the SwiftPM resource bundle, `RNFS2_RNFS2.bundle/PrivacyInfo.xcprivacy`.
- (iOS) Stream read/write loops run at user-initiated priority instead of background, so paused or backpressured streams no longer stall.

## Migrating from v3.x to v4.x

The v4.x release rewrites the native bridge on [Nitro Modules](https://github.com/mrousavy/nitro).
Most call sites are unchanged, but there are real breaking changes — read this document before
upgrading.

### Installation

1. **Install peer dependency:** - `react-native-nitro-modules`

Requires React Native `>=0.82.0` and `react-native-nitro-modules@^0.37.1`.

### Breaking Changes

#### Timestamps are numbers, not Dates

```typescript
// v3.x
const items = await RNFS.readDir(path);
const date = items[0].mtime; // Date object

// v4.x
const items = await RNFS.readDir(path);
const timestamp = items[0].mtime; // number (ms since epoch)
const date = new Date(items[0].mtime);
```

Affects `ctime` and `mtime` on both `readDir()` and `stat()`.

#### `MediaStore` moved to a named export

`RNFS.MediaStore` is gone. Reading it off the default export gives `undefined`, and calling a method on it throws. Import it directly — see the [MediaStore](./README.md#mediastore) section of the README.

```typescript
// v3.x
import RNFS from 'react-native-fs2';
await RNFS.MediaStore.queryMediaStore({ ... });

// v4.x
import { MediaStore } from 'react-native-fs2';
await MediaStore.queryMediaStore({ ... });
```

#### `queryMediaStore` result shape changed, and can be `undefined`

- Type renamed `MediaStoreQueryResult` → `MediaStoreFile`, and `FileDescriptor` → `FileDescription`.
- Property renamed `contentUri` → `uri`. New fields: `name`, `mimeType`, `size`, `dateAdded`, `dateModified`, `relativePath`.
- The return type is now `Promise<MediaStoreFile | undefined>` — a query that matches nothing resolves `undefined` instead of rejecting.

#### `MkdirOptions` keys renamed

`NSURLIsExcludedFromBackupKey` → `excludedFromBackup`, `NSFileProtectionKey` → `fileProtection`. Passed inline this is a compile error — TypeScript rejects the unknown key and suggests the new name. It only slips through silently if the options object reaches the call as a separately-typed variable, so check those by hand.

#### `FileOptions.NSFileProtectionKey` renamed to `fileProtection`

`writeFile`, `moveFile` and `copyFile` still accept iOS file protection, as they did in 3.x — `writeFile` through its encoding argument, `moveFile`/`copyFile` through a third parameter, but the key is renamed and its type narrowed from `string` to the `FileProtectionType` union.

```typescript
// v3.x
await RNFS.writeFile(path, data, { encoding: 'utf8', NSFileProtectionKey: 'NSFileProtectionComplete' });
await RNFS.moveFile(from, to, { NSFileProtectionKey: 'NSFileProtectionComplete' });

// v4.x
await RNFS.writeFile(path, data, { encoding: 'utf8', fileProtection: 'NSFileProtectionComplete' });
await RNFS.moveFile(from, to, { fileProtection: 'NSFileProtectionComplete' });
```

Passed inline the old key is a compile error. It only slips through silently if the options object reaches the call as a separately-typed variable, so check those by hand.

#### `moveFile` and `copyFile` overwrite an existing destination on iOS

In 3.x these failed on iOS if something already existed at `destPath`, while Android
overwrote it. Both platforms now overwrite.

```typescript
// v3.x on iOS: rejects if dest exists. On Android: overwrites.
// v4.x on both: overwrites, destroying whatever was at dest.
await RNFS.copyFile(src, dest);
```

This is silent — nothing warns you, and the previous contents are gone. If you relied on the iOS rejection to avoid clobbering a file, check with `exists()` first:

```typescript
if (await RNFS.exists(dest)) throw new Error('refusing to overwrite');
await RNFS.copyFile(src, dest);
```

Only a *successful* call overwrites. If the source does not exist the call rejects and the destination is left exactly as it was:

```typescript
await RNFS.writeFile(dest, 'important', 'utf8');
await RNFS.moveFile('/does/not/exist', dest); // rejects with ENOENT
await RNFS.readFile(dest, 'utf8'); // still 'important'
```

A directory destination is also handled now: passing one appends the source filename rather than failing, and missing parent directories are created.

#### `downloadFile`: the `resumable` callback is now `canBeResumed`

```typescript
// v3.x
RNFS.downloadFile({ fromUrl, toFile, resumable: () => {} });

// v4.x
RNFS.downloadFile({ fromUrl, toFile, canBeResumed: (event) => {} });
```

An unmigrated `resumable: () => {}` is ignored — it never fires.

#### `downloadFile` only writes `toFile` on a 2xx response

A non-2xx response leaves `toFile` untouched — an existing file there is not replaced by the error body — and the promise resolves with the real status code and `bytesWritten: 0`. Check `statusCode` before treating the download as successful:

```typescript
const { promise } = RNFS.downloadFile({ fromUrl, toFile });
const { statusCode, bytesWritten } = await promise;

if (statusCode !== 200) {
  // toFile was not written; whatever was there before is intact.
}
```

This holds whether the server declares a `Content-Length`.

#### `completeHandlerIOS` was removed

There is no replacement in 4.0. Background downloads (`background: true`) still start on iOS, but the library cannot invoke the system completion handler when one finishes while the app is suspended. Treat background downloads as unsupported in 4.0 if you relied on that handler.

#### Constants are `''`, not `null` or `undefined`, where they do not apply

Every constant is a `string` and is `''` on the platform that does not provide it. In 3.x these were a mix of `null` (Android's external paths) and `undefined` (keys missing from the native map entirely), so a `=== null` or `=== undefined` check needs updating:

```typescript
// v3.x
if (RNFS.ExternalStorageDirectoryPath !== null) { }

// v4.x — '' is falsy, so a plain truthiness check works on both
if (RNFS.ExternalStorageDirectoryPath) { }
```

### Need Help?

If you encounter issues during migration:
1. Check the [CHANGELOG.md](./CHANGELOG.md) for detailed changes
2. Review [FILE_STREAM.md](./docs/FILE_STREAM.md) for streaming API
3. Open an issue on [GitHub](https://github.com/sourcetoad/react-native-fs2/issues)
