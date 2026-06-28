import 'package:flutter/material.dart';
import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../services/database_service.dart';
import 'transaction_detail_screen.dart';
import '../models/label_model.dart';
import '../helpers/label_utils.dart';

/// Chart view modes available in the analytics screen.
enum _ChartView { weekly, monthly, yearly }

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final DatabaseService _db = DatabaseService();
  int _touchedIndex = -1;
  DateTime _touchedDate = DateTime.now();
  List<TransactionModel> _touchedTransactions = [];
  List<LabelModel> _labels = [];
  _ChartView _chartView = _ChartView.monthly;
  StreamSubscription<List<LabelModel>>? _labelSubscription;

  @override
  void initState() {
    super.initState();
    _labelSubscription = _db.getLabels().listen((data) {
      if (mounted) setState(() => _labels = data);
    });
  }

  @override
  void dispose() {
    _labelSubscription?.cancel();
    super.dispose();
  }

  LabelModel? _getLabel(String id) => LabelUtils.getLabel(_labels, id);

  // ─── Week helpers ─────────────────────────────────────────────────────────

  /// Returns Monday of the week that contains [date].
  static DateTime _weekStart(DateTime date) {
    return DateTime(date.year, date.month, date.day - (date.weekday - 1));
  }

  /// Returns a display label for a week start date, e.g. "Mar 3".
  static String _weekLabel(DateTime weekStart) {
    return DateFormat('MMM d').format(weekStart);
  }

  // ─── Weekly bar chart (last 8 weeks) ─────────────────────────────────────

  List<BarChartGroupData> _buildWeeklyBarGroups(
      List<TransactionModel> txs, double maxY) {
    final now = DateTime.now();
    final currentWeekStart = _weekStart(now);
    List<BarChartGroupData> groups = [];

    for (int i = 5; i >= 0; i--) {
      final weekStart =
          currentWeekStart.subtract(Duration(days: i * 7));
      final weekEnd = weekStart.add(const Duration(days: 7));
      final total = txs
          .where((t) =>
              !t.datetime.isBefore(weekStart) &&
              t.datetime.isBefore(weekEnd))
          .fold(0.0, (s, t) => s + t.amount);

      final barIndex = 5 - i;
      groups.add(BarChartGroupData(
        x: barIndex,
        barRods: [
          BarChartRodData(
            toY: total,
            color: _touchedIndex == barIndex
                ? Theme.of(context).colorScheme.secondary
                : Theme.of(context).primaryColor,
            width: 18,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxY,
              color: Colors.grey.shade200,
            ),
          ),
        ],
      ));
    }
    return groups;
  }

  // ─── Monthly bar chart (last 6 months) ───────────────────────────────────

  List<BarChartGroupData> _buildMonthlyBarGroups(
      List<TransactionModel> txs, double maxY) {
    final now = DateTime.now();
    List<BarChartGroupData> groups = [];
    for (int i = 5; i >= 0; i--) {
      final targetDate = DateTime(now.year, now.month - i, 1);
      final total = txs
          .where((t) =>
              t.datetime.year == targetDate.year &&
              t.datetime.month == targetDate.month)
          .fold(0.0, (s, t) => s + t.amount);
      groups.add(BarChartGroupData(
        x: 5 - i,
        barRods: [
          BarChartRodData(
            toY: total,
            color: _touchedIndex == (5 - i)
                ? Theme.of(context).colorScheme.secondary
                : Theme.of(context).primaryColor,
            width: 22,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxY,
              color: Colors.grey.shade200,
            ),
          ),
        ],
      ));
    }
    return groups;
  }

  // ─── Yearly bar chart (last 5 years) ─────────────────────────────────────

  List<BarChartGroupData> _buildYearlyBarGroups(
      List<TransactionModel> txs, double maxY) {
    final now = DateTime.now();
    List<BarChartGroupData> groups = [];
    for (int i = 4; i >= 0; i--) {
      final year = now.year - i;
      final total = txs
          .where((t) => t.datetime.year == year)
          .fold(0.0, (s, t) => s + t.amount);
      groups.add(BarChartGroupData(
        x: 4 - i,
        barRods: [
          BarChartRodData(
            toY: total,
            color: _touchedIndex == (4 - i)
                ? Theme.of(context).colorScheme.secondary
                : Theme.of(context).primaryColor,
            width: 28,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxY,
              color: Colors.grey.shade200,
            ),
          ),
        ],
      ));
    }
    return groups;
  }

  // ─── Touch handlers ───────────────────────────────────────────────────────

  void _onWeeklyBarTouched(int index, List<TransactionModel> allTxs) {
    setState(() {
      _touchedIndex = index;
      final now = DateTime.now();
      final currentWeekStart = _weekStart(now);
      final weekStart =
          currentWeekStart.subtract(Duration(days: (5 - index) * 7));
      final weekEnd = weekStart.add(const Duration(days: 7));
      _touchedDate = weekStart;
      _touchedTransactions = allTxs
          .where((t) =>
              !t.datetime.isBefore(weekStart) &&
              t.datetime.isBefore(weekEnd))
          .toList();
    });
  }

  void _onMonthlyBarTouched(int index, List<TransactionModel> allTxs) {
    setState(() {
      _touchedIndex = index;
      final now = DateTime.now();
      final targetDate = DateTime(now.year, now.month - (5 - index), 1);
      _touchedDate = targetDate;
      _touchedTransactions = allTxs
          .where((t) =>
              t.datetime.year == targetDate.year &&
              t.datetime.month == targetDate.month)
          .toList();
    });
  }

  void _onYearlyBarTouched(int index, List<TransactionModel> allTxs) {
    setState(() {
      _touchedIndex = index;
      final now = DateTime.now();
      final year = now.year - (4 - index);
      _touchedDate = DateTime(year, 1, 1);
      _touchedTransactions =
          allTxs.where((t) => t.datetime.year == year).toList();
    });
  }

  // ─── Pie chart helpers ────────────────────────────────────────────────────

  /// Returns pie sections from the currently selected transactions.
  /// Avoids badgeWidget to prevent the fl_chart 0.71.0 RangeError.
  List<PieChartSectionData> _buildPieSections(List<TransactionModel> txs) {
    final Map<String, double> labelTotals = {};
    for (var tx in txs) {
      final labelId = tx.labelId.isEmpty ? 'unlabeled' : tx.labelId;
      labelTotals[labelId] = (labelTotals[labelId] ?? 0) + tx.amount;
    }

    final grandTotal = txs.fold(0.0, (s, t) => s + t.amount);

    return labelTotals.entries.map((entry) {
      final label = _getLabel(entry.key);
      final color = label?.color ?? Colors.grey;
      final pct = grandTotal > 0
          ? ((entry.value / grandTotal) * 100).toStringAsFixed(0)
          : '0';
      return PieChartSectionData(
        value: entry.value,
        title: '$pct%',
        radius: 55,
        titleStyle: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
        color: color,
      );
    }).toList();
  }

  /// Legend items replacing badge widgets (avoids fl_chart RangeError).
  List<MapEntry<String, Color>> _buildLegendItems(
      List<TransactionModel> txs) {
    final Map<String, double> labelTotals = {};
    for (var tx in txs) {
      final labelId = tx.labelId.isEmpty ? 'unlabeled' : tx.labelId;
      labelTotals[labelId] = (labelTotals[labelId] ?? 0) + tx.amount;
    }
    return labelTotals.entries.map((entry) {
      final label = _getLabel(entry.key);
      return MapEntry(label?.name ?? 'Unlabeled', label?.color ?? Colors.grey);
    }).toList();
  }

  // ─── Stat card widget ─────────────────────────────────────────────────────

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(title,
                style:
                    TextStyle(color: Colors.grey.shade700, fontSize: 11)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 17,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics View')),
      body: StreamBuilder<List<TransactionModel>>(
        stream: _db.getTransactions(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final txs = snapshot.data!;

          if (txs.isEmpty) {
            return const Center(child: Text('No data for analytics yet.'));
          }

          final now = DateTime.now();

          // ─── Avg Income: last 6 completed months ─────────────────────
          double avgTotal = 0;
          int avgMonths = 0;
          for (int i = 1; i <= 6; i++) {
            final d = DateTime(now.year, now.month - i, 1);
            final total = txs
                .where((t) =>
                    t.datetime.year == d.year &&
                    t.datetime.month == d.month)
                .fold(0.0, (s, t) => s + t.amount);
            if (total > 0) {
              avgTotal += total;
              avgMonths++;
            }
          }
          final monthlyAvg = avgMonths == 0 ? 0.0 : avgTotal / avgMonths;

          // ─── Last Month Growth vs Avg ─────────────────────────────────
          final lastMonthDate = DateTime(now.year, now.month - 1, 1);
          final lastMonthTotal = txs
              .where((t) =>
                  t.datetime.year == lastMonthDate.year &&
                  t.datetime.month == lastMonthDate.month)
              .fold(0.0, (s, t) => s + t.amount);
          final growth = monthlyAvg == 0
              ? 0.0
              : ((lastMonthTotal - monthlyAvg) / monthlyAvg) * 100;

          // ─── Max Y for current chart view ─────────────────────────────
          double maxY = 1000;
          if (_chartView == _ChartView.weekly) {
            final currentWeekStart = _weekStart(now);
            for (int i = 0; i < 6; i++) {
              final ws =
                  currentWeekStart.subtract(Duration(days: i * 7));
              final we = ws.add(const Duration(days: 7));
              final total = txs
                  .where((t) =>
                      !t.datetime.isBefore(ws) && t.datetime.isBefore(we))
                  .fold(0.0, (s, t) => s + t.amount);
              if (total > maxY) maxY = total;
            }
          } else if (_chartView == _ChartView.monthly) {
            for (int i = 0; i < 6; i++) {
              final d = DateTime(now.year, now.month - i, 1);
              final total = txs
                  .where((t) =>
                      t.datetime.year == d.year &&
                      t.datetime.month == d.month)
                  .fold(0.0, (s, t) => s + t.amount);
              if (total > maxY) maxY = total;
            }
          } else {
            for (int i = 0; i < 5; i++) {
              final year = now.year - i;
              final total = txs
                  .where((t) => t.datetime.year == year)
                  .fold(0.0, (s, t) => s + t.amount);
              if (total > maxY) maxY = total;
            }
          }
          maxY = (maxY * 1.3).ceilToDouble();

          final isWeekly = _chartView == _ChartView.weekly;
          final isMonthly = _chartView == _ChartView.monthly;
          final selectedTotal =
              _touchedTransactions.fold(0.0, (s, t) => s + t.amount);

          // Helper to format the touched period label
          String touchedPeriodLabel() {
            if (isWeekly) {
              final weekEnd =
                  _touchedDate.add(const Duration(days: 6));
              return '${DateFormat('MMM d').format(_touchedDate)} – ${DateFormat('MMM d').format(weekEnd)}';
            } else if (isMonthly) {
              return DateFormat('MMMM yyyy').format(_touchedDate);
            } else {
              return _touchedDate.year.toString();
            }
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ─── Summary Cards ──────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      _buildStatCard(
                        'Avg Income\n(last 6 mo.)',
                        '₹${NumberFormat.compact().format(monthlyAvg)}',
                        Icons.analytics,
                        Colors.blue,
                      ),
                      const SizedBox(width: 12),
                      _buildStatCard(
                        'Last Month\nGrowth',
                        '${growth >= 0 ? "+" : ""}${growth.toStringAsFixed(1)}%',
                        growth >= 0
                            ? Icons.trending_up
                            : Icons.trending_down,
                        growth >= 0 ? Colors.green : Colors.red,
                      ),
                    ],
                  ),
                ),

                // ─── View Toggle ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: SegmentedButton<_ChartView>(
                    segments: const [
                      ButtonSegment(
                        value: _ChartView.weekly,
                        label: Text('Weekly'),
                        icon: Icon(Icons.date_range),
                      ),
                      ButtonSegment(
                        value: _ChartView.monthly,
                        label: Text('Monthly'),
                        icon: Icon(Icons.calendar_month),
                      ),
                      ButtonSegment(
                        value: _ChartView.yearly,
                        label: Text('Yearly'),
                        icon: Icon(Icons.calendar_today),
                      ),
                    ],
                    selected: {_chartView},
                    onSelectionChanged: (val) {
                      setState(() {
                        _chartView = val.first;
                        _touchedIndex = -1;
                        _touchedTransactions = [];
                      });
                    },
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    isWeekly
                        ? 'Income Volume (Last 6 Weeks)'
                        : isMonthly
                            ? 'Income Volume (Last 6 Months)'
                            : 'Income Volume (Last 5 Years)',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),

                // ─── Bar Chart ───────────────────────────────────────────
                Container(
                  height: 300,
                  padding: const EdgeInsets.only(
                      top: 48, right: 32, left: 16, bottom: 12),
                  child: ClipRect(
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxY,
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                String label;
                                if (isWeekly) {
                                  final ws = _weekStart(now).subtract(
                                      Duration(days: (5 - idx) * 7));
                                  label = _weekLabel(ws);
                                } else if (isMonthly) {
                                  final d = DateTime(
                                      now.year, now.month - (5 - idx), 1);
                                  label = DateFormat('MMM').format(d);
                                } else {
                                  label = '${now.year - (4 - idx)}';
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    label,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 9),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 45,
                              getTitlesWidget: (value, meta) {
                                if (value == 0) return const Text('');
                                return Text(
                                  '₹${NumberFormat.compact().format(value)}',
                                  style: const TextStyle(
                                      fontSize: 9, color: Colors.grey),
                                );
                              },
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.shade300,
                            strokeWidth: 1,
                            dashArray: [5, 5],
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: isWeekly
                            ? _buildWeeklyBarGroups(txs, maxY)
                            : isMonthly
                                ? _buildMonthlyBarGroups(txs, maxY)
                                : _buildYearlyBarGroups(txs, maxY),
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => Colors.blueGrey,
                            fitInsideVertically: true,
                            fitInsideHorizontally: true,
                            getTooltipItem: (group, groupIndex, rod,
                                rodIndex) {
                              return BarTooltipItem(
                                '₹${NumberFormat("#,##0").format(rod.toY)}',
                                const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              );
                            },
                          ),
                          touchCallback: (FlTouchEvent event,
                              barTouchResponse) {
                            if (event.isInterestedForInteractions &&
                                barTouchResponse != null &&
                                barTouchResponse.spot != null) {
                              final idx = barTouchResponse
                                  .spot!.touchedBarGroupIndex;
                              if (isWeekly) {
                                _onWeeklyBarTouched(idx, txs);
                              } else if (isMonthly) {
                                _onMonthlyBarTouched(idx, txs);
                              } else {
                                _onYearlyBarTouched(idx, txs);
                              }
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // ─── Selected Period Summary Card ────────────────────────
                if (_touchedTransactions.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .primaryColor
                            .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Theme.of(context)
                                .primaryColor
                                .withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isWeekly
                                ? Icons.date_range
                                : isMonthly
                                    ? Icons.calendar_month
                                    : Icons.calendar_today,
                            color: Theme.of(context).primaryColor,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  touchedPeriodLabel(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_touchedTransactions.length} transaction${_touchedTransactions.length == 1 ? '' : 's'}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${NumberFormat("#,##0").format(selectedTotal)}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ─── Pie Chart ───────────────────────────────────────────
                if (_touchedTransactions.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text('Distribution by Label',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sections: _buildPieSections(_touchedTransactions),
                        centerSpaceRadius: 40,
                        sectionsSpace: 2,
                      ),
                    ),
                  ),
                  // Legend (replaces badge widgets)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children:
                          _buildLegendItems(_touchedTransactions).map((e) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                  color: e.value,
                                  shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 5),
                            Text(e.key,
                                style: const TextStyle(fontSize: 12)),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],

                const Divider(thickness: 1, height: 32),

                // ─── Transactions List ───────────────────────────────────
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    _touchedIndex == -1
                        ? 'Tap a bar to view details'
                        : isWeekly
                            ? 'Transactions: ${touchedPeriodLabel()}'
                            : isMonthly
                                ? 'Transactions: ${DateFormat("MMM yyyy").format(_touchedDate)}'
                                : 'Transactions: ${_touchedDate.year}',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54),
                  ),
                ),

                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _touchedTransactions.isEmpty
                      ? (_touchedIndex == -1 ? 0 : 1)
                      : _touchedTransactions.length,
                  itemBuilder: (context, index) {
                    if (_touchedTransactions.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child:
                              Text('No transactions for this period.'),
                        ),
                      );
                    }
                    final tx = _touchedTransactions[index];
                    final label = _getLabel(tx.labelId);
                    return ListTile(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TransactionDetailScreen(
                                transaction: tx, label: label),
                          ),
                        );
                      },
                      leading: CircleAvatar(
                        backgroundColor:
                            (label?.color ?? Colors.grey)
                                .withValues(alpha: 0.1),
                        child: Icon(
                          label?.iconData ?? Icons.receipt_long,
                          color: label?.color ??
                              Theme.of(context).primaryColor,
                        ),
                      ),
                      title: Text(
                        '₹${NumberFormat("#,##0.00").format(tx.amount)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${label?.name ?? "No Label"} • ${DateFormat('MMM dd, yyyy').format(tx.datetime)}',
                      ),
                      trailing:
                          const Icon(Icons.chevron_right, size: 16),
                    );
                  },
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}
