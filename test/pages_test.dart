import 'dart:async';

import 'package:contacts_manager/domain/repositories/contact_repository.dart';
import 'package:contacts_manager/presentation/providers/contact_pages.dart';
import 'package:test/test.dart';
import 'package:mocktail/mocktail.dart';

class Repository extends Mock implements ContactRepository {}

void main() {
  test('repeated scrolls share one request and failed offsets retry', () async {
    final repo = Repository();
    final pages = ContactPages(repo);
    addTearDown(pages.dispose);
    final first = Completer<bool>();
    when(() => repo.fetchPage(0, 20)).thenAnswer((_) => first.future);
    pages.online();
    await pages.load();
    verify(() => repo.fetchPage(0, 20)).called(1);
    first.complete(true);
    await Future<void>.delayed(Duration.zero);
    when(() => repo.fetchPage(20, 20)).thenThrow(Exception('disconnected'));
    await pages.load();
    expect(pages.failed, isTrue);
    when(() => repo.fetchPage(20, 20)).thenAnswer((_) async => false);
    await pages.load();
    expect(pages.failed, isFalse);
    expect(pages.more, isFalse);
    verify(() => repo.fetchPage(20, 20)).called(2);
  });
  test('a late failed search does not replace current results', () async {
    final repo = Repository();
    final pages = ContactPages(repo);
    addTearDown(pages.dispose);
    final old = Completer<void>();
    when(() => repo.fetchPage(0, 20)).thenAnswer((_) async => false);
    when(() => repo.cacheSearch('jo')).thenAnswer((_) => old.future);
    when(() => repo.cacheSearch('jona')).thenAnswer((_) async {});
    pages.online();
    final pending = pages.search('jo');
    await pages.search('jona');
    old.completeError(Exception('timeout'));
    await pending;
    expect(pages.query, 'jona');
    expect(pages.searchFailed, isFalse);
  });

  test('offline startup waits for a connection and failed refresh retries page one', () async {
    final repo = Repository();
    final pages = ContactPages(repo);
    addTearDown(pages.dispose);
    pages.offline();
    await pages.load();
    verifyZeroInteractions(repo);
    when(() => repo.fetchPage(0, 20)).thenAnswer((_) async => false);
    pages.online();
    await Future<void>.delayed(Duration.zero);
    expect(pages.more, isFalse);
    when(() => repo.fetchPage(0, 20)).thenThrow(Exception('offline'));
    await pages.load(refresh: true);
    expect(pages.failed, isTrue);
    when(() => repo.fetchPage(0, 20)).thenAnswer((_) async => false);
    await pages.load();
    expect(pages.failed, isFalse);
    verify(() => repo.fetchPage(0, 20)).called(3);
  });
}
