// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/animations/page_transition.dart';
import '../../../../shared/widgets/cards/premium_card.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerDashboardGrid, ShimmerListItem, ProfessionalShimmer;
import '../../../../shared/widgets/refresh/premium_refresh_indicator.dart';
import '../../../../shared/widgets/states/premium_error_state.dart';
import '../cubit/payments_cubit.dart';
import '../cubit/payments_state.dart';
import '../widgets/payment_card.dart';

class PaymentDashboardScreen extends StatefulWidget {
  final String teacherId;

  const PaymentDashboardScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<PaymentDashboardScreen> createState() =>
      _PaymentDashboardScreenState();
}

class _PaymentDashboardScreenState extends State<PaymentDashboardScreen> {
  final _cubit = getIt<PaymentsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadDashboardStats(widget.teacherId);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            'Payment Dashboard',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: PremiumRefreshIndicator(
          onRefresh: () async {
            _cubit.loadDashboardStats(widget.teacherId);
          },
          child: BlocBuilder<PaymentsCubit, PaymentsState>(
            builder: (context, state) {
              if (state is PaymentsLoading) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Stats Grid Shimmer - matches actual stats card layout (2x2 grid)
                      ShimmerDashboardGrid(itemCount: 4),
                      const SizedBox(height: AppSpacing.sm),
                      // Total Revenue Card Shimmer - large card with gradient
                      ProfessionalShimmer(
                        child: Container(
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      // Info Cards Row Shimmer (3 small cards)
                      Row(
                        children: [
                          Expanded(
                            child: ProfessionalShimmer(
                              child: Container(
                                height: 90,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ProfessionalShimmer(
                              child: Container(
                                height: 90,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ProfessionalShimmer(
                              child: Container(
                                height: 90,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      // Section Header Shimmer
                      ProfessionalShimmer(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // Payment List Shimmer
                      ...List.generate(
                        3,
                        (index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ShimmerListItem(),
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (state is DashboardStatsLoaded) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatsSection(context, state.stats),
                      const SizedBox(height: 24),
                      if (state.overduePayments.isNotEmpty) ...[
                        _buildSectionHeader(
                          context,
                          'Overdue Payments',
                          Icons.warning,
                          Colors.red,
                        ),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: state.overduePayments.length,
                          itemBuilder: (context, index) {
                            return PaymentCard(
                              payment: state.overduePayments[index],
                              onTap: () {},
                            );
                          },
                        ),
                      ],
                      if (state.todayPayments.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildSectionHeader(
                          context,
                          'Collected Today',
                          Icons.today,
                          Colors.green,
                        ),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: state.todayPayments.length,
                          itemBuilder: (context, index) {
                            return PaymentCard(
                              payment: state.todayPayments[index],
                              onTap: () {},
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                );
              }

              if (state is PaymentsError) {
                return PremiumErrorState(
                  message: state.message,
                  onRetry: () {
                    _cubit.loadDashboardStats(widget.teacherId);
                  },
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection(BuildContext context, Map<String, dynamic> stats) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: StaggeredListAnimation(
                  index: 0,
                  child: _buildStatCard(
                    'Collected Today',
                    'EGP ${_getTodayCollection(stats).toStringAsFixed(2)}',
                    Icons.today,
                    Colors.green,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _buildStatCard(
                  'This Month',
                  'EGP ${stats['totalPaid'].toStringAsFixed(2)}',
                  Icons.calendar_month,
                  Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Outstanding',
                  'EGP ${stats['outstandingBalance'].toStringAsFixed(2)}',
                  Icons.pending_actions,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Overdue',
                  stats['overduePayments'].toString(),
                  Icons.warning,
                  Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primary.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Revenue',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'EGP ${stats['totalAmount'].toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  'Total Payments',
                  stats['totalPayments'].toString(),
                  Icons.receipt_long,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  'Paid',
                  stats['paidPayments'].toString(),
                  Icons.check_circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  'Pending',
                  stats['pendingPayments'].toString(),
                  Icons.schedule,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      backgroundColor: color.withValues(alpha: 0.1),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 24, color: Colors.grey[700]),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border(
          left: BorderSide(color: color, width: 4),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  double _getTodayCollection(Map<String, dynamic> stats) {
    final today = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(today);
    return (stats['dailyCollection']?[todayStr] as num?)?.toDouble() ?? 0.0;
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }
}

