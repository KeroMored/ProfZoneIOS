import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/report_model.dart';

class ExcelService {
  Future<File> generateAttendanceExcel(
    AttendanceReportData data,
    DateTime startDate,
    DateTime endDate,
    String teacherName,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Attendance Report'];

    // Header
    _addHeader(sheet, 'Attendance Report', teacherName, startDate, endDate);

    // Summary
    int row = 6;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('B$row'));
    _setCellValue(sheet, 'A$row', 'SUMMARY', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Sessions');
    _setCellValue(sheet, 'B$row', data.totalSessions);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Students');
    _setCellValue(sheet, 'B$row', data.totalStudents);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Present');
    _setCellValue(sheet, 'B$row', data.totalPresent);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Absent');
    _setCellValue(sheet, 'B$row', data.totalAbsent);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Attendance Rate');
    _setCellValue(sheet, 'B$row', '${data.attendanceRate.toStringAsFixed(1)}%');

    // Student Attendance
    row += 2;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('B$row'));
    _setCellValue(sheet, 'A$row', 'STUDENT ATTENDANCE', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Student Name', bold: true);
    _setCellValue(sheet, 'B$row', 'Present Days', bold: true);
    
    row++;
    for (var entry in data.studentAttendance.entries) {
      _setCellValue(sheet, 'A$row', entry.key);
      _setCellValue(sheet, 'B$row', entry.value);
      row++;
    }

    // Session Details
    row += 1;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('D$row'));
    _setCellValue(sheet, 'A$row', 'SESSION DETAILS', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Date', bold: true);
    _setCellValue(sheet, 'B$row', 'Group', bold: true);
    _setCellValue(sheet, 'C$row', 'Present', bold: true);
    _setCellValue(sheet, 'D$row', 'Absent', bold: true);
    
    row++;
    for (var detail in data.details) {
      _setCellValue(sheet, 'A$row', DateFormat('MMM d, y').format(detail['date']));
      _setCellValue(sheet, 'B$row', detail['groupName'] ?? '');
      _setCellValue(sheet, 'C$row', detail['present']);
      _setCellValue(sheet, 'D$row', detail['absent']);
      row++;
    }

    return _saveExcel(excel, 'attendance_report');
  }

  Future<File> generatePaymentExcel(
    PaymentReportData data,
    DateTime startDate,
    DateTime endDate,
    String teacherName,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Payment Report'];

    // Header
    _addHeader(sheet, 'Payment Report', teacherName, startDate, endDate);

    // Summary
    int row = 6;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('B$row'));
    _setCellValue(sheet, 'A$row', 'SUMMARY', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Amount');
    _setCellValue(sheet, 'B$row', 'EGP ${data.totalAmount.toStringAsFixed(2)}');
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Paid');
    _setCellValue(sheet, 'B$row', 'EGP ${data.totalPaid.toStringAsFixed(2)}');
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Pending');
    _setCellValue(sheet, 'B$row', 'EGP ${data.totalPending.toStringAsFixed(2)}');
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Payments');
    _setCellValue(sheet, 'B$row', data.totalPayments);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Paid Count');
    _setCellValue(sheet, 'B$row', data.paidCount);

    // Student Payments
    row += 2;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('B$row'));
    _setCellValue(sheet, 'A$row', 'STUDENT PAYMENTS', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Student Name', bold: true);
    _setCellValue(sheet, 'B$row', 'Amount Paid (EGP)', bold: true);
    
    row++;
    for (var entry in data.studentPayments.entries) {
      _setCellValue(sheet, 'A$row', entry.key);
      _setCellValue(sheet, 'B$row', entry.value.toStringAsFixed(2));
      row++;
    }

    // Payment Details
    row += 1;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('E$row'));
    _setCellValue(sheet, 'A$row', 'PAYMENT DETAILS', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Student', bold: true);
    _setCellValue(sheet, 'B$row', 'Title', bold: true);
    _setCellValue(sheet, 'C$row', 'Amount (EGP)', bold: true);
    _setCellValue(sheet, 'D$row', 'Status', bold: true);
    _setCellValue(sheet, 'E$row', 'Date', bold: true);
    
    row++;
    for (var detail in data.details) {
      _setCellValue(sheet, 'A$row', detail['studentName']);
      _setCellValue(sheet, 'B$row', detail['title']);
      _setCellValue(sheet, 'C$row', (detail['amount'] as double).toStringAsFixed(2));
      _setCellValue(sheet, 'D$row', detail['status']);
      _setCellValue(sheet, 'E$row', DateFormat('MMM d, y').format(detail['date']));
      row++;
    }

    return _saveExcel(excel, 'payment_report');
  }

  Future<File> generateHomeworkExcel(
    HomeworkReportData data,
    DateTime startDate,
    DateTime endDate,
    String teacherName,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Homework Report'];

    // Header
    _addHeader(sheet, 'Homework Report', teacherName, startDate, endDate);

    // Summary
    int row = 6;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('B$row'));
    _setCellValue(sheet, 'A$row', 'SUMMARY', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Homework');
    _setCellValue(sheet, 'B$row', data.totalHomework);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Total Submissions');
    _setCellValue(sheet, 'B$row', data.totalSubmissions);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Completed');
    _setCellValue(sheet, 'B$row', data.completedCount);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Pending');
    _setCellValue(sheet, 'B$row', data.pendingCount);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Completion Rate');
    _setCellValue(sheet, 'B$row', '${data.completionRate.toStringAsFixed(1)}%');

    // Student Completion
    row += 2;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('B$row'));
    _setCellValue(sheet, 'A$row', 'STUDENT COMPLETION', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Student Name', bold: true);
    _setCellValue(sheet, 'B$row', 'Completed Count', bold: true);
    
    row++;
    for (var entry in data.studentCompletion.entries) {
      _setCellValue(sheet, 'A$row', entry.key);
      _setCellValue(sheet, 'B$row', entry.value);
      row++;
    }

    // Homework Details
    row += 1;
    sheet.merge(CellIndex.indexByString('A$row'), CellIndex.indexByString('E$row'));
    _setCellValue(sheet, 'A$row', 'HOMEWORK DETAILS', bold: true);
    
    row++;
    _setCellValue(sheet, 'A$row', 'Title', bold: true);
    _setCellValue(sheet, 'B$row', 'Deadline', bold: true);
    _setCellValue(sheet, 'C$row', 'Submissions', bold: true);
    _setCellValue(sheet, 'D$row', 'Completed', bold: true);
    _setCellValue(sheet, 'E$row', 'Avg Score', bold: true);
    
    row++;
    for (var detail in data.details) {
      _setCellValue(sheet, 'A$row', detail['title']);
      _setCellValue(sheet, 'B$row', DateFormat('MMM d, y').format(detail['deadline']));
      _setCellValue(sheet, 'C$row', detail['totalSubmissions']);
      _setCellValue(sheet, 'D$row', detail['completed']);
      _setCellValue(sheet, 'E$row', (detail['averageScore'] as double).toStringAsFixed(1));
      row++;
    }

    return _saveExcel(excel, 'homework_report');
  }

  void _addHeader(
    Sheet sheet,
    String title,
    String teacherName,
    DateTime startDate,
    DateTime endDate,
  ) {
    sheet.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('E1'));
    _setCellValue(sheet, 'A1', title, bold: true, fontSize: 18);
    
    sheet.merge(CellIndex.indexByString('A2'), CellIndex.indexByString('E2'));
    _setCellValue(sheet, 'A2', 'Teacher: $teacherName');
    
    sheet.merge(CellIndex.indexByString('A3'), CellIndex.indexByString('E3'));
    _setCellValue(
      sheet,
      'A3',
      'Period: ${DateFormat('MMM d, y').format(startDate)} - ${DateFormat('MMM d, y').format(endDate)}',
    );
    
    sheet.merge(CellIndex.indexByString('A4'), CellIndex.indexByString('E4'));
    _setCellValue(
      sheet,
      'A4',
      'Generated: ${DateFormat('MMM d, y - h:mm a').format(DateTime.now())}',
    );
  }

  void _setCellValue(
    Sheet sheet,
    String cell,
    dynamic value, {
    bool bold = false,
    int fontSize = 11,
  }) {
    final cellObj = sheet.cell(CellIndex.indexByString(cell));
    cellObj.value = TextCellValue(value.toString());
    
    if (bold) {
      cellObj.cellStyle = CellStyle(
        bold: true,
        fontSize: fontSize,
      );
    }
  }

  Future<File> _saveExcel(Excel excel, String fileName) async {
    final output = await getTemporaryDirectory();
    final file = File(
        '${output.path}/${fileName}_${DateTime.now().millisecondsSinceEpoch}.xlsx');
    
    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
    }
    
    return file;
  }
}
