import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/admin/lead_management/lead_excel_workbook.dart';

void main() {
  group('LeadExcelWorkbook', () {
    test('reads the Lead sheet after an empty sheet with absolute targets', () {
      final bytes = _absoluteRelationships(_workbookWithLeadRows(10));

      final rows = LeadExcelWorkbook.decode(Uint8List.fromList(bytes));

      expect(rows, hasLength(10));
      expect(rows.first['fullName'], 'Test Customer 1');
      expect(rows.first['phone'], '0900000001');
    });

    test('creates a single-sheet template with the required headers', () {
      final workbook = Excel.decodeBytes(LeadExcelWorkbook.createTemplate());

      expect(workbook.tables.keys, ['Lead']);
      final headers = workbook.tables['Lead']!.rows.first
          .map((cell) => (cell?.value as TextCellValue).value.text)
          .toList();
      expect(headers, LeadExcelWorkbook.headers);
    });

    test('reports missing headers when no sheet matches the form', () {
      final workbook = Excel.createExcel();
      workbook['Lead'].appendRow([TextCellValue('phone')]);
      final bytes = workbook.encode()!;

      expect(
        () => LeadExcelWorkbook.decode(Uint8List.fromList(bytes)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('fullName'),
          ),
        ),
      );
    });

    test('rejects more than 500 non-empty rows', () {
      final bytes = _workbookWithLeadRows(501);

      expect(
        () => LeadExcelWorkbook.decode(Uint8List.fromList(bytes)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('500'),
          ),
        ),
      );
    });
  });
}

List<int> _workbookWithLeadRows(int count) {
  final workbook = Excel.createExcel();
  final sheet = workbook['Lead'];
  sheet.appendRow(
    LeadExcelWorkbook.headers.map((header) => TextCellValue(header)).toList(),
  );
  for (var index = 1; index <= count; index++) {
    sheet.appendRow([
      TextCellValue('090000000${index % 10}'),
      TextCellValue('Test Customer $index'),
      const IntCellValue(30),
      TextCellValue('Synthetic Address'),
      TextCellValue('Synthetic Objective'),
      TextCellValue('UNKNOWN'),
    ]);
  }
  return workbook.encode()!;
}

List<int> _absoluteRelationships(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  const path = 'xl/_rels/workbook.xml.rels';
  final relationship = archive.findFile(path)!;
  final xml = utf8.decode(relationship.content);
  final absoluteXml = xml.replaceAllMapped(RegExp(r'Target="([^"]+)"'), (
    match,
  ) {
    final target = match.group(1)!;
    return 'Target="${target.startsWith('/') ? target : '/xl/$target'}"';
  });
  archive.addFile(ArchiveFile.string(path, absoluteXml));
  return ZipEncoder().encode(archive);
}
