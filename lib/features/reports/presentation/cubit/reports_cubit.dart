import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/report_model.dart';
import '../../data/repositories/reports_repository_impl.dart';
import '../../data/services/excel_service.dart';
import '../../data/services/pdf_service.dart';
import 'reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  final ReportsRepository repository;
  final PDFService pdfService;
  final ExcelService excelService;
  final Uuid uuid;

  String? _currentTeacherId;

  ReportsCubit({
    required this.repository,
    required this.pdfService,
    required this.excelService,
    required this.uuid,
  }) : super(ReportsInitial());

  // ============ GENERATE REPORTS ============

  Future<void> generateAttendanceReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    emit(ReportsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.generateAttendanceReport(
      teacherId: teacherId,
      startDate: startDate,
      endDate: endDate,
      groupId: groupId,
      studentId: studentId,
    );

    result.fold(
      (failure) => emit(ReportsError(failure.message)),
      (data) => emit(AttendanceReportGenerated(data)),
    );
  }

  Future<void> generatePaymentReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    emit(ReportsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.generatePaymentReport(
      teacherId: teacherId,
      startDate: startDate,
      endDate: endDate,
      groupId: groupId,
      studentId: studentId,
    );

    result.fold(
      (failure) => emit(ReportsError(failure.message)),
      (data) => emit(PaymentReportGenerated(data)),
    );
  }

  Future<void> generateHomeworkReport({
    required String teacherId,
    required DateTime startDate,
    required DateTime endDate,
    String? groupId,
    String? studentId,
  }) async {
    emit(ReportsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.generateHomeworkReport(
      teacherId: teacherId,
      startDate: startDate,
      endDate: endDate,
      groupId: groupId,
      studentId: studentId,
    );

    result.fold(
      (failure) => emit(ReportsError(failure.message)),
      (data) => emit(HomeworkReportGenerated(data)),
    );
  }

  // ============ EXPORT REPORTS ============

  Future<void> exportAttendanceReport({
    required AttendanceReportData data,
    required DateTime startDate,
    required DateTime endDate,
    required String teacherName,
    required ReportFormat format,
  }) async {
    emit(const ReportExporting('Generating report...'));

    try {
      if (format == ReportFormat.pdf || format == ReportFormat.both) {
        final pdfFile = await pdfService.generateAttendancePDF(
          data,
          startDate,
          endDate,
          teacherName,
        );
        
        if (format == ReportFormat.pdf) {
          await _sharePDF(pdfFile);
          emit(ReportExported(pdfFile.path, ReportFormat.pdf));
          return;
        }
      }

      if (format == ReportFormat.excel || format == ReportFormat.both) {
        final excelFile = await excelService.generateAttendanceExcel(
          data,
          startDate,
          endDate,
          teacherName,
        );
        
        await _shareFile(excelFile);
        emit(ReportExported(excelFile.path, ReportFormat.excel));
      }
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> exportPaymentReport({
    required PaymentReportData data,
    required DateTime startDate,
    required DateTime endDate,
    required String teacherName,
    required ReportFormat format,
  }) async {
    emit(const ReportExporting('Generating report...'));

    try {
      if (format == ReportFormat.pdf || format == ReportFormat.both) {
        final pdfFile = await pdfService.generatePaymentPDF(
          data,
          startDate,
          endDate,
          teacherName,
        );
        
        if (format == ReportFormat.pdf) {
          await _sharePDF(pdfFile);
          emit(ReportExported(pdfFile.path, ReportFormat.pdf));
          return;
        }
      }

      if (format == ReportFormat.excel || format == ReportFormat.both) {
        final excelFile = await excelService.generatePaymentExcel(
          data,
          startDate,
          endDate,
          teacherName,
        );
        
        await _shareFile(excelFile);
        emit(ReportExported(excelFile.path, ReportFormat.excel));
      }
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> exportHomeworkReport({
    required HomeworkReportData data,
    required DateTime startDate,
    required DateTime endDate,
    required String teacherName,
    required ReportFormat format,
  }) async {
    emit(const ReportExporting('Generating report...'));

    try {
      if (format == ReportFormat.pdf || format == ReportFormat.both) {
        final pdfFile = await pdfService.generateHomeworkPDF(
          data,
          startDate,
          endDate,
          teacherName,
        );
        
        if (format == ReportFormat.pdf) {
          await _sharePDF(pdfFile);
          emit(ReportExported(pdfFile.path, ReportFormat.pdf));
          return;
        }
      }

      if (format == ReportFormat.excel || format == ReportFormat.both) {
        final excelFile = await excelService.generateHomeworkExcel(
          data,
          startDate,
          endDate,
          teacherName,
        );
        
        await _shareFile(excelFile);
        emit(ReportExported(excelFile.path, ReportFormat.excel));
      }
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  // ============ HISTORY ============

  Future<void> loadReportsHistory(String teacherId) async {
    emit(ReportsLoading());
    _currentTeacherId = teacherId;

    final result = await repository.getReports(teacherId);

    result.fold(
      (failure) => emit(ReportsError(failure.message)),
      (reports) => emit(ReportsHistoryLoaded(reports)),
    );
  }

  Future<void> saveReport(ReportModel report) async {
    final result = await repository.saveReport(report);

    result.fold(
      (failure) => emit(ReportsError(failure.message)),
      (_) {
        emit(ReportSaved());
        if (_currentTeacherId != null) {
          loadReportsHistory(_currentTeacherId!);
        }
      },
    );
  }

  Future<void> deleteReport(String id) async {
    final result = await repository.deleteReport(id);

    result.fold(
      (failure) => emit(ReportsError(failure.message)),
      (_) {
        emit(ReportDeleted());
        if (_currentTeacherId != null) {
          loadReportsHistory(_currentTeacherId!);
        }
      },
    );
  }

  // ============ HELPERS ============

  Future<void> _sharePDF(File file) async {
    await Printing.sharePdf(
      bytes: await file.readAsBytes(),
      filename: file.path.split('/').last,
    );
  }

  Future<void> _shareFile(File file) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Report',
    );
  }
}
