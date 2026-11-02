import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStatsCard;
import '../../data/models/report_model.dart';
import '../cubit/reports_cubit.dart';
import '../cubit/reports_state.dart';
import '../widgets/line_chart_widget.dart';
import '../widgets/period_selector.dart';
import '../widgets/pie_chart_widget.dart';
import '../widgets/report_summary_card.dart';

class PaymentReportScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const PaymentReportScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<PaymentReportScreen> createState() => _PaymentReportScreenState();
}

class _PaymentReportScreenState extends State<PaymentReportScreen> {
  final _cubit = getIt<ReportsCubit>();
  ReportPeriod _selectedPeriod = ReportPeriod.weekly;
  DateTime? _startDate;
  DateTime? _endDate;
  PaymentReportData? _reportData;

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
      _cubit.generatePaymentReport(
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
          title: const Text('Payment Report'),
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

            if (state is PaymentReportGenerated) {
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

  Widget _buildReportContent(PaymentReportData data) {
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
          _buildPaymentStatusChart(data),
          const SizedBox(height: 24),
          _buildDailyRevenueChart(data),
          const SizedBox(height: 24),
          _buildPaymentDetails(data),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(PaymentReportData data) {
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
                label: 'Total Revenue',
                value: 'EGP ${data.totalAmount.toStringAsFixed(0)}',
                icon: Icons.attach_money,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReportSummaryCard(
                label: 'Collected',
                value: 'EGP ${data.totalPaid.toStringAsFixed(0)}',
                icon: Icons.check_circle,
                color: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ReportSummaryCard(
                label: 'Pending',
                value: 'EGP ${data.totalPending.toStringAsFixed(0)}',
                icon: Icons.pending,
                color: Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ReportSummaryCard(
                label: 'Payments',
                value: '${data.totalPayments}',
                icon: Icons.receipt,
                color: Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaymentStatusChart(PaymentReportData data) {
    final sections = <PieChartSection>[
      PieChartSection(
        value: data.totalPaid,
        title: 'Paid\n${data.paidCount}',
        color: Colors.green,
        radius: 80,
        titleFontSize: 14,
      ),
      PieChartSection(
        value: data.totalPending,
        title: 'Pending\n${data.pendingCount}',
        color: Colors.orange,
        radius: 70,
        titleFontSize: 14,
      ),
    ];

    final legends = <ChartLegend>[
      const ChartLegend(label: 'Paid', color: Colors.green),
      const ChartLegend(label: 'Pending', color: Colors.orange),
    ];

    if (data.totalCancelled > 0) {
      sections.add(
        PieChartSection(
          value: data.totalCancelled,
          title: 'Cancelled\n${data.cancelledCount}',
          color: Colors.red,
          radius: 60,
          titleFontSize: 12,
        ),
      );
      legends.add(const ChartLegend(label: 'Cancelled', color: Colors.red));
    }

    return ReportPieChartWidget(
      title: 'Payment Status Distribution',
      sections: sections,
      legends: legends,
    );
  }

  Widget _buildDailyRevenueChart(PaymentReportData data) {
    if (data.dailyPayments.isEmpty) return const SizedBox();

    final sortedEntries = data.dailyPayments.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final dataPoints = sortedEntries
        .map((e) => LineChartDataPoint(
              date: DateTime.parse(e.key),
              value: e.value,
            ))
        .toList();

    return ReportLineChartWidget(
      title: 'Daily Revenue Trend',
      dataPoints: dataPoints,
      leftTitleFormatter: (value) => value.toInt().toString(),
    );
  }

  Widget _buildPaymentDetails(PaymentReportData data) {
    if (data.details.isEmpty) return const SizedBox();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Payments',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...data.details.take(10).map((detail) {
              final status = detail['status'] as String;
              Color statusColor = Colors.grey;
              if (status == 'paid') statusColor = Colors.green;
              if (status == 'pending') statusColor = Colors.orange;
              if (status == 'cancelled') statusColor = Colors.red;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            detail['studentName'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            detail['title'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'EGP ${(detail['amount'] as double).toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _exportReport(ReportFormat format) {
    if (_reportData != null && _startDate != null && _endDate != null) {
      _cubit.exportPaymentReport(
        data: _reportData!,
        startDate: _startDate!,
        endDate: _endDate!,
        teacherName: widget.teacherName,
        format: format,
      );
    }
  }
}

