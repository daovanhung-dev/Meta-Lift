import 'package:sqflite/sqflite.dart';

/// Khai báo tên file SQLite, phiên bản và các bảng dữ liệu cục bộ.
abstract final class DatabaseSchema {
  static const String fileName = 'metalift_local.db';
  static const int version = 1;
  static const String metadataTable = 'app_metadata';

  /// Tạo các bảng nền khi ứng dụng mở SQLite lần đầu trên thiết bị.
  static Future<void> create(Database db, int version) async {
    // Metadata dành cho các giá trị trạng thái cục bộ dùng chung của app.
    await db.execute('''
      CREATE TABLE $metadataTable (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }
}
