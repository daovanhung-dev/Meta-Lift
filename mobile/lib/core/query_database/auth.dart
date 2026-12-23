import 'package:metalift_mobile/core/constants/schema_database.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

/// Gói cặp token dùng để xác thực và làm mới phiên đăng nhập.
class TokenPair {
  /// Tạo cặp token bất biến cho một phiên.
  const TokenPair({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

/// Cung cấp truy vấn CRUD riêng cho bảng auth_tokens.
class AuthTokensQuery {
  /// Tạo query object dùng chung AppDatabase đã mở.
  const AuthTokensQuery(this._database);

  final AppDatabase _database;

  /// Tạo hoặc thay thế cặp token duy nhất được lưu trên thiết bị.
  Future<int> saveTokens(TokenPair tokens) {
    return _database.insert(authTokensTableName, {
      'id': 1,
      'access_token': tokens.accessToken,
      'refresh_token': tokens.refreshToken,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Đọc cặp token hiện tại hoặc trả null khi chưa có phiên được ghi nhớ.
  Future<TokenPair?> loadTokens() async {
    final rows = await _database.query(
      authTokensTableName,
      columns: const ['access_token', 'refresh_token'],
      where: 'id = ?',
      whereArgs: const [1],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return TokenPair(
      accessToken: rows.first['access_token']! as String,
      refreshToken: rows.first['refresh_token']! as String,
    );
  }

  /// Cập nhật cặp token của phiên hiện tại nếu hàng đã tồn tại.
  Future<int> updateTokens(TokenPair tokens) {
    return _database.update(
      authTokensTableName,
      {
        'access_token': tokens.accessToken,
        'refresh_token': tokens.refreshToken,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: const [1],
    );
  }

  /// Xóa phiên đã ghi nhớ khi đăng xuất hoặc refresh thất bại.
  Future<int> clearTokens() {
    return _database.delete(
      authTokensTableName,
      where: 'id = ?',
      whereArgs: const [1],
    );
  }
}
