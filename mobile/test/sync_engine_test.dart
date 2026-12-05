import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smriti_ner/core/database/local_database.dart';
import 'package:smriti_ner/core/network/api_client.dart';
import 'package:smriti_ner/core/sync/sync_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('SyncEngine marks records synced when backend returns synced/duplicate and keeps failed records', () async {
    final localDb = LocalDatabase(databaseFactory: databaseFactoryFfi, dbPath: inMemoryDatabasePath);
    final mockHttp = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'device_id': 'test-device',
          'processed': 2,
          'succeeded': 1,
          'duplicates': 0,
          'failed': 1,
          'results': [
            {'client_id': 'c1', 'type': 'task', 'status': 'synced'},
            {'client_id': 'c2', 'type': 'task', 'status': 'failed', 'error': 'temporary error'},
          ],
          'server_time': '2026-12-04T10:00:00Z',
        }),
        200,
      );
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:8000', httpClient: mockHttp);
    apiClient.setToken('fake-jwt');

    final engine = SyncEngine(
      localDb: localDb,
      apiClient: apiClient,
      connectivityChecker: () async => true,
    );

    await engine.enqueue(clientId: 'c1', recordType: 'task', payload: {'title': 'Walk'});
    await engine.enqueue(clientId: 'c2', recordType: 'task', payload: {'title': 'Water'});

    final summary = await engine.syncPending(patientId: 'p1', maxRetries: 0);
    expect(summary.synced, 1);
    expect(summary.failed, 1);
    expect(await engine.pendingCount(), 1);

    await localDb.close();
  });
}
