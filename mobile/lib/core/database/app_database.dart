import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/database/database_schema.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Quản lý kết nối SQLite cục bộ của ứng dụng trên thiết bị.
class AppDatabase {
  AppDatabase._(this._database);

  static const String metadataTable = DatabaseSchema.metadataTable;

  final Database _database;

  /// Mở database cục bộ và tạo schema nền ở lần khởi chạy đầu tiên.
  static Future<AppDatabase> open() async {
    // Xác định vị trí file SQLite trong thư mục dữ liệu của ứng dụng.
    final databasePath = p.join(
      await getDatabasesPath(),
      DatabaseSchema.fileName,
    );
    // Mở kết nối với version schema hiện tại; onCreate chạy khi file chưa có.
    final database = await openDatabase(
      databasePath,
      version: DatabaseSchema.version,
      onConfigure: (Database db) async {
        // Bật ràng buộc khóa ngoại để SQLite kiểm tra liên kết giữa các bảng.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: DatabaseSchema.create,
    );
    // Repository sẽ lấy lại kết nối này thông qua appDatabaseProvider.
    return AppDatabase._(database);
  }

  /// Trả về kết nối SQLite để repository chạy transaction/query.
  Database get database => _database;

  /// Đóng kết nối khi ứng dụng giải phóng database.
  Future<void> close() => _database.close();
}

/// Database đã được mở ở composition root và chia sẻ cho các repository.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw StateError('AppDatabase chưa được khởi tạo trong main().');
});
