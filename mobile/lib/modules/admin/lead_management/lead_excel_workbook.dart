import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart';

/// Tạo form XLSX Lead và đọc dữ liệu từ sheet có đúng bộ cột của form.
abstract final class LeadExcelWorkbook {
  /// Tên các cột được gửi lên API nhập Lead hàng loạt.
  static const List<String> headers = [
    'phone',
    'fullName',
    'age',
    'address',
    'objective',
    'initialPotential',
  ];

  /// Số Lead tối đa được nhập trong một lần.
  static const int maxRows = 500;

  /// Tạo workbook chỉ có một sheet Lead với hàng tiêu đề của API.
  static Uint8List createTemplate() {
    final workbook = Excel.createExcel();
    workbook.rename('Sheet1', 'Lead');
    workbook['Lead'].appendRow(
      headers.map((header) => TextCellValue(header)).toList(),
    );
    final bytes = workbook.encode();
    if (bytes == null) {
      throw StateError('Không tạo được file mẫu.');
    }
    return Uint8List.fromList(bytes);
  }

  /// Đọc sheet có đủ các cột Lead, bỏ qua dòng trống và giữ giới hạn batch.
  static List<Map<String, Object?>> decode(Uint8List bytes) {
    final workbook = Excel.decodeBytes(bytes);
    final tables = workbook.tables;
    final sheet = _findLeadSheet(tables);
    final header = sheet.rows.first.map(_cellText).toList(growable: false);
    final indexes = {
      for (final (index, name) in header.indexed) name.trim(): index,
    };
    final missing = headers
        .where((name) => !indexes.containsKey(name))
        .toList();
    if (missing.isNotEmpty) {
      throw FormatException('Thiếu cột: ${missing.join(', ')}');
    }

    final rows = <Map<String, Object?>>[];
    for (final row in sheet.rows.skip(1)) {
      final data = <String, Object?>{
        for (final key in headers)
          key: indexes[key]! < row.length ? _cellText(row[indexes[key]!]) : '',
      };
      if (data.values.every((value) => value.toString().trim().isEmpty)) {
        continue;
      }
      rows.add(data);
    }
    if (rows.length > maxRows) {
      throw const FormatException('Tối đa 500 dòng mỗi lần nhập.');
    }
    return rows;
  }

  /// Ưu tiên sheet Lead; nếu bị đổi tên thì tìm sheet có đủ header.
  static Sheet _findLeadSheet(Map<String, Sheet> tables) {
    final lead = tables['Lead'];
    if (lead != null && _hasRequiredHeaders(lead)) return lead;
    for (final sheet in tables.values) {
      if (_hasRequiredHeaders(sheet)) return sheet;
    }

    final populated = tables.values.where((sheet) => sheet.rows.isNotEmpty);
    if (populated.isEmpty) {
      throw const FormatException('File không có sheet chứa hàng tiêu đề.');
    }
    final header = populated.first.rows.first.map(_cellText).toSet();
    final missing = headers.where((name) => !header.contains(name)).toList();
    throw FormatException('Thiếu cột: ${missing.join(', ')}');
  }

  /// Kiểm tra sheet có hàng đầu tiên chứa đủ sáu header Lead.
  static bool _hasRequiredHeaders(Sheet sheet) {
    if (sheet.rows.isEmpty) return false;
    final header = sheet.rows.first.map(_cellText).map((value) => value.trim());
    final names = header.toSet();
    return headers.every(names.contains);
  }

  /// Chuyển các kiểu cell được form dùng thành chuỗi an toàn.
  static String _cellText(Data? cell) => switch (cell?.value) {
    final TextCellValue value => value.value.text ?? '',
    final IntCellValue value => value.value.toString(),
    final DoubleCellValue value => value.value.toString(),
    final BoolCellValue value => value.value.toString(),
    _ => '',
  };
}
