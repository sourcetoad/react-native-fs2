# Changelog

# v5.0.0-alpha.0 (Unreleased)
 * **Breaking:** Moves to [Nitro Modules](https://nitro.margelo.com) 1.0 nightly. `react-native-nitro-modules` and `nitro-core` are required at exactly `1.0.0-nightly.141.gd8c0fd3b1c0d`.
 * **Breaking:** Requires React Native >= 0.88.
 * **Breaking:** iOS builds through Swift Package Manager only, via the library's own `Package.swift` (requires Xcode 27 / Swift 6.4). `RNFS2.podspec` is now an empty stub, so CocoaPods apps must stay on 4.x.
 * (iOS) The privacy manifest now ships in the SwiftPM resource bundle (`RNFS2_RNFS2.bundle/PrivacyInfo.xcprivacy`).
 * (iOS) Stream read/write loops run at user-initiated priority instead of background, so paused or backpressured streams no longer stall.
 * `DownloadEventResult.headers` is typed `Record<string, string>` (was Nitro's `AnyMap`); the runtime shape is unchanged. The rest of the public JS API is unchanged; native objects are now constructed with `new` internally.
 * Example app upgraded to React Native 0.89.
 * See [UPGRADING.md](./UPGRADING.md) for upgrade instructions and the compatibility table in [README.md](./README.md#compatibility).

# v4.0.2 (October 28, 2026)
 * [#155](https://github.com/sourcetoad/react-native-fs2/pull/155) - Improve Android 10 (Samsung) MediaStore handling.

# v4.0.1 (October 27, 2026)
 * [#146](https://github.com/sourcetoad/react-native-fs2/pull/146) - Fix Android 10 MediaStore bug with pending intent of a file.

# v4.0.0 (September 15, 2026)
 * Rewritten on [Nitro Modules](https://nitro.margelo.com) — direct JSI bindings, end-to-end type safety.
 * New file streaming API (beta) for large files, see [FILE_STREAM.md](./docs/FILE_STREAM.md).
 * Native `ArrayBuffer` support for reads and writes; no extra dependencies required.
 * Android modules rewritten in Kotlin; iOS in Swift.
 * Ports [#105](https://github.com/sourcetoad/react-native-fs2/pull/105) - Improve handling for Android Content URIs.
 * (Android) `exists()` and `unlink()` now resolve `content://` URIs to the underlying file. In 3.x they operated on the raw string, so a content URI never existed and could not be unlinked.
 * Requires `react-native-nitro-modules` and React Native >= 0.82.
 * See [UPGRADING.md](./UPGRADING.md) for upgrade instructions.

# v3.4.2 (March 9, 2026)
 * [#111](https://github.com/sourcetoad/react-native-fs2/pull/111) - Move CI to Node 24

# v3.4.1 (March 9, 2026)
 * [#109](https://github.com/sourcetoad/react-native-fs2/pull/109) - Fix OIDC publish

# v3.4.0 (March 9, 2026)
 * [#92](https://github.com/sourcetoad/react-native-fs2/pull/92) - Upgrade to RN82.
 * [#103](https://github.com/sourcetoad/react-native-fs2/pull/103) - Adds Trusted Publishing
 * [#105](https://github.com/sourcetoad/react-native-fs2/pull/105) - Improve handling for Android Content URIs

# v3.3.4 (June 6, 2025)
 * [#85](https://github.com/sourcetoad/react-native-fs2/pull/85) - Upgrade example app to RN 79.
 * [#84](https://github.com/sourcetoad/react-native-fs2/pull/84) - MediaStore improvements with IS_PENDING flag for Android 29+.

# v3.3.3 (April 16, 2025)
 * [#82](https://github.com/sourcetoad/react-native-fs2/pull/82) - Move to `try-with-resources` to close streams.

# v3.3.2 (November 15, 2024)
 * Fix peering for greater than RN74

# v3.3.1 (October 14, 2024)
 * [#70](https://github.com/sourcetoad/react-native-fs2/pull/70) - Support for update media file.

# v3.3.0 (October 14, 2024)
 * [#68](https://github.com/sourcetoad/react-native-fs2/pull/68) - Media file support.
 * Automatic updates via Dependabot

# v3.2.1 (July 16, 2024)
 * [#52](https://github.com/sourcetoad/react-native-fs2/pull/54) - Support RN74
 * Automatic updates via Dependabot

# v3.2.0 (May 17, 2024)
 * [#51](https://github.com/sourcetoad/react-native-fs2/pull/51) - Add Privacy Manifest support.

# v3.1.3 (February 29, 2024)
 * Properly tag v3.1.2 (re-tag as 3.1.3)

# v3.1.2 (February 29, 2024)
 * [#45](https://github.com/sourcetoad/react-native-fs2/pull/48) - Fix ArrayBuffer return on Android.

# v3.1.1 (February 26, 2024)
 * [#44](https://github.com/sourcetoad/react-native-fs2/pull/44) - Add ArrayBuffer support.
 * [#45](https://github.com/sourcetoad/react-native-fs2/pull/45) - ip upgrade to v1.1.9 (example).
 * [#46](https://github.com/sourcetoad/react-native-fs2/pull/46) - ip upgrade to v1.1.9.

# v3.1.0 (January 5, 2024)
 * [#42](https://github.com/sourcetoad/react-native-fs2/pull/42) - Switch to NPM from Yarn
 * [#41](https://github.com/sourcetoad/react-native-fs2/pull/41) - Update example app to RN 0.73.x
 * [#35](https://github.com/sourcetoad/react-native-fs2/pull/35) - Update example app to RN 0.72.x
 * Automatic updates via Dependabot

# v3.0.5 (April 17, 2023)
 * Properly tag v3.0.4 (re-tag as 3.0.5)

# v3.0.4 (April 13, 2023)
 * Add automatic updates via Dependabot for GitHub Actions
 * [#26](https://github.com/sourcetoad/react-native-fs2/pull/26) - Fix corrupt images if OS buffer is non-empty after flush.

# v3.0.3 (February 20, 2023)
 * [#22](https://github.com/sourcetoad/react-native-fs2/issues/22) - Fix double encoding on `readFile`
 * Add documentation and examples
 * Upgrade `json5` and `http-cache-semantics` for vulnerabilities.

# v3.0.2 (December 5, 2022)
 * [#8](https://github.com/sourcetoad/react-native-fs2/issues/8) - Allow jest testing to work with native enums.
 * Further purge of Upload functionality from iOS side.
 * Inline type for downloadFile return

# v3.0.1 (December 5, 2022)
 * Rename internals to `RNFS2` to prevent collisions with older package.
 * Enforce peering to RN69+
 * Drop Node 16 from CI.

# v3.0.0 (December 5, 2022)

 * Removed Windows support.
 * Convert to TypeScript.
 * Migrated to [Bob](https://github.com/callstack/react-native-builder-bob)
 * Migrated iOS files into `ios` folder.
 * Migrated source files into `src folder`.
 * Migrated `IntegrationTests` into `/example` folder.
 * Removed the following functions:
   * `pathForBundle`
   * `pathForGroup`
   * `readDirAssets`
   * `existsAssets`
   * `existsRes`
   * `readdir`
   * `setReadable`
   * `readFileAssets`
   * `readFileRes`
   * `copyFileAssets`
   * `copyFileRes`
   * `copyAssetsFileIOS`
   * `copyAssetsVideoIOS`
   * `uploadFiles`
   * `stopUpload`
 * (Android) Revert Async nature of copy/move. Ported from [itinance/react-native-fs/pull/1150](https://github.com/itinance/react-native-fs/pull/1150)
 * Clean up type handling of options/encoding. Ported from [itinance/react-native-fs/pull/1011](https://github.com/itinance/react-native-fs/pull/1011)

---
_Changes prior to v3.0.0 can be found in [original fork](https://github.com/itinance/react-native-fs)_
