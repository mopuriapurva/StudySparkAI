
import 'dart:io';

import 'package:postgres/postgres.dart';
import '../config/app_config.dart';

class DatabaseService {
  final AppConfig config;
  late final Pool _pool;
  bool _initialized = false;

  DatabaseService(this.config);

  Future<void> initialize() async {
    if (_initialized) return;

    _pool = Pool.withEndpoints(
      [
        Endpoint(
          host: config.dbHost,
          port: config.dbPort,
          database: config.dbName,
          username: config.dbUser,
          password: config.dbPassword,
        ),
      ],
      settings: PoolSettings(
        maxConnectionCount: 20,
        sslMode: config.dbSsl ? SslMode.require : SslMode.disable,
        connectTimeout: const Duration(seconds: 10),
        queryTimeout: const Duration(seconds: 15),
      ),
    );

    // Verify PostgreSQL connection.
    await _pool.execute('SELECT 1');

    // Run database migrations.
    await runMigrations();

    _initialized = true;
    print('PostgreSQL connected and migrations verified.');
  }

  Future<void> runMigrations() async {
    final migrationDirs = [
      'migrations',
      '../database/schema',
    ];

    for (final dirPath in migrationDirs) {
      final dir = Directory(dirPath);

      if (!dir.existsSync()) continue;

      final files = dir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.sql'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

      for (final file in files) {
        print('Running migration: ${file.path}');

        final sql = await file.readAsString();

        // Execute SQL statements individually.
        final statements = sql
            .split(';')
            .map((statement) => statement.trim())
            .where((statement) => statement.isNotEmpty);

        for (final statement in statements) {
          await _pool.execute(statement);
        }
      }

      break;
    }
  }

  Future<Result> execute(
    String sql, {
    Map<String, dynamic>? parameters,
  }) async {
    return _pool.execute(
      Sql.named(sql),
      parameters: parameters,
    );
  }

  Future<List<Map<String, dynamic>>> query(
    String sql, {
    Map<String, dynamic>? parameters,
  }) async {
    final result = await _pool.execute(
      Sql.named(sql),
      parameters: parameters,
    );

    return result
        .map((row) => _serializeRow(row.toColumnMap()))
        .toList();
  }

  Future<Map<String, dynamic>?> queryOne(
    String sql, {
    Map<String, dynamic>? parameters,
  }) async {
    final rows = await query(sql, parameters: parameters);

    if (rows.isEmpty) return null;

    return rows.first;
  }

  Future<bool> healthCheck() async {
    try {
      await _pool.execute('SELECT 1');
      return true;
    } catch (e) {
      print('Database health check failed: $e');
      return false;
    }
  }

  Future<void> close() async {
    if (_initialized) {
      await _pool.close();
      _initialized = false;
    }
  }

  Map<String, dynamic> _serializeRow(
    Map<String, dynamic> row,
  ) {
    final out = <String, dynamic>{};

    for (final entry in row.entries) {
      final val = entry.value;

      if (val is DateTime) {
        out[entry.key] = val.toUtc().toIso8601String();
      } else if (val is UndecodedBytes) {
        out[entry.key] = val.asString;
      } else {
        out[entry.key] = val;
      }
    }

    return out;
  }
}
