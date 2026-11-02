import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStatsCard;
import '../../data/models/report_model.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/period_selector.dart';
import '../widgets/pie_chart_widget.dart';
import '../widgets/report_summary_card.dart';

class HomeworkReportScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const HomeworkReportScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<HomeworkReportScreen> createState() => _HomeworkReportScreenState();
}

class _HomeworkReportScreenState extends State<HomeworkReportScreen> {
  final _cubit = getIt<ReportsCubit>();
  ReportPeriod _selectedPeriod = ReportPeriod.weekly;
  DateTime? _startDate;
  DateTime? _endDate;
  HomeworkReportData? _reportData;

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
      _cubit.generateHomeworkReport(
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
          title: const Text('Homework Report'),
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

            if (state is HomeworkReportGenerated) {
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

  Widget _buildReportContent(HomeworkReportData data) {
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
          _buildCompletionRateChart(data),
          const SizedBox(height: 24),
          _buildStudentPerformanceChart(data),
          const SizedBox(height: 24),
          _buildHomeworkDetails(data),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(HomeworkReportData data) {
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
                label: 'Total Homework',
                value: '${data.totalHomework}',
                icon: Icons.assignment,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReportSummaryCard(
                label: 'Submissions',
                value: '${data.totalSubmissions}',
                icon: Icons.send,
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
                label: 'Completed',
                value: '${data.completedCount}',
                icon: Icons.check_circle,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReportSummaryCard(
                label: 'Pending',
                value: '${data.pendingCount}',
                icon: Icons.pending,
                color: Colors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompletionRateChart(HomeworkReportData data) {
    return ReportPieChartWidget(
      title: 'Completion Rate',
      sections: [
        PieChartSection(
          value: data.completedCount.toDouble(),
          title: '${data.completionRate.toStringAsFixed(1)}%',
          color: Colors.green,
          radius: 80,
          titleFontSize: 16,
        ),
        PieChartSection(
          value: data.pendingCount.toDouble(),
          title: '${(100 - data.completionRate).toStringAsFixed(1)}%',
          color: Colors.orange,
          radius: 70,
          titleFontSize: 14,
        ),
      ],
      legends: const [
        ChartLegend(label: 'Completed', color: Colors.green),
        ChartLegend(label: 'Pending', color: Colors.orange),
      ],
    );
  }

  Widget _buildStudentPerformanceChart(HomeworkReportData data) {
    if (data.averageScores.isEmpty) return const SizedBox();

    final sortedScores = data.averageScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topStudents = sortedScores.take(10).toList();

    final dataItems = topStudents
        .map((entry) => BarChartDataItem(
              label: entry.key,
              value: entry.value,
            ))
        .toList();

    return ReportBarChartWidget(
      title: 'Top Student Performance (Avg Score)',
      dataItems: dataItems,
      maxY: 100,
    );
  }

  Widget _buildHomeworkDetails(HomeworkReportData data) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Homework Details',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...data.details.map((detail) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              detail['title'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${detail['averageScore'].toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 12, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            'Deadline: ${DateFormat('MMM d, y').format(detail['deadline'])}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            '${detail['completed']}/${detail['totalSubmissions']} completed',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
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
      _cubit.exportHomeworkReport(
        data: _reportData!,
        startDate: _startDate!,
        endDate: _endDate!,
        teacherName: widget.teacherName,
        format: format,
      );
    }
  }
}

