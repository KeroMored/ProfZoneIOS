import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';

/// Reusable bar chart widget for performance visualization
class ReportBarChartWidget extends StatelessWidget {
  final String title;
  final List<BarChartDataItem> dataItems;
  final double? maxY;
  final double barWidth;

  const ReportBarChartWidget({
    super.key,
    required this.title,
    required this.dataItems,
    this.maxY,
    this.barWidth = 20,
  });

  @override
  Widget build(BuildContext context) {
    if (dataItems.isEmpty) return const SizedBox();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY ?? 100,
                  barGroups: dataItems
                      .asMap()
                      .entries
                      .map(
                        (entry) => BarChartGroupData(
                          x: entry.key,
                          barRods: [
                            BarChartRodData(
                              toY: entry.value.value,
                              color: entry.value.color ?? AppColors.primary,
                              width: barWidth,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 50,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < dataItems.length) {
                            final label = dataItems[value.toInt()].label;
                            final shortLabel = label.length > 8
                                ? '${label.substring(0, 8)}...'
                                : label;
                            return Transform.rotate(
                              angle: -0.5,
                              child: Text(
                                shortLabel,
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: true),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BarChartDataItem {
  final String label;
  final double value;
  final Color? color;

  const BarChartDataItem({
    required this.label,
    required this.value,
    this.color,
  });
}

