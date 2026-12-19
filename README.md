# Contacts Manager

An offline-first Flutter application for managing contacts using the DummyJSON API.

## Setup

Flutter Version: 3.50.3 (Stable target)

```bash
flutter pub get
flutter run
```

## Architecture

The project follows a layered architecture:

- Presentation – Screens and Riverpod providers
- Domain – Entities and repository interfaces
- Data – Database, API and synchronization services

Riverpod is used for state management and dependency injection. Drift (SQLite) provides persistent offline storage and reactive updates.

## Offline Synchronization

The local database is the single source of truth. Offline changes are queued and automatically synchronized when connectivity returns. Failed operations are retried using exponential backoff.

**Conflict handling:** If a contact is edited and then deleted offline, the pending update is replaced by a delete operation.

## Testing

```bash
flutter test --coverage
```

Approximate measured data/domain coverage: 73.8% of reported handwritten files. Ten unit tests passed. Widget test verification is pending.

## Completed

Pagination, debounced search, contact details, CRUD operations, validation, offline storage and automatic synchronization.

## Skipped

Optional dark mode, advanced sorting and golden tests.

## Assumptions and Limitations

DummyJSON simulates server-side changes. Local changes persist on the device. Offline search is limited to cached contacts, and synchronization requires the app to be running.
