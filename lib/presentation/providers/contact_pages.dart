import 'dart:async';

import 'package:listen/listen.dart';

import '../../domain/repositories/contact_repository.dart';

class ContactPages extends ChangeNotifier {
  final ContactRepository repository;
  ContactPages(this.repository);
  static const size = 20;
  int _skip = 0;
  bool _retryRefresh = false;
  bool loading = false, more = true, failed = false, connected = false;
  bool _disposed = false;
  int _generation = 0;
  String query = '';
  bool searching = false, searchFailed = false;

  void offline() {
    connected = false;
    _generation++;
    _searchId++;
    loading = false;
    searching = false;
    notifyListeners();
  }

  void online() {
    if (connected) return;
    connected = true;
    if (_skip == 0 || failed) {
      unawaited(load());
    } else {
      notifyListeners();
    }
    if (query.isNotEmpty) unawaited(search(query));
  }

  Future<void> load({bool refresh = false}) async {
    if (loading || !connected || (!refresh && !more && !failed)) return;
    final generation = _generation;
    final firstPage = refresh || (failed && _retryRefresh);
    _retryRefresh = firstPage;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final hasMore = await repository.fetchPage(firstPage ? 0 : _skip, size);
      if (_disposed || generation != _generation) return;
      if (!firstPage || _skip == 0) {
        more = hasMore;
        _skip += size;
      }
    } catch (_) {
      if (generation == _generation) failed = true;
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  int _searchId = 0;
  Future<void> search(String value) async {
    final id = ++_searchId;
    query = value;
    searchFailed = false;
    searching = connected && value.isNotEmpty;
    notifyListeners();
    if (!searching) return;
    try {
      await repository.cacheSearch(value);
    } catch (_) {
      if (id == _searchId) searchFailed = true;
    } finally {
      if (!_disposed && id == _searchId) {
        searching = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
