import 'package:flutter/material.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../models/transaction_model.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/label_model.dart';
import 'transaction_detail_screen.dart';
import '../helpers/label_utils.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AuthService _auth = AuthService();
  final DatabaseService _db = DatabaseService();
  List<LabelModel> _labels = [];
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

  // ─── Summary Calculations ─────────────────────────────────────────────────

  /// Returns Monday of the week that contains [now].
  static DateTime _weekStart(DateTime now) {
    return DateTime(now.year, now.month, now.day - (now.weekday - 1));
  }

  double _calculateWeeklyTotal(List<TransactionModel> txs) {
    final now = DateTime.now();
    final start = _weekStart(now);
    final end = start.add(const Duration(days: 7));
    return txs
        .where((tx) =>
            !tx.datetime.isBefore(start) && tx.datetime.isBefore(end))
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double _calculateMonthlyTotal(List<TransactionModel> txs) {
    final now = DateTime.now();
    return txs
        .where((tx) =>
            tx.datetime.year == now.year &&
            tx.datetime.month == now.month)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double _calculateYearlyTotal(List<TransactionModel> txs) {
    final now = DateTime.now();
    return txs
        .where((tx) => tx.datetime.year == now.year)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double _calculateAllTimeTotal(List<TransactionModel> txs) {
    return txs.fold(0.0, (sum, tx) => sum + tx.amount);
  }

  // ─── Summary Card Widget ──────────────────────────────────────────────────

  Widget _buildSummaryCard(
    String label,
    double amount,
    List<Color> gradientColors,
    IconData icon,
  ) {
    return Container(
      width: 150,
      margin: const EdgeInsets.only(right: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradientColors.last.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Icon(icon, color: Colors.white70, size: 16),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '₹${NumberFormat("#,##0").format(amount)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Scrollable Multi-Month Heatmap ──────────────────────────────────────

  /// Tile size for each day cell in the heatmap.
  static const double _tileSz = 26.0;
  static const double _tileGap = 3.0;

  /// Returns the colour for a given daily total.
  Color _heatColor(double total) {
    if (total <= 0) return Colors.grey.shade200;
    if (total < 1000) return Colors.green.shade200;
    if (total < 5000) return Colors.green.shade400;
    return Colors.green.shade700;
  }

  /// Builds a single month heatmap column using explicit rows so that the
  /// height is fully determined and never bleeds into adjacent months.
  Widget _buildMonthGrid(
    DateTime month,
    Map<String, double> dailyTotals,
    DateTime now,
  ) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    // Offset: Mon=0 … Sun=6
    final startOffset = (firstDay.weekday - 1) % 7;

    // Total cells (padded to complete 7-column rows)
    final totalSlots = startOffset + daysInMonth;
    final rowCount = (totalSlots / 7).ceil();



    // Build flat list of tiles (empty SizedBox for padding slots)
    final tiles = List<Widget>.generate(rowCount * 7, (i) {
      if (i < startOffset || i >= startOffset + daysInMonth) {
        return const SizedBox(width: _tileSz, height: _tileSz);
      }
      final day = i - startOffset + 1;
      final date = DateTime(month.year, month.month, day);
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      final total = dailyTotals[dateKey] ?? 0;
      final isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;

      return Tooltip(
        message:
            '${DateFormat.MMMd().format(date)}\n₹${NumberFormat("#,##0").format(total)}',
        child: Container(
          width: _tileSz,
          height: _tileSz,
          decoration: BoxDecoration(
            color: _heatColor(total),
            borderRadius: BorderRadius.circular(3),
            border:
                isToday ? Border.all(color: Colors.orange, width: 2) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: TextStyle(
              fontSize: 7,
              color: total >= 5000 ? Colors.white : Colors.black54,
            ),
          ),
        ),
      );
    });

    // Arrange tiles into rows
    final rows = List<Widget>.generate(rowCount, (r) {
      final rowTiles = tiles.sublist(r * 7, r * 7 + 7);
      return Row(
        children: rowTiles
            .expand((t) => [t, const SizedBox(width: _tileGap)])
            .toList()
          ..removeLast(), // drop trailing gap
      );
    });

    return SizedBox(
      width: 7 * _tileSz + 6 * _tileGap, // exactly 7 cols
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // size to content, no overflow
        children: [
          // Month label
          Text(
            DateFormat('MMM yyyy').format(month),
            style:
                const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          // Weekday header
          Row(
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .expand((d) => [
                      SizedBox(
                        width: _tileSz,
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(
                                fontSize: 7, color: Colors.black45),
                          ),
                        ),
                      ),
                      const SizedBox(width: _tileGap),
                    ])
                .toList()
              ..removeLast(),
          ),
          const SizedBox(height: _tileGap),
          // Day rows
          ...rows.expand((row) => [row, const SizedBox(height: _tileGap)])
              .toList()
            ..removeLast(),
        ],
      ),
    );
  }

  /// Builds the full scrollable heatmap showing the last 6 months.
  Widget _buildHeatmap(List<TransactionModel> txs) {
    // Pre-compute daily totals across all transactions once
    final Map<String, double> dailyTotals = {};
    for (var tx in txs) {
      final dateKey = DateFormat('yyyy-MM-dd').format(tx.datetime);
      dailyTotals[dateKey] = (dailyTotals[dateKey] ?? 0) + tx.amount;
    }

    final now = DateTime.now();
    // Build list newest-first: current month at index 0 (leftmost, immediately
    // visible). User scrolls RIGHT to travel back in time.
    final months = List.generate(
      6,
      (i) => DateTime(now.year, now.month - i, 1),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department,
                  size: 16, color: Colors.orange),
              const SizedBox(width: 6),
              const Text(
                'Activity (Last 6 Months)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  '← scroll for older',
                  style: TextStyle(fontSize: 9, color: Colors.grey.shade500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _buildHeatmapLegend(),
            ],
          ),
          const SizedBox(height: 12),
          // By making the scroll view RTL, the scroll position 0 starts on the right.
          // The newest month (index 0) is therefore painted on the right edge.
          Directionality(
            textDirection: TextDirection.rtl,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                // crossAxisAlignment.start keeps all month columns top-aligned
                crossAxisAlignment: CrossAxisAlignment.start,
                children: months.map((m) {
                  // The scroll view is RTL but we want the actual month grid
                  // (the dates left-to-right) to remain LTR.
                  return Directionality(
                    textDirection: TextDirection.ltr,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16), // gap is now on the left
                      child: _buildMonthGrid(m, dailyTotals, now),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatmapLegend() {
    return Row(
      children: [
        const Text('Less', style: TextStyle(fontSize: 9, color: Colors.black45)),
        const SizedBox(width: 4),
        for (final c in [
          Colors.grey.shade200,
          Colors.green.shade200,
          Colors.green.shade400,
          Colors.green.shade700,
        ])
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(left: 2),
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: 4),
        const Text('More', style: TextStyle(fontSize: 9, color: Colors.black45)),
      ],
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back,',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            Text(
              user?.displayName ?? 'User',
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _auth.signOut();
            },
          )
        ],
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: _db.getTransactions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final allTxs = snapshot.data ?? [];
          final recentTxs = allTxs.take(15).toList();

          final weeklyTotal = _calculateWeeklyTotal(allTxs);
          final monthlyTotal = _calculateMonthlyTotal(allTxs);
          final yearlyTotal = _calculateYearlyTotal(allTxs);
          final allTimeTotal = _calculateAllTimeTotal(allTxs);

          return RefreshIndicator(
            onRefresh: () async {},
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ─── Summary Cards – Horizontal Scroll ───────────────────
                SizedBox(
                  height: 110,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildSummaryCard(
                        'This Week',
                        weeklyTotal,
                        [const Color(0xFFE65100), const Color(0xFFFF8F00)],
                        Icons.date_range,
                      ),
                      _buildSummaryCard(
                        'This Month',
                        monthlyTotal,
                        [primaryColor, primaryColor.withValues(alpha: 0.8)],
                        Icons.calendar_month,
                      ),
                      _buildSummaryCard(
                        'This Year',
                        yearlyTotal,
                        [const Color(0xFF3949AB), const Color(0xFF5C6BC0)],
                        Icons.trending_up,
                      ),
                      _buildSummaryCard(
                        'All Time',
                        allTimeTotal,
                        [const Color(0xFF00897B), const Color(0xFF26A69A)],
                        Icons.all_inclusive,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ─── Scrollable Heatmap ───────────────────────────────────
                _buildHeatmap(allTxs),
                const SizedBox(height: 32),

                // ─── Recent Transactions ──────────────────────────────────
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recentTxs.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Text('No transactions yet.'),
                    ),
                  )
                else
                  ...recentTxs.map((tx) {
                    final label = _getLabel(tx.labelId);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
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
                          backgroundColor: label?.color.withValues(alpha: 0.1) ??
                              primaryColor.withValues(alpha: 0.1),
                          child: Icon(
                            label?.iconData ??
                                Icons.account_balance_wallet,
                            color: label?.color ?? primaryColor,
                          ),
                        ),
                        title: Text(
                          '₹${NumberFormat("#,##0").format(tx.amount)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${label != null ? "${label.name} • " : ""}${DateFormat('MMM dd').format(tx.datetime)}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}
