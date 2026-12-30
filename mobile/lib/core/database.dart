import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/constants/schema_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Mở SQLite và cung cấp CRUD dùng chung cho các bảng local.
class AppDatabase {
  AppDatabase._({this._database});

  final Database? _database;
  Map<String, Object?>? _webAuthToken;

  /// Mở database trong thư mục riêng của ứng dụng và tạo schema ban đầu.
  static Future<AppDatabase> open({required Setting setting}) async {
    if (kIsWeb) {
      if (setting.appEnv != 'test') {
        throw UnsupportedError('Web chỉ hỗ trợ phiên QA không lưu bền token.');
      }
      return AppDatabase._();
    }
    final databasePath = path.join(
      await getDatabasesPath(),
      setting.databaseName,
    );
    final database = await openDatabase(
      databasePath,
      version: setting.databaseVersion,
      onCreate: (db, version) async {
        for (final statement in initialDatabaseSchema) {
          await db.execute(statement);
        }
      },
    );
    return AppDatabase._(database: database);
  }

  /// Thêm một hàng vào bảng và trả về row id do SQLite cấp.
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.abort,
  }) {
    final database = _database;
    if (database != null) {
      return database.insert(
        table,
        values,
        conflictAlgorithm: conflictAlgorithm,
      );
    }
    _requireWebAuthTokenTable(table);
    if (_webAuthToken != null) {
      if (conflictAlgorithm == ConflictAlgorithm.ignore) return Future.value(0);
      if (conflictAlgorithm != ConflictAlgorithm.replace) {
        throw StateError('Bản Web QA chỉ lưu một hàng auth_tokens.');
      }
    }
    _webAuthToken = Map<String, Object?>.of(values);
    return Future.value(1);
  }

  /// Đọc hàng token trong database hoặc bộ nhớ tạm của Web QA.
  Future<List<Map<String, Object?>>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final database = _database;
    if (database != null) {
      return database.query(
        table,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        groupBy: groupBy,
        having: having,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
    }
    _requireWebAuthTokenTable(table);
    final row = _webAuthToken;
    if (row == null ||
        (whereArgs != null &&
            whereArgs.isNotEmpty &&
            row['id'] != whereArgs.first) ||
        limit == 0 ||
        (offset ?? 0) > 0) {
      return const [];
    }
    if (columns == null) return [Map<String, Object?>.of(row)];
    return [
      Map<String, Object?>.fromEntries(
        columns
            .where(row.containsKey)
            .map((column) => MapEntry(column, row[column])),
      ),
    ];
  }

  /// Cập nhật hàng token trong database hoặc bộ nhớ tạm của Web QA.
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    required String where,
    List<Object?> whereArgs = const [],
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.abort,
  }) async {
    final database = _database;
    if (database != null) {
      return database.update(
        table,
        values,
        where: where,
        whereArgs: whereArgs,
        conflictAlgorithm: conflictAlgorithm,
      );
    }
    _requireWebAuthTokenTable(table);
    final row = _webAuthToken;
    if (row == null || (whereArgs.isNotEmpty && row['id'] != whereArgs.first)) {
      return 0;
    }
    _webAuthToken = {...row, ...values};
    return 1;
  }

  /// Xóa token ghi nhớ khỏi database hoặc bộ nhớ tạm của Web QA.
  Future<int> delete(
    String table, {
    required String where,
    List<Object?> whereArgs = const [],
  }) async {
    final database = _database;
    if (database != null) {
      return database.delete(table, where: where, whereArgs: whereArgs);
    }
    _requireWebAuthTokenTable(table);
    final row = _webAuthToken;
    if (row == null || (whereArgs.isNotEmpty && row['id'] != whereArgs.first)) {
      return 0;
    }
    _webAuthToken = null;
    return 1;
  }

  /// Từ chối dùng bộ nhớ Web QA cho bảng nghiệp vụ ngoài auth_tokens.
  void _requireWebAuthTokenTable(String table) {
    if (table != authTokensTableName) {
      throw UnsupportedError('Bộ nhớ Web QA chỉ hỗ trợ bảng auth_tokens.');
    }
  }

  /// Đóng SQLite trên mobile hoặc kết thúc ngay với bộ nhớ Web QA.
  Future<void> close() async {
    await _database?.close();
  }
}
