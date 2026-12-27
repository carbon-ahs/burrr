import 'dart:math' as math;

import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_radious.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_summary.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

/// Seven-day income and expense line chart.
class WeeklyIncomeChart extends StatelessWidget {
  const WeeklyIncomeChart({super.key, required this.points});

  final List<DailySummary> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxAmount = points.fold<int>(
      0,
      (currentMax, point) =>
          math.max(currentMax, math.max(point.income, point.expense)),
    );

    return SfCartesianChart(
      margin: EdgeInsets.zero,
      plotAreaBorderWidth: 0,
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        textStyle: theme.textTheme.bodySmall,
      ),
      primaryXAxis: CategoryAxis(
        interval: 1,
        majorGridLines: const MajorGridLines(width: 0),
        axisLine: const AxisLine(width: 0),
        labelStyle: theme.textTheme.bodySmall,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        maximum: maxAmount > 0
            ? maxAmount * AppDimensions.chartYAxisHeadroom
            : null,
        majorGridLines: MajorGridLines(
          width: AppDimensions.chartGridLineWidth,
          color: theme.colorScheme.outlineVariant,
        ),
        axisLine: const AxisLine(width: 0),
        labelStyle: theme.textTheme.bodySmall,
        numberFormat: MoneyFormatter.compactNumberFormat,
      ),
      series: <CartesianSeries<DailySummary, String>>[
        LineSeries<DailySummary, String>(
          name: AppStrings.summaryIncome,
          dataSource: points,
          xValueMapper: (point, _) =>
              DateTimeFormatter.weekdayShort(point.date),
          yValueMapper: (point, _) => point.income,
          color: theme.colorScheme.primary,
          width: AppDimensions.chartLineWidth,
          markerSettings: MarkerSettings(
            isVisible: true,
            color: theme.colorScheme.primary,
          ),
        ),
        LineSeries<DailySummary, String>(
          name: AppStrings.summaryExpenses,
          dataSource: points,
          xValueMapper: (point, _) =>
              DateTimeFormatter.weekdayShort(point.date),
          yValueMapper: (point, _) => point.expense,
          color: theme.colorScheme.error,
          width: AppDimensions.chartLineWidth,
          markerSettings: MarkerSettings(
            isVisible: true,
            color: theme.colorScheme.error,
          ),
        ),
      ],
      tooltipBehavior: TooltipBehavior(
        enable: true,
        builder: (data, point, series, pointIndex, seriesIndex) {
          final daily = data as DailySummary;
          final isExpense = seriesIndex == 1;
          final label = isExpense
              ? AppStrings.expenseLabel
              : AppStrings.incomeLabel;
          final amount = isExpense ? daily.expense : daily.income;
          return Container(
            padding: const EdgeInsets.all(AppDimensions.spacingSM),
            decoration: BoxDecoration(
              color: theme.colorScheme.inverseSurface,
              borderRadius: BorderRadius.circular(AppRoundedCornerSize.medium),
            ),
            child: Text(
              AppStrings.chartTooltip(
                DateTimeFormatter.shortDate(daily.date),
                label,
                MoneyFormatter.format(amount),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onInverseSurface,
              ),
            ),
          );
        },
      ),
    );
  }
}
