import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/report_model.dart';

class PDFService {
  Future<File> generateAttendancePDF(
    AttendanceReportData data,
    DateTime startDate,
    DateTime endDate,
    String teacherName,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            _buildHeader('Attendance Report', teacherName, startDate, endDate),
            pw.SizedBox(height: 20),
            _buildSummarySection([
              {'label': 'Total Sessions', 'value': '${data.totalSessions}'},
              {'label': 'Total Students', 'value': '${data.totalStudents}'},
              {'label': 'Total Present', 'value': '${data.totalPresent}'},
              {'label': 'Total Absent', 'value': '${data.totalAbsent}'},
              {
                'label': 'Attendance Rate',
                'value': '${data.attendanceRate.toStringAsFixed(1)}%'
              },
            ]),
            pw.SizedBox(height: 20),
            _buildSectionTitle('Student Attendance'),
            _buildTable(
              headers: ['Student Name', 'Present Days'],
              rows: data.studentAttendance.entries
                  .map((e) => [e.key, '${e.value}'])
                  .toList(),
            ),
            pw.SizedBox(height: 20),
            _buildSectionTitle('Session Details'),
            _buildTable(
              headers: ['Date', 'Group', 'Present', 'Absent'],
              rows: data.details
                  .map((d) => [
                        DateFormat('MMM d, y').format(d['date'] as DateTime),
                        (d['groupName'] ?? '') as String,
                        '${d['present']}',
                        '${d['absent']}',
                      ])
                  .toList()
                  .cast<List<String>>(),
            ),
          ];
        },
      ),
    );

    return _savePDF(pdf, 'attendance_report');
  }

  Future<File> generatePaymentPDF(
    PaymentReportData data,
    DateTime startDate,
    DateTime endDate,
    String teacherName,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            _buildHeader('Payment Report', teacherName, startDate, endDate),
            pw.SizedBox(height: 20),
            _buildSummarySection([
              {
                'label': 'Total Amount',
                'value': 'EGP ${data.totalAmount.toStringAsFixed(2)}'
              },
              {
                'label': 'Total Paid',
                'value': 'EGP ${data.totalPaid.toStringAsFixed(2)}'
              },
              {
                'label': 'Total Pending',
                'value': 'EGP ${data.totalPending.toStringAsFixed(2)}'
              },
              {'label': 'Total Payments', 'value': '${data.totalPayments}'},
              {'label': 'Paid Count', 'value': '${data.paidCount}'},
            ]),
            pw.SizedBox(height: 20),
            _buildSectionTitle('Student Payments'),
            _buildTable(
              headers: ['Student Name', 'Amount Paid (EGP)'],
              rows: data.studentPayments.entries
                  .map((e) => [e.key, e.value.toStringAsFixed(2)])
                  .toList(),
            ),
            pw.SizedBox(height: 20),
            _buildSectionTitle('Payment Details'),
            _buildTable(
              headers: ['Student', 'Title', 'Amount (EGP)', 'Status', 'Date'],
              rows: data.details
                  .map((d) => [
                        d['studentName'] as String,
                        d['title'] as String,
                        (d['amount'] as double).toStringAsFixed(2),
                        d['status'] as String,
                        DateFormat('MMM d, y').format(d['date'] as DateTime),
                      ])
                  .toList()
                  .cast<List<String>>(),
            ),
          ];
        },
      ),
    );

    return _savePDF(pdf, 'payment_report');
  }

  Future<File> generateHomeworkPDF(
    HomeworkReportData data,
    DateTime startDate,
    DateTime endDate,
    String teacherName,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            _buildHeader('Homework Report', teacherName, startDate, endDate),
            pw.SizedBox(height: 20),
            _buildSummarySection([
              {'label': 'Total Homework', 'value': '${data.totalHomework}'},
              {
                'label': 'Total Submissions',
                'value': '${data.totalSubmissions}'
              },
              {'label': 'Completed', 'value': '${data.completedCount}'},
              {'label': 'Pending', 'value': '${data.pendingCount}'},
              {
                'label': 'Completion Rate',
                'value': '${data.completionRate.toStringAsFixed(1)}%'
              },
            ]),
            pw.SizedBox(height: 20),
            _buildSectionTitle('Student Completion'),
            _buildTable(
              headers: ['Student Name', 'Completed Count'],
              rows: data.studentCompletion.entries
                  .map((e) => [e.key, '${e.value}'])
                  .toList(),
            ),
            pw.SizedBox(height: 20),
            _buildSectionTitle('Homework Details'),
            _buildTable(
              headers: [
                'Title',
                'Deadline',
                'Submissions',
                'Completed',
                'Avg Score'
              ],
              rows: data.details
                  .map((d) => [
                        d['title'] as String,
                        DateFormat('MMM d, y').format(d['deadline'] as DateTime),
                        '${d['totalSubmissions']}',
                        '${d['completed']}',
                        (d['averageScore'] as double).toStringAsFixed(1),
                      ])
                  .toList()
                  .cast<List<String>>(),
            ),
          ];
        },
      ),
    );

    return _savePDF(pdf, 'homework_report');
  }

  pw.Widget _buildHeader(
    String title,
    String teacherName,
    DateTime startDate,
    DateTime endDate,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Teacher: $teacherName', style: const pw.TextStyle(fontSize: 12)),
        pw.Text(
          'Period: ${DateFormat('MMM d, y').format(startDate)} - ${DateFormat('MMM d, y').format(endDate)}',
          style: const pw.TextStyle(fontSize: 12),
        ),
        pw.Text(
          'Generated: ${DateFormat('MMM d, y - h:mm a').format(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.Divider(thickness: 2),
      ],
    );
  }

  pw.Widget _buildSummarySection(List<Map<String, String>> items) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey200,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: items
            .map((item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        item['label']!,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(item['value']!),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }

  pw.Widget _buildSectionTitle(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 10),
      ],
    );
  }

  pw.Widget _buildTable({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey300),
          children: headers
              .map((h) => pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(
                      h,
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ))
              .toList(),
        ),
        ...rows.map((row) => pw.TableRow(
              children: row
                  .map((cell) => pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(cell, style: const pw.TextStyle(fontSize: 10)),
                      ))
                  .toList(),
            )),
      ],
    );
  }

  Future<File> _savePDF(pw.Document pdf, String fileName) async {
    final output = await getTemporaryDirectory();
    final file = File(
        '${output.path}/${fileName}_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }
}
