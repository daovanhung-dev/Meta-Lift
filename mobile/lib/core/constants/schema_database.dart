/// Tên bảng lưu cặp token của phiên đăng nhập hiện tại.
const String authTokensTableName = 'auth_tokens';

/// Lệnh tạo bảng token SQLite cho schema version đầu tiên.
const String createAuthTokensTableSql =
    '''
  CREATE TABLE $authTokensTableName (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    access_token TEXT NOT NULL,
    refresh_token TEXT NOT NULL,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  )
''';

/// Danh sách DDL được chạy khi tạo mới toàn bộ database.
const List<String> initialDatabaseSchema = [createAuthTokensTableSql];
