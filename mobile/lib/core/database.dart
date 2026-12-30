import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/constants/schema_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Mở SQLite và cung cấp CRUD dùng chung cho các bảng local.
class AppDatabase {
  AppDatabase._({this._database});

  final Database? _database;

  /// Mở database trong thư mục riêng của ứng dụng và tạo schema ban đầu.
  static Future<AppDatabase> open({
    required Setting setting,
    bool singleInstance = true,
  }) async {
    if (kIsWeb) {
      // Web dùng PostgreSQL qua API; không mở SQLite hay giữ token phía client.
      return AppDatabase._();
    }
    final databasePath = path.join(
      await getDatabasesPath(),
      setting.databaseName,
    );
    final database = await openDatabase(
      databasePath,
      version: setting.databaseVersion,
      singleInstance: singleInstance,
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
    throw UnsupportedError('Web lưu dữ liệu nghiệp vụ qua API/PostgreSQL.');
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
    throw UnsupportedError('Web tải dữ liệu nghiệp vụ qua API/PostgreSQL.');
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
    throw UnsupportedError(
      'Web cập nhật dữ liệu nghiệp vụ qua API/PostgreSQL.',
    );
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
    throw UnsupportedError('Web xóa dữ liệu nghiệp vụ qua API/PostgreSQL.');
  }

  /// Đóng SQLite trên mobile hoặc kết thúc ngay với bộ nhớ Web QA.
  Future<void> close() async {
    await _database?.close();
  }
}
