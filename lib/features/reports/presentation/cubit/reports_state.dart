import 'package:equatable/equatable.dart';

import '../../data/models/report_model.dart';

abstract class ReportsState extends Equatable {
  const ReportsState();

  @override
  List<Object?> get props => [];
}

class ReportsInitial extends ReportsState {}

class ReportsLoading extends ReportsState {}

// Report Generation States
class AttendanceReportGenerated extends ReportsState {
  final AttendanceReportData data;

  const AttendanceReportGenerated(this.data);

  @override
  List<Object?> get props => [data];
}

class PaymentReportGenerated extends ReportsState {
  final PaymentReportData data;

  const PaymentReportGenerated(this.data);

  @override
  List<Object?> get props => [data];
}

class HomeworkReportGenerated extends ReportsState {
  final HomeworkReportData data;

  const HomeworkReportGenerated(this.data);

  @override
  List<Object?> get props => [data];
}

// Export States
class ReportExporting extends ReportsState {
  final String message;

  const ReportExporting(this.message);

  @override
  List<Object?> get props => [message];
}

class ReportExported extends ReportsState {
  final String filePath;
  final ReportFormat format;

  const ReportExported(this.filePath, this.format);

  @override
  List<Object?> get props => [filePath, format];
}

// History States
class ReportsHistoryLoaded extends ReportsState {
  final List<ReportModel> reports;

  const ReportsHistoryLoaded(this.reports);

  @override
  List<Object?> get props => [reports];
}

class ReportSaved extends ReportsState {}

class ReportDeleted extends ReportsState {}

// Error State
class ReportsError extends ReportsState {
  final String message;

  const ReportsError(this.message);

  @override
  List<Object?> get props => [message];
}
