import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';

import '../database/local_database.dart';
import '../network/api_client.dart';

class SyncSummary {
  final int attempted;
  final int synced;
  final int failed;
  final bool offline;

  const SyncSummary({
    required this.attempted,
    required this.synced,
    required this.failed,
    this.offline = false,
  });
}

/// Offline-first synchronization engine with SQLite queue, idempotent UUIDs, and exponential backoff.
class SyncEngine {
  final LocalDatabase localDb;
  final ApiClient apiClient;
  final String deviceId;
  final Future<bool> Function()? connectivityChecker;
  final Uuid _uuid = const Uuid();

  SyncEngine({
    required this.localDb,
    required this.apiClient,
    this.deviceId = 'flutter-mobile-01',
    this.connectivityChecker,
  });

  Future<void> enqueue({
    required String clientId,
    required String recordType,
    required Map<String, dynamic> payload,
  }) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert('sync_queue', {
      'id': _uuid.v4(),
      'client_id': clientId,
      'record_type': recordType,
      'payload_json': jsonEncode(payload),
      'created_at': now,
      'updated_at': now,
      'synced': 0,
      'sync_attempts': 0,
      'last_sync_attempt': null,
      'last_error': null,
    });
  }

  Future<int> pendingCount() async {
    final db = await localDb.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS cnt FROM sync_queue WHERE synced = 0');
    return (rows.first['cnt'] as int?) ?? 0;
  }

  Future<bool> _hasInternet() async {
    if (connectivityChecker != null) return connectivityChecker!();
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<SyncSummary> syncPending({String? patientId, int maxRetries = 2}) async {
    if (!await _hasInternet() || apiClient.token == null) {
      return SyncSummary(attempted: await pendingCount(), synced: 0, failed: 0, offline: true);
    }

    final db = await localDb.database;
    final pendingRows = await db.query(
      'sync_queue',
      where: 'synced = 0',
      orderBy: 'created_at ASC',
      limit: 100,
    );
    if (pendingRows.isEmpty) {
      return const SyncSummary(attempted: 0, synced: 0, failed: 0);
    }

    final records = pendingRows.map((row) {
      return {
        'client_id': row['client_id'],
        'type': row['record_type'],
        'timestamp': row['created_at'],
        'payload': jsonDecode(row['payload_json'] as String),
      };
    }).toList();

    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final response = await apiClient.postJson('/api/sync/batch', {
          'device_id': deviceId,
          if (patientId != null) 'patient_id': patientId,
          'records': records,
        });

        final results = (response['results'] as List<dynamic>?) ?? [];
        var syncedCount = 0;
        var failedCount = 0;
        final now = DateTime.now().toUtc().toIso8601String();

        for (final r in results) {
          final item = r as Map<String, dynamic>;
          final cId = item['client_id'] as String;
          final status = item['status'] as String;
          final type = item['type'] as String;
          if (status == 'synced' || status == 'duplicate') {
            syncedCount++;
            await db.update(
              'sync_queue',
              {'synced': 1, 'updated_at': now, 'last_sync_attempt': now, 'last_error': null},
              where: 'client_id = ? AND record_type = ?',
              whereArgs: [cId, type],
            );
            await _markSourceTableSynced(type, cId);
          } else {
            failedCount++;
            await db.rawUpdate(
              'UPDATE sync_queue SET sync_attempts = sync_attempts + 1, last_sync_attempt = ?, last_error = ? WHERE client_id = ? AND record_type = ?',
              [now, item['error']?.toString(), cId, type],
            );
          }
        }
        return SyncSummary(attempted: records.length, synced: syncedCount, failed: failedCount);
      } catch (e) {
        if (attempt == maxRetries) {
          final now = DateTime.now().toUtc().toIso8601String();
          for (final row in pendingRows) {
            await db.rawUpdate(
              'UPDATE sync_queue SET sync_attempts = sync_attempts + 1, last_sync_attempt = ?, last_error = ? WHERE id = ?',
              [now, e.toString(), row['id']],
            );
          }
          return SyncSummary(attempted: records.length, synced: 0, failed: records.length);
        }
        await Future<void>.delayed(Duration(milliseconds: 300 * pow(2, attempt).toInt()));
      }
    }
    return const SyncSummary(attempted: 0, synced: 0, failed: 0);
  }

  Future<void> _markSourceTableSynced(String type, String id) async {
    final db = await localDb.database;
    final table = switch (type) {
      'game_session' => 'game_sessions',
      'medicine' => 'medicines',
      'task' => 'tasks',
      'family_member' => 'family_members',
      _ => null,
    };
    if (table != null) {
      await db.update(table, {'synced': 1}, where: 'id = ?', whereArgs: [id]);
    }
  }
}
