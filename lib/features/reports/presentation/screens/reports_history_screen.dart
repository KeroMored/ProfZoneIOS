import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerListItem;
import '../../data/models/report_model.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';

class ReportsHistoryScreen extends StatefulWidget {
  final String teacherId;

  const ReportsHistoryScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<ReportsHistoryScreen> createState() => _ReportsHistoryScreenState();
}

class _ReportsHistoryScreenState extends State<ReportsHistoryScreen> {
  final _cubit = getIt<ReportsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadReportsHistory(widget.teacherId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reports History'),
        ),
        body: BlocBuilder<ReportsCubit, ReportsState>(
          builder: (context, state) {
            if (state is ReportsLoading) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(
                    5,
                    (index) => Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: ShimmerListItem(),
                    ),
                  ),
                ),
              );
            }

            if (state is ReportsError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 80,
                      color: Colors.red[300],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => _cubit.loadReportsHistory(widget.teacherId),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            if (state is ReportsHistoryLoaded) {
              if (state.reports.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Reports Yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Generate reports to see them here',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.reports.length,
                itemBuilder: (context, index) {
                  final report = state.reports[index];
                  return _buildReportCard(report);
                },
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }

  Widget _buildReportCard(ReportModel report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showReportDetails(report),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getReportColor(report.type).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getReportIcon(report.type),
                      color: _getReportColor(report.type),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getReportTitle(report.type),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('MMM d, y').format(report.startDate)} - ${DateFormat('MMM d, y').format(report.endDate)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmDelete(report.id),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.schedule, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'Generated: ${DateFormat('MMM d, y - h:mm a').format(report.createdAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getReportIcon(ReportType type) {
    switch (type) {
      case ReportType.attendance:
        return Icons.event_available;
      case ReportType.homework:
        return Icons.assignment;
      case ReportType.payments:
        return Icons.payments;
      case ReportType.students:
        return Icons.people;
      case ReportType.groups:
        return Icons.groups;
    }
  }

  Color _getReportColor(ReportType type) {
    switch (type) {
      case ReportType.attendance:
        return Colors.green;
      case ReportType.homework:
        return Colors.blue;
      case ReportType.payments:
        return Colors.orange;
      case ReportType.students:
        return Colors.purple;
      case ReportType.groups:
        return Colors.teal;
    }
  }

  String _getReportTitle(ReportType type) {
    switch (type) {
      case ReportType.attendance:
        return 'Attendance Report';
      case ReportType.homework:
        return 'Homework Report';
      case ReportType.payments:
        return 'Payment Report';
      case ReportType.students:
        return 'Students Report';
      case ReportType.groups:
        return 'Groups Report';
    }
  }

  void _showReportDetails(ReportModel report) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getReportTitle(report.type),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow('Period', report.period.name.toUpperCase()),
            _buildDetailRow(
              'Date Range',
              '${DateFormat('MMM d, y').format(report.startDate)} - ${DateFormat('MMM d, y').format(report.endDate)}',
            ),
            _buildDetailRow(
              'Generated',
              DateFormat('MMM d, y - h:mm a').format(report.createdAt),
            ),
            if (report.pdfUrl != null)
              _buildDetailRow('PDF', 'Available'),
            if (report.excelUrl != null)
              _buildDetailRow('Excel', 'Available'),
            const SizedBox(height: 20),
            Row(
              children: [
                if (report.pdfUrl != null)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Open PDF'),
                    ),
                  ),
                if (report.pdfUrl != null && report.excelUrl != null)
                  const SizedBox(width: 12),
                if (report.excelUrl != null)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.table_chart),
                      label: const Text('Open Excel'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Report'),
        content: const Text('Are you sure you want to delete this report?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _cubit.deleteReport(id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

