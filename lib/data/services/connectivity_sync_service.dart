import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'contact_sync_service.dart';

enum SyncStatus { idle, offline, syncing, success, failed }

class ConnectivitySyncService {
  final ContactSyncService syncService;
  final Connectivity connectivity;
  final void Function(SyncStatus) onStatusChanged;

  ConnectivitySyncService({
    required this.syncService,
    required this.connectivity,
    required this.onStatusChanged,
  });

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  bool _disposed = false;
  bool _running = false;
  bool _requested = false;
  bool _refresh = false;

  void startListening() {
    if (_disposed || _subscription != null) return;
    _subscription = connectivity.onConnectivityChanged.listen(
      (_) => requestSync(refresh: true),
      onError: (Object error) => _report(SyncStatus.failed),
    );
    requestSync();
  }

  void _report(SyncStatus status) {
    if (!_disposed) onStatusChanged(status);
  }

  // A save during a network request needs a second pass over the queue.
  void requestSync({bool refresh = false}) {
    if (_disposed) return;
    _requested = true;
    _refresh = _refresh || refresh;
    if (!_running) unawaited(_run());
  }

  Future<void> _run() async {
    _running = true;
    try {
      while (_requested && !_disposed) {
        _timer?.cancel();
        _requested = false;
        final refresh = _refresh;
        _refresh = false;
        try {
          final results = await connectivity.checkConnectivity();
          if (_disposed) return;
          if (!results.any((r) => r != ConnectivityResult.none)) {
            _report(SyncStatus.offline);
            continue;
          }
          _report(SyncStatus.syncing);
          final success = await syncService.syncContacts(refresh: refresh);
          if (_disposed) return;
          final delay = syncService.nextRetry;
          if (delay != null) _timer = Timer(delay, () => requestSync());
          _report(success ? SyncStatus.success : SyncStatus.failed);
        } catch (_) {
          _report(SyncStatus.failed);
        }
      }
    } finally {
      _running = false;
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_subscription?.cancel());
  }
}
