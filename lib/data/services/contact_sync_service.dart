import 'dart:convert';

import 'dart:math';

import '../database/app_database.dart' as db;
import '../datasources/remote/contact_remote_datasource.dart';

class ContactSyncService {
  final db.AppDatabase database;
  final ContactRemoteDataSource remoteDataSource;
  final _retryAt = <int, DateTime>{};
  static Duration backoff(int failures) =>
      Duration(seconds: min(60, 2 << min(5, max(0, failures - 1))));

  Duration? get nextRetry {
    if (_retryAt.isEmpty) return null;
    final first = _retryAt.values.reduce((a, b) => a.isBefore(b) ? a : b);
    final delay = first.difference(DateTime.now());
    return delay.isNegative ? Duration.zero : delay;
  }

  ContactSyncService({required this.database, required this.remoteDataSource});

  Future<bool> syncContacts({bool refresh = false}) async {
    var success = true;
    final queue = await database.getPendingOperations();
    final ids = queue.map((item) => item.id).toSet();
    _retryAt.removeWhere((id, _) => !ids.contains(id));
    for (final operation in queue) {
      final due = _retryAt[operation.id];
      if (!refresh && due != null && due.isAfter(DateTime.now())) {
        success = false;
        continue;
      }
      _retryAt.remove(operation.id);
      try {
        await _send(operation);
        await database.transaction(() async {
          // An edit or deletion may have replaced this operation in flight.
          final current = await database.getOperationsForContact(
            operation.contactId,
          );
          if (!current.any((item) => item.id == operation.id)) return;
          await database.removeSyncOperation(operation.id);
          if (current.length == 1) {
            await database.markContactsSynced(operation.contactId);
          }
        });
      } catch (_) {
        success = false;
        await database.incrementRetryCount(operation.id);
        _retryAt[operation.id] = DateTime.now().add(
          backoff(operation.retryCount + 1),
        );
      }
    }

    return success;
  }

  Future<void> _send(db.SyncQueueData operation) async {
    final id = operation.contactId;
    if (operation.operation == 'delete') {
      if (id > 0) await remoteDataSource.deleteContact(id);
      return;
    }
    final payload = jsonDecode(operation.payload!) as Map<String, dynamic>;
    switch (operation.operation) {
      case 'create':
        // DummyJSON simulates writes. Reusing its returned ID would merge
        // unrelated new contacts, so keep the stable negative local ID.
        await remoteDataSource.addContact(payload);
        break;
      case 'update':
        if (id > 0) await remoteDataSource.updateContact(id, payload);
        break;
      default:
        throw StateError('Unknown operation: ${operation.operation}');
    }
  }
}
