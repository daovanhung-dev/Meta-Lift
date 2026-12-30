/// Chạy refresh khi không có cơ chế khóa liên tab của trình duyệt.
Future<String?> withWebAuthLock(Future<String?> Function() operation) =>
    operation();
