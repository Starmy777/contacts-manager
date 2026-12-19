# Contacts Manager

An offline-first Flutter application that allows users to browse, search, create, edit and delete contacts, even without an internet connection.

The application uses the DummyJSON API and stores contacts locally using Drift (SQLite).

## Features

- Paginated contacts list with infinite scrolling
- Search with 350 ms debounce
- Contact details screen
- Create, edit and delete contacts
- Form validation
- Pull-to-refresh
- Offline data storage
- Automatic synchronization
- Sync status indicators
- Exponential backoff for failed requests

## Tech Stack

| Technology | Purpose |
| --- | --- |
| Flutter | UI development |
| Dart | Programming language |
| Riverpod | State management and dependency injection |
| Drift (SQLite) | Local database |
| Dio | REST API communication |
| GoRouter | Navigation |
| Connectivity Plus | Network connectivity monitoring |
| Mocktail | Unit testing |

## Requirements

- Flutter 3.50.3 (Stable target)
- Dart 3.14.3
- JDK 17
- Android SDK

## Setup and Installation

Clone the repository and open the project folder.

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

Build the debug APK:

```bash
flutter build apk --debug
```

## Architecture

The project follows a layered architecture with separation of responsibilities.

- **Presentation:** Screens, providers and UI state.
- **Domain:** Contact entities and repository interfaces.
- **Data:** Repository implementation, local database, API services and synchronization.
- **Core:** Network configuration.

### Data Flow

```mermaid
flowchart TD
    A[UI] --> B[Riverpod Providers]
    B --> C[Repository]
    C --> D[Local Database]
    C --> E[Remote API]
    E --> D
    D --> F[Sync Queue]
    F --> E
```

## Why Riverpod and Drift?

Riverpod simplifies state management and dependency injection while making individual components easier to test.

Drift provides persistent offline storage, database transactions and reactive updates whenever stored data changes.

## Offline-First Synchronization

The local database acts as the single source of truth.

1. Changes are saved locally.
2. Pending operations are added to the sync queue.
3. When connectivity returns, queued operations are processed automatically.
4. Successful operations are removed from the queue.
5. Failed operations are retried using exponential backoff.

Retry intervals increase from 2 seconds to a maximum of 60 seconds.

## Conflict Handling

- **Create followed by edit:** Updates the pending create operation.
- **Create followed by delete:** Removes the local contact and pending operation.
- **Edit followed by delete:** Replaces the pending update with a delete operation.

This prevents unnecessary and conflicting API requests.

## Testing

Run all tests:

```bash
flutter test --coverage
```

The tests cover:

- Repository operations
- Offline CRUD operations
- Synchronization and retry logic
- Pagination
- Search handling
- Form validation

**Measured coverage:** Approximately 73.8% of the reported handwritten data and domain code in an isolated unit-test run.

Ten unit tests passed. The widget test remains to be verified.

## API

Base URL: https://dummyjson.com

Documentation: https://dummyjson.com/docs/users

## Assumptions and Known Limitations

- DummyJSON simulates create, update and delete requests without permanently storing changes.
- Locally created contacts remain stored on the device.
- Offline search works with previously cached contacts.
- Synchronization runs while the application is open.
- An internet connection is required for the initial API download.

## Completed

- Core contact management features
- Offline-first architecture
- Automatic synchronization
- Pagination and search
- Unit tests and widget test implementation
- Android APK build configuration

## Optional Features Skipped

- Persistent dark mode
- Advanced sorting
- Golden tests

## Author

Swati Singh
