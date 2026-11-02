import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStatsCard;
import '../../data/models/report_model.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';
import '../widgets/line_chart_widget.dart';
import '../widgets/period_selector.dart';
import '../widgets/pie_chart_widget.dart';
import '../widgets/report_summary_card.dart';

class AttendanceReportScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const AttendanceReportScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  final _cubit = getIt<ReportsCubit>();
  ReportPeriod _selectedPeriod = ReportPeriod.weekly;
  DateTime? _startDate;
  DateTime? _endDate;
  AttendanceReportData? _reportData;

  @override
  void initState() {
    super.initState();
    _initializeDates();
    _generateReport();
  }

  void _initializeDates() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case ReportPeriod.weekly:
        _startDate = now.subtract(const Duration(days: 7));
        _endDate = now;
        break;
      case ReportPeriod.monthly:
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = now;
        break;
      case ReportPeriod.yearly:
        _startDate = DateTime(now.year, 1, 1);
        _endDate = now;
        break;
      case ReportPeriod.custom:
        break;
    }
  }

  void _generateReport() {
    if (_startDate != null && _endDate != null) {
      _cubit.generateAttendanceReport(
        teacherId: widget.teacherId,
        startDate: _startDate!,
        endDate: _endDate!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Attendance Report'),
          actions: [
            if (_reportData != null)
              PopupMenuButton<ReportFormat>(
                icon: const Icon(Icons.download),
                onSelected: (format) => _exportReport(format),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: ReportFormat.pdf,
                    child: Row(
                      children: [
                        Icon(Icons.picture_as_pdf, size: 20),
                        SizedBox(width: 8),
                        Text('Export PDF'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: ReportFormat.excel,
                    child: Row(
                      children: [
                        Icon(Icons.table_chart, size: 20),
                        SizedBox(width: 8),
                        Text('Export Excel'),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: BlocConsumer<ReportsCubit, ReportsState>(
          listener: (context, state) {
            if (state is ReportsError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is ReportExported) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Report exported: ${state.format.name}'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is ReportsLoading) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(
                    4,
                    (index) => Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: ShimmerStatsCard(),
                    ),
                  ),
                ),
              );
            }

            if (state is AttendanceReportGenerated) {
              _reportData = state.data;
              return _buildReportContent(state.data);
            }

            if (_reportData != null) {
              return _buildReportContent(_reportData!);
            }

            return const Center(child: Text('Generate a report'));
          },
        ),
      ),
    );
  }

  Widget _buildReportContent(AttendanceReportData data) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PeriodSelector(
            selectedPeriod: _selectedPeriod,
            startDate: _startDate,
            endDate: _endDate,
            onPeriodChanged: (period, start, end) {
              setState(() {
                _selectedPeriod = period;
                _startDate = start;
                _endDate = end;
              });
              _generateReport();
            },
          ),
          const SizedBox(height: 24),
          _buildSummaryCards(data),
          const SizedBox(height: 24),
          _buildAttendanceRateChart(data),
          const SizedBox(height: 24),
          _buildDailyAttendanceChart(data),
          const SizedBox(height: 24),
          _buildStudentAttendanceList(data),
          const SizedBox(height: 24),
          _buildSessionDetails(data),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(AttendanceReportData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Summary',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ReportSummaryCard(
                label: 'Sessions',
                value: '${data.totalSessions}',
                icon: Icons.event,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReportSummaryCard(
                label: 'Students',
                value: '${data.totalStudents}',
                icon: Icons.people,
                color: Colors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ReportSummaryCard(
                label: 'Present',
                value: '${data.totalPresent}',
                icon: Icons.check_circle,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReportSummaryCard(
                label: 'Absent',
                value: '${data.totalAbsent}',
                icon: Icons.cancel,
                color: Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAttendanceRateChart(AttendanceReportData data) {
    return ReportPieChartWidget(
      title: 'Attendance Rate',
      sections: [
        PieChartSection(
          value: data.totalPresent.toDouble(),
          title: '${data.attendanceRate.toStringAsFixed(1)}%',
          color: Colors.green,
          radius: 80,
          titleFontSize: 16,
        ),
        PieChartSection(
          value: data.totalAbsent.toDouble(),
          title: '${(100 - data.attendanceRate).toStringAsFixed(1)}%',
          color: Colors.red,
          radius: 70,
          titleFontSize: 14,
        ),
      ],
      legends: const [
        ChartLegend(label: 'Present', color: Colors.green),
        ChartLegend(label: 'Absent', color: Colors.red),
      ],
    );
  }

  Widget _buildDailyAttendanceChart(AttendanceReportData data) {
    if (data.dailyAttendance.isEmpty) return const SizedBox();

    final sortedEntries = data.dailyAttendance.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final dataPoints = sortedEntries
        .map((e) => LineChartDataPoint(
              date: DateTime.parse(e.key),
              value: e.value.toDouble(),
            ))
        .toList();

    return ReportLineChartWidget(
      title: 'Daily Attendance Trend',
      dataPoints: dataPoints,
    );
  }

  Widget _buildStudentAttendanceList(AttendanceReportData data) {
    if (data.studentAttendance.isEmpty) return const SizedBox();

    final sortedStudents = data.studentAttendance.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Student Attendance',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...sortedStudents.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text(entry.key)),
                      Text(
                        '${entry.value} days',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionDetails(AttendanceReportData data) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Details',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...data.details.map((detail) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('MMM d, y').format(detail['date']),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (detail['groupName'] != null && detail['groupName'].toString().isNotEmpty)
                              Text(
                                detail['groupName'],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${detail['present']} Present',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${detail['absent']} Absent',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void _exportReport(ReportFormat format) {
    if (_reportData != null && _startDate != null && _endDate != null) {
      _cubit.exportAttendanceReport(
        data: _reportData!,
        startDate: _startDate!,
        endDate: _endDate!,
        teacherName: widget.teacherName,
        format: format,
      );
    }
  }
}

