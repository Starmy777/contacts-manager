# Contacts Manager

An offline-first Flutter application for managing contacts using the DummyJSON API.

## Setup and Installation

Flutter version: 3.50.3 (Stable target)

```bash
flutter pub get
flutter run
```

## Architecture

The application follows a layered architecture:

- Presentation – Screens, providers and UI state.
- Domain – Contact entities and repository interfaces.
- Data – Repository implementation, local database and remote API services.

## State Management and Database

Riverpod is used for state management and dependency injection because it simplifies dependency management and testing.

Drift (SQLite) is used for persistent local storage, database transactions and reactive UI updates.

## Offline Synchronization

The local database is the single source of truth. Changes are saved locally and queued for synchronization when connectivity returns.

Failed operations are retried using exponential backoff, with a maximum retry interval of 60 seconds.

## Conflict Handling

If a contact is edited and then deleted offline, the pending update is replaced with a delete operation.

If a newly created contact is deleted before synchronization, both the local record and pending creation are removed.

## Testing and Coverage

```bash
flutter test --coverage
```

Tests cover repository operations, offline CRUD, synchronization, failure recovery, pagination, search and form validation.

- Unit tests passed: 10
- Approximate coverage: 73.8% of measured handwritten data and domain code.
- Widget test verification pending.

## Completed Features

- Infinite scrolling and pull-to-refresh
- Debounced search
- Contact details
- Create, edit and delete contacts
- Form validation
- Offline storage and automatic synchronization
- Sync status and retry handling

## Skipped Features

- Persistent dark mode
- Advanced sorting
- Golden tests

## Known Issues and Assumptions

- DummyJSON simulates server-side changes without permanently storing them.
- Offline search is limited to locally cached contacts.
- Synchronization runs while the application is open.
- An initial internet connection is required to download remote contacts.
