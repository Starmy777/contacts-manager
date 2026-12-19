# Contacts Manager

Offline-first Android exercise using Flutter. This project targets **Flutter 3.50.3 stable, Dart 3.14.3, JDK 17**. The Android folder uses a Flutter stable template adjusted to the earlier successful Windows build (Gradle 9.3.1, AGP 9.1.1, Kotlin 2.4.10). The existing APK belongs to an earlier version.

## Start on Windows

Extract the project to a new folder, e.g. C:\flutterapps\contacts_manager_demo. Open that folder in VS Code. Keep the existing working project separate. The application ID is com.example.contacts_manager. Use a fresh emulator for evaluation to avoid replacing an earlier app with the same ID. This version upgrades the local database to version 2.

Double-click Check-Windows.cmd to run the checks and build a debug APK. If a step fails, see build-check.txt in the same directory. For manual setup, use an installed Flutter stable SDK, Android Studio with its Android SDK, and an emulator or phone for interactive testing. From the directory containing pubspec.yaml run

```powershell
flutter --version
flutter doctor -v
flutter pub get
flutter run
```

For a single Windows check and debug build run the following in PowerShell after reviewing the script.

```powershell
.\check_and_build.ps1
```

Alternatively run the commands individually.

```powershell
flutter pub get
flutter analyze --no-fatal-infos
flutter test --coverage
flutter build apk --debug
```

The APK is written to build/app/outputs/flutter-apk/app-debug.apk. The included workflow runs the same checks on pushes and pull requests and uploads a debug APK on success. Debug signing is for evaluation only. The checked-in pubspec.lock records the resolved dependencies. The generated Drift file is included. If you change the Drift table definitions, run `dart run build_runner build` and review the migration.

## Design

The UI watches Riverpod providers. They supply a ContactRepository interface backed by a Drift local data source and a Dio remote data source. Drift streams drive the list, search and detail views. API responses enter SQLite before they appear on screen. Riverpod manages lifetimes, exposes asynchronous state and lets tests substitute dependencies. Drift provides durable SQLite transactions and stream updates without hand-written UI refresh logic. GoRouter owns list, detail, edit and create routes.

- The first online load requests 20 rows. Scroll near the end or tap Load more for another page. A failed request retains its offset and the cached rows. Pull down to refresh page one.
- Search waits 350 ms, filters locally by full name, email or phone and supplements the cache using the API when connected. An older search cannot replace the current query or its error state. The remote search uses the API's default result limit. Offline search covers cached contacts only.
- A contact and its queue operation are saved in one transaction. A local delete immediately hides the row. A connection event, app start, local change or manual refresh can trigger the queue. Failed operations retry after 2, 4, 8, 16, 32 and then 60 seconds while the app is running. Retry counts survive restart. Timer deadlines are in memory. A failed row is labelled after three failures. Deleted rows remain hidden, with failures reported by the sync banner.
- Editing a pending create replaces the queued payload. Deleting it cancels the create. Editing then deleting an imported row replaces the update with one delete. The worker verifies the queue entry ID before acknowledging a request, so a late response cannot remove a newer edit.
- DummyJSON simulates writes. A successful create keeps its negative ID to avoid collisions. Later edits and deletions of this local-only record stay on the device. Positive IDs use PUT and DELETE. Local overrides protect edited and deleted records from repeated imports, even after acknowledgement. Migration conservatively protects all existing positive IDs because older rows have no edit history.

## Testing and limitations

Run `flutter test --coverage` after dependency installation. Eleven tests cover mocked remote requests with in-memory SQLite, queue ordering, offline CRUD, backoff, stale searches, paging, JSON round trips and form validation. Ten non-widget tests passed in an isolated Dart 3.14.3 harness using the same application sources and system SQLite. Measured coverage was 273/370 lines (73.8%) for reported non-generated data and domain files only. The connectivity plugin and platform database opener were outside this measurement. The Windows script prints approximate line coverage for reported data/domain files, excluding generated Dart. Review coverage/lcov.info before reporting a percentage.

Offline Dart package resolution and dart analyze passed against the Flutter 3.50.3 SDK. The Flutter widget test, Android APK build and device behaviour still need verification. This project contains no prebuilt APK. The app does not run a background service when closed. The pager starts at page one after restart, so previously cached pages can be requested again. Search results can expand the local cache. No automatic merge of server deletions, persistent theme or golden tests is included.

### Manual checks

1. Launch offline with an empty cache. Add, edit and delete a contact. Reopen offline and check persistence.
2. Reconnect, scroll through two pages and interrupt the next download. Retry and check for duplicates.
3. Type a search rapidly, open a detail, edit the contact and confirm that search updates.
4. Edit then delete a downloaded contact offline. Reconnect and refresh. Confirm it stays hidden.
5. Try a double tap on Save, a long Unicode name, large text, landscape and a small screen.
6. Confirm the new APK runs before sharing it. Record the exact SDK, test result and coverage in this README.
