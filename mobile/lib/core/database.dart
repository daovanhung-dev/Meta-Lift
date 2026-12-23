import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/constants/schema_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Mở SQLite và cung cấp CRUD dùng chung cho các bảng local.
class AppDatabase {
  AppDatabase._(this._database);

  final Database _database;

  /// Mở database trong thư mục riêng của ứng dụng và tạo schema ban đầu.
  static Future<AppDatabase> open({required Setting setting}) async {
    if (kIsWeb) {
      throw UnsupportedError('SQLite token storage chỉ hỗ trợ Android và iOS.');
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
    return AppDatabase._(database);
  }

  /// Thêm một hàng vào bảng và trả về row id do SQLite cấp.
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.abort,
  }) {
    return _database.insert(
      table,
      values,
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  /// Đọc các hàng từ bảng theo điều kiện và tùy chọn truy vấn.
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
  }) {
    return _database.query(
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

  /// Cập nhật các hàng khớp điều kiện đã truyền bằng whereArgs.
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    required String where,
    List<Object?> whereArgs = const [],
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.abort,
  }) {
    return _database.update(
      table,
      values,
      where: where,
      whereArgs: whereArgs,
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  /// Xóa các hàng khớp điều kiện đã truyền bằng whereArgs.
  Future<int> delete(
    String table, {
    required String where,
    List<Object?> whereArgs = const [],
  }) {
    return _database.delete(table, where: where, whereArgs: whereArgs);
  }

  /// Đóng kết nối SQLite khi ProviderScope kết thúc.
  Future<void> close() => _database.close();
}

/// Cung cấp database đã mở trước khi khởi chạy widget tree.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw StateError('AppDatabase chưa được mở khi khởi tạo ứng dụng.');
});
