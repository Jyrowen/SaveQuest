import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/local_account.dart';
import '../data/smart_savings.dart';
import '../theme/app_theme.dart';
import '../utils/financial_format.dart';
import 'smart_savings_widgets.dart';

class SavingsBalanceSummary extends StatelessWidget {
  const SavingsBalanceSummary({super.key, required this.records});

  final AccountRecords records;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Total Savings',
          style: TextStyle(
            color: AppColors.muted,
            fontFamily: 'monospace',
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatPhp(records.totalSavingsCentavos),
          style: Theme.of(context).textTheme.headlineLarge
              ?.copyWith(fontSize: 34),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _BalanceValue(
                label: 'Available',
                amount: records.availableSavingsCentavos,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BalanceValue(
                label: 'Goal allocated',
                amount: records.allocatedSavingsCentavos,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _BalanceValue extends StatelessWidget {
  const _BalanceValue({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AppColors.muted,
          fontFamily: 'monospace',
          fontSize: 11,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        formatPhp(amount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    ],
  );
}

class SmartSavingsInsights extends StatelessWidget {
  const SmartSavingsInsights({
    super.key,
    required this.records,
    required this.onPlanAllocation,
  });

  final AccountRecords records;
  final VoidCallback onPlanAllocation;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.paper,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          title: Text(
            'Smart savings',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          subtitle: const Text('Growth, allocation, and round-up tools'),
          children: [
            SavingsGrowthChart(records: records),
            const SizedBox(height: 10),
            SavingsDistributionChart(records: records),
            const SizedBox(height: 10),
            WeeklyActivityChart(records: records),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onPlanAllocation,
              icon: const Icon(Icons.tune),
              label: const Text('Plan goal allocations'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: 8),
            const RoundUpCalculator(),
          ],
        ),
      ),
    ),
  );
}

class SavingsGrowthChart extends StatelessWidget {
  const SavingsGrowthChart({super.key, required this.records});

  final AccountRecords records;

  @override
  Widget build(BuildContext context) {
    final points = sevenDaySavingsGrowth(records, DateTime.now());
    return _ChartCard(
      title: 'Savings growth · 7 days',
      child: records.transactions.isEmpty
          ? const _ChartEmptyState(
              message: 'Your savings balance trend will appear after activity is recorded.',
            )
          : Column(
              children: [
                Semantics(
                  label:
                      'Seven-day savings balance chart. Latest balance ${formatPhp(points.last.balanceCentavos)}.',
                  child: SizedBox(
                    height: 118,
                    width: double.infinity,
                    child: CustomPaint(painter: _SavingsLinePainter(points)),
                  ),
                ),
                const SizedBox(height: 6),
                _DayLabels(days: points.map((point) => point.day).toList()),
              ],
            ),
    );
  }
}

class SavingsDistributionChart extends StatelessWidget {
  const SavingsDistributionChart({super.key, required this.records});

  final AccountRecords records;

  @override
  Widget build(BuildContext context) {
    final entries = savingsDistribution(records)
        .where((entry) => entry.amountCentavos > 0)
        .toList();
    final total = entries.fold(0, (sum, entry) => sum + entry.amountCentavos);
    return _ChartCard(
      title: 'Savings distribution',
      child: total == 0
          ? const _ChartEmptyState(
              message:
                  'Add savings or allocate them to a goal to see a breakdown.',
            )
          : Row(
              children: [
                SizedBox(
                  width: 116,
                  height: 116,
                  child: Semantics(
                    label: 'Savings distribution donut chart.',
                    child: CustomPaint(
                      painter: _DonutPainter(entries),
                      child: Center(
                        child: Text(
                          formatPhp(total),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var index = 0; index < entries.length; index++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      _chartColors[index % _chartColors.length],
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  entries[index].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              Text(
                                formatPhp(entries[index].amountCentavos),
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class WeeklyActivityChart extends StatelessWidget {
  const WeeklyActivityChart({super.key, required this.records});

  final AccountRecords records;

  @override
  Widget build(BuildContext context) {
    final points = weeklyDepositWithdrawalActivity(records, DateTime.now());
    final deposits = points.fold(
      0,
      (total, point) => total + point.depositsCentavos,
    );
    final withdrawals = points.fold(
      0,
      (total, point) => total + point.withdrawalsCentavos,
    );
    return _ChartCard(
      title: 'This week',
      child: Column(
        children: [
          Row(
            children: [
              _LegendDot(color: AppColors.gold, label: 'Deposits'),
              const SizedBox(width: 14),
              _LegendDot(color: AppColors.muted, label: 'Withdrawals'),
            ],
          ),
          const SizedBox(height: 8),
          if (deposits == 0 && withdrawals == 0)
            const _ChartEmptyState(
              message: 'No deposits or withdrawals this week.',
            )
          else
            SizedBox(
              height: 110,
              width: double.infinity,
              child: Semantics(
                label:
                    'This week deposits ${formatPhp(deposits)}, withdrawals ${formatPhp(withdrawals)}.',
                child: CustomPaint(painter: _WeeklyBarsPainter(points)),
              ),
            ),
          const SizedBox(height: 4),
          _DayLabels(days: points.map((point) => point.day).toList()),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _ChartEmptyState extends StatelessWidget {
  const _ChartEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted, fontSize: 12),
      ),
    ),
  );
}

class _DayLabels extends StatelessWidget {
  const _DayLabels({required this.days});

  final List<DateTime> days;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final day in days)
        Expanded(
          child: Text(
            const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontFamily: 'monospace',
              fontSize: 9,
            ),
          ),
        ),
    ],
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
    ],
  );
}

const _chartColors = [
  AppColors.gold,
  AppColors.goldDark,
  AppColors.success,
  AppColors.muted,
  AppColors.ink,
];

class _SavingsLinePainter extends CustomPainter {
  const _SavingsLinePainter(this.points);

  final List<SavingsBalancePoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final values = points.map((point) => point.balanceCentavos).toList();
    final minimum = values.reduce((left, right) => left < right ? left : right);
    final maximum = values.reduce((left, right) => left > right ? left : right);
    final range = (maximum - minimum).toDouble();
    final plotHeight = size.height - 16;
    final path = Path();
    for (var index = 0; index < points.length; index++) {
      final x = points.length == 1
          ? size.width / 2
          : index * size.width / (points.length - 1);
      final normalized = range == 0 ? 0.5 : (values[index] - minimum) / range;
      final y = 8 + plotHeight * (1 - normalized);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.goldDark
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    for (var index = 0; index < points.length; index++) {
      final x = points.length == 1
          ? size.width / 2
          : index * size.width / (points.length - 1);
      final normalized = range == 0 ? 0.5 : (values[index] - minimum) / range;
      final y = 8 + plotHeight * (1 - normalized);
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = AppColors.gold);
    }
  }

  @override
  bool shouldRepaint(covariant _SavingsLinePainter oldDelegate) =>
      oldDelegate.points != points;
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.entries);

  final List<SavingsDistributionEntry> entries;

  @override
  void paint(Canvas canvas, Size size) {
    final total = entries.fold(0, (sum, entry) => sum + entry.amountCentavos);
    if (total <= 0) return;
    final diameter = size.width < size.height ? size.width : size.height;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: diameter / 2 - 10,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.butt;
    var start = -math.pi / 2;
    for (var index = 0; index < entries.length; index++) {
      final sweep = 2 * math.pi * entries[index].amountCentavos / total;
      paint.color = _chartColors[index % _chartColors.length];
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.entries != entries;
}

class _WeeklyBarsPainter extends CustomPainter {
  const _WeeklyBarsPainter(this.points);

  final List<WeeklyActivityPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final maximum = points.fold<int>(0, (highest, point) {
      final dayMaximum = point.depositsCentavos > point.withdrawalsCentavos
          ? point.depositsCentavos
          : point.withdrawalsCentavos;
      return highest > dayMaximum ? highest : dayMaximum;
    });
    if (maximum == 0 || points.isEmpty) return;
    final groupWidth = size.width / points.length;
    final barWidth = groupWidth * 0.22;
    final paint = Paint();
    for (var index = 0; index < points.length; index++) {
      final point = points[index];
      final center = groupWidth * (index + 0.5);
      final depositHeight =
          (point.depositsCentavos / maximum) * (size.height - 8);
      final withdrawalHeight =
          (point.withdrawalsCentavos / maximum) * (size.height - 8);
      paint.color = AppColors.gold;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            center - barWidth - 1,
            size.height - depositHeight,
            barWidth,
            depositHeight,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
      paint.color = AppColors.muted;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            center + 1,
            size.height - withdrawalHeight,
            barWidth,
            withdrawalHeight,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyBarsPainter oldDelegate) =>
      oldDelegate.points != points;
}
