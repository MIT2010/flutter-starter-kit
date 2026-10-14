# ADR-0002: Local key-value storage via hive_ce

## Status

Accepted

## Context

The starter kit needs a maintained, lightweight key-value local storage
package (auth token storage, small cached values). The original `hive` /
`hive_flutter` packages are effectively unmaintained upstream — no recent
releases, open issues accumulating without response.

## Decision

Use `hive_ce` (`^2.19.3`) and `hive_ce_flutter` (`^2.3.4`) — the actively
maintained Community Edition fork (published under the IO Design Team /
`hive.isar.community` umbrella). It is API-compatible with classic Hive
(`Hive.init()`, `Hive.openBox()`, `box.get`/`box.put`), just under the
`package:hive_ce/hive_ce.dart` and `package:hive_ce_flutter/hive_ce_flutter.dart`
import paths, so it was a drop-in choice with an active release history.

`HiveClient` (`lib/core/storage/hive_client.dart`) is the only class allowed
to talk to Hive directly — everything else goes through it, so the storage
engine could be swapped later without touching call sites.

### Where the box lives

`StorageModule` opens the box in the directory from
`getApplicationSupportDirectory()` (`path_provider`), via `Hive.init(path)`.
It does not use `Hive.initFlutter()` on native platforms.

`initFlutter()` puts boxes in `getApplicationDocumentsDirectory()`. On
Android and iOS that folder is private to the app, so nobody notices. On
Windows, macOS and Linux it is the user's own Documents folder. A desktop
build of any app from this kit would write a file called `app_box.hive`
next to the user's spreadsheets and photos. The user can see it, delete
it, or sync it to a cloud drive, and it holds the auth token. Worse, the
name is the same for every kit-based app, so two of them installed on one
machine open the same box and read each other's token. AKUJAMIN v2 hit
this on a Windows kiosk and fixed it locally; this is the same fix moved
into the brick.

The app support directory is per-app on every platform:
`%APPDATA%\<CompanyName>\<ProductName>` on Windows (both from
`windows/runner/Runner.rc`, so set a real company name there before
shipping), `~/Library/Application Support/<bundle id>` on macOS,
`~/.local/share/<application id>` on Linux, the app's `files` directory on
Android and `Library/Application Support` on iOS.

Web is the exception. Hive keeps boxes in IndexedDB there and ignores the
path, while `getApplicationSupportDirectory()` throws. The module checks
`kIsWeb` and keeps calling `Hive.initFlutter()` on web.

We use the support directory on mobile too, even though the documents
directory was fine there. One code path is easier to reason about than a
platform switch, and the support directory is also not exposed through
the iOS Files app if someone later turns on `UIFileSharingEnabled`.

## Alternatives considered

- **`shared_preferences`**: simpler, but backed by platform-native prefs
  storage with no in-memory caching layer and weaker typed-value ergonomics;
  `hive_ce` is a better fit as the app's storage needs grow past trivial
  flags.
- **`drift` / `sqflite`**: full SQL — significant overhead for what this
  starter kit needs out of the box (a handful of KV pairs). A feature that
  genuinely needs relational storage can add one of these later without
  displacing `HiveClient`.

- **Keep `Hive.initFlutter()` on mobile, switch only on desktop**: avoids
  moving existing mobile data (see Consequences), but leaves two code paths
  and saves nothing for a new project. A project that already shipped a
  mobile release and cannot afford one forced re-login can make this
  switch in its own `hive_client.dart`.
- **`Hive.initFlutter(subDir)`**: still rooted in the Documents folder on
  desktop, only one level deeper. Still visible to the user.

## Consequences

- No custom Hive `TypeAdapter`s are registered in Layer 0 — the shared box
  only stores primitives (`String`, `bool`, etc.) via `Box<dynamic>`. A
  feature that needs to persist a custom object either serializes it to
  JSON first or adds `hive_ce_generator` + a registered adapter — not
  required for the example feature.
- **Changing the directory moves the data.** An app generated before this
  change and already installed on devices kept its box in the documents
  directory. After updating to this `hive_client.dart`, Hive opens a new,
  empty box in the support directory and the old file is left behind. For
  the kit's default contents that means one forced re-login (the auth token
  is gone) and nothing else. If a project stores more than that, copy
  `app_box.hive` from `getApplicationDocumentsDirectory()` into the support
  directory once, before `Hive.openBox`, and delete the original. Web is
  not affected because its init call did not change.
