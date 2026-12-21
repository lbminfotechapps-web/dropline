import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

class EarningsExcelService {
  EarningsExcelService._();
  static List<int> _generateExcelBytes(List<List<Object?>> rows) {
    final workbook = xlsio.Workbook();

    try {
      final sheet = workbook.worksheets[0];

      sheet.name = 'Earnings';

      // ==========================================
      // ADD HEADERS
      // ==========================================

      for (int column = 0; column < _headers.length; column++) {
        sheet.getRangeByIndex(1, column + 1).setText(_headers[column]);
      }

      // ==========================================
      // HEADER STYLE
      // ==========================================

      final headerRange = sheet.getRangeByIndex(1, 1, 1, _headers.length);

      headerRange.cellStyle.backColor = '#217346';
      headerRange.cellStyle.fontColor = '#FFFFFF';
      headerRange.cellStyle.bold = true;
      headerRange.cellStyle.fontSize = 11;

      headerRange.cellStyle.hAlign = xlsio.HAlignType.center;

      headerRange.cellStyle.vAlign = xlsio.VAlignType.center;

      headerRange.rowHeight = 28;

      // ==========================================
      // ADD DATA ROWS
      // ==========================================

      for (int rowIndex = 0; rowIndex < rows.length; rowIndex++) {
        final row = rows[rowIndex];

        for (int column = 0; column < _headers.length; column++) {
          final value = column < row.length ? row[column] : null;

          // Skip empty cells
          if (value == null || value.toString().trim().isEmpty) {
            continue;
          }

          final cell = sheet.getRangeByIndex(rowIndex + 2, column + 1);

          _setCellValue(cell, value);
        }
      }

      // ==========================================
      // DATA STYLE
      // ==========================================

      final dataRange = sheet.getRangeByIndex(
        2,
        1,
        rows.length + 1,
        _headers.length,
      );

      dataRange.cellStyle.fontSize = 11;

      dataRange.cellStyle.vAlign = xlsio.VAlignType.center;

      dataRange.rowHeight = 22;

      // ==========================================
      // COLUMN WIDTHS
      // ==========================================

      const columnWidths = <double>[
        16, // Date
        25, // Name
        35, // Day
        30, // Project Name
        15, // Shift
        18, // Start Time
        18, // Finish Time
        16, // Break Time
        22, // Unpaid Break Time
        15, // Total Hrs
        15, // Paid Time
        15, // Rate
        18, // Amount
      ];

      for (int i = 0; i < columnWidths.length; i++) {
        sheet.getRangeByIndex(1, i + 1).columnWidth = columnWidths[i];
      }

      // ==========================================
      // NUMBER FORMATTING
      // ==========================================

      sheet.getRangeByIndex(2, 12, rows.length + 1, 12).numberFormat =
          '#,##0.00';

      sheet.getRangeByIndex(2, 13, rows.length + 1, 13).numberFormat =
          '#,##0.00';

      // ==========================================
      // GENERATE EXCEL BYTES
      // ==========================================

      final bytes = workbook.saveAsStream();

      if (bytes.isEmpty) {
        throw Exception('Unable to generate Excel file.');
      }

      return bytes;
    } finally {
      workbook.dispose();
    }
  }

  static const List<String> _headers = [
    'Date',
    'Name',
    'Day',
    'Project Name',
    'Shift',
    'Start Time',
    'Finish Time',
    'Break Time',
    'Unpaid Break Time',
    'Total Hrs',
    'Paid Time',
    'Rate',
    'Amount',
  ];

  static const String _mimeType =
      'application/vnd.openxmlformats-officedocument'
      '.spreadsheetml.sheet';
  // ==========================================
  // GENERATE AND SAVE EXCEL
  // ==========================================

  static Future<File> generateExcel({required List<List<Object?>> rows}) async {
    if (rows.isEmpty) {
      throw Exception('No earnings data available to export.');
    }

    final stopwatch = Stopwatch()..start();

    debugPrint('EXCEL_EXPORT: Generation started');

    // Generate Excel in background isolate
    final bytes = await compute(_generateExcelBytes, rows);

    debugPrint(
      'EXCEL_EXPORT: Workbook generated in '
      '${stopwatch.elapsedMilliseconds} ms',
    );

    // Access device storage on main isolate
    final directory = await getApplicationDocumentsDirectory();

    final exportDirectory = Directory(
      '${directory.path}'
      '${Platform.pathSeparator}'
      'EarningsReports',
    );

    await exportDirectory.create(recursive: true);

    final timestamp = DateFormat('yyyyMMdd_HHmmss_SSS').format(DateTime.now());

    final file = File(
      '${exportDirectory.path}'
      '${Platform.pathSeparator}'
      'Earnings_Report_$timestamp.xlsx',
    );

    await file.writeAsBytes(bytes, flush: true);

    stopwatch.stop();

    debugPrint(
      'EXCEL_EXPORT: File saved in '
      '${stopwatch.elapsedMilliseconds} ms total',
    );

    debugPrint('EXCEL_EXPORT: File path: ${file.path}');
    debugPrint('EXCEL_EXPORT: Total rows: ${rows.length}');
    debugPrint('EXCEL_EXPORT: File size: ${bytes.length} bytes');

    return file;
  }

  // ==========================================
  // OPEN EXCEL FILE
  // ==========================================

  static Future<OpenResult> openExcel(File file) async {
    if (!await file.exists()) {
      throw Exception('Excel file not found.');
    }

    return OpenFilex.open(file.path, type: _mimeType);
  }

  // ==========================================
  // SET CELL VALUE
  // ==========================================

  static void _setCellValue(xlsio.Range cell, Object? value) {
    // Keep unavailable fields blank
    if (value == null || value.toString().trim().isEmpty) {
      return;
    }

    if (value is num) {
      cell.setNumber(value.toDouble());
      return;
    }

    if (value is bool) {
      cell.setText(value ? 'TRUE' : 'FALSE');
      return;
    }

    if (value is DateTime) {
      cell.setDateTime(value);
      cell.numberFormat = 'dd-MM-yyyy';
      return;
    }

    cell.setText(value.toString());
  }
}
