# Contacts Manager

An offline-first Flutter application for managing contacts using the DummyJSON API.

## Setup and Run

Flutter Version: 3.50.3 (Stable target)

```bash
flutter pub get
flutter run
```

## Architecture

The application follows a layered architecture:

- Presentation – Screens and Riverpod providers.
- Domain – Entities and repository interfaces.
- Data – Local database, remote API and synchronization.

Riverpod simplifies state management and dependency injection. Drift provides persistent local storage, transactions and reactive updates.

## Offline Synchronization

SQLite is the single source of truth. Offline changes are queued locally and synchronized when connectivity returns. Failed operations are retried using exponential backoff.

**Conflict handling:** If a contact is edited and then deleted offline, the pending update is replaced by a delete operation.

## Testing

```bash
flutter test --coverage
```

- Unit tests passed: 10
- Approximate coverage: 73.8% of measured handwritten data and domain code.
- Widget test verification pending.

## Completed

Pagination, debounced search, pull-to-refresh, contact details, CRUD operations, form validation, offline storage and automatic synchronization.

## Skipped

Optional dark mode, advanced sorting and golden tests.

## Assumptions and Limitations

- DummyJSON simulates server-side changes.
- Local changes persist on the device.
- Offline search is limited to cached contacts.
- Synchronization runs while the application is open.
- Synchronization runs while the application is open.
