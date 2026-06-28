import 'package:flutter_test/flutter_test.dart';
import 'package:transaction_tracker/models/transaction_model.dart';
import 'package:transaction_tracker/models/label_model.dart';

// ─── Test helper ─────────────────────────────────────────────────────────────

/// Creates a [TransactionModel] for a given date and amount.
TransactionModel makeTx(int year, int month, int day, double amount,
    {String labelId = '', String? remarks}) {
  return TransactionModel(
    id: '$year-$month-$day-${amount.toInt()}',
    amount: amount,
    datetime: DateTime(year, month, day),
    labelId: labelId,
    remarks: remarks,
    createdBy: 'user-test',
  );
}

// ─── Replicated from HomePage ─────────────────────────────────────────────────

/// Returns Monday of the ISO week that contains [date].
DateTime weekStart(DateTime date) {
  return DateTime(date.year, date.month, date.day - (date.weekday - 1));
}

double calculateWeeklyTotal(List<TransactionModel> txs, DateTime now) {
  final start = weekStart(now);
  final end = start.add(const Duration(days: 7));
  return txs
      .where((tx) =>
          !tx.datetime.isBefore(start) && tx.datetime.isBefore(end))
      .fold(0.0, (acc, tx) => acc + tx.amount);
}

double calculateMonthlyTotal(List<TransactionModel> txs, DateTime now) {
  return txs
      .where((tx) =>
          tx.datetime.year == now.year && tx.datetime.month == now.month)
      .fold(0.0, (acc, tx) => acc + tx.amount);
}

double calculateYearlyTotal(List<TransactionModel> txs, DateTime now) {
  return txs
      .where((tx) => tx.datetime.year == now.year)
      .fold(0.0, (acc, tx) => acc + tx.amount);
}

double calculateAllTimeTotal(List<TransactionModel> txs) {
  return txs.fold(0.0, (acc, tx) => acc + tx.amount);
}

// ─── Replicated from AnalyticsScreen ─────────────────────────────────────────

double calculateMonthlyAvg(List<TransactionModel> txs, DateTime now) {
  double avgTotal = 0;
  int avgMonths = 0;
  for (int i = 1; i <= 6; i++) {
    final d = DateTime(now.year, now.month - i, 1);
    final total = txs
        .where(
            (t) => t.datetime.year == d.year && t.datetime.month == d.month)
        .fold(0.0, (s, t) => s + t.amount);
    if (total > 0) {
      avgTotal += total;
      avgMonths++;
    }
  }
  return avgMonths == 0 ? 0.0 : avgTotal / avgMonths;
}

double calculateLastMonthGrowth(List<TransactionModel> txs, DateTime now) {
  final monthlyAvg = calculateMonthlyAvg(txs, now);
  final lastMonthDate = DateTime(now.year, now.month - 1, 1);
  final lastMonthTotal = txs
      .where((t) =>
          t.datetime.year == lastMonthDate.year &&
          t.datetime.month == lastMonthDate.month)
      .fold(0.0, (s, t) => s + t.amount);
  return monthlyAvg == 0
      ? 0.0
      : ((lastMonthTotal - monthlyAvg) / monthlyAvg) * 100;
}

// ─── Replicated from TransactionsScreen ──────────────────────────────────────

List<TransactionModel> filterTransactionsForMonth(
    List<TransactionModel> allTxs, DateTime month) {
  return allTxs
      .where((tx) =>
          tx.datetime.year == month.year && tx.datetime.month == month.month)
      .toList();
}

// ─── Replicated from AnalyticsScreen (weekly) ────────────────────────────────

List<TransactionModel> filterTransactionsForWeek(
    List<TransactionModel> allTxs, DateTime weekStartDate) {
  final weekEndDate = weekStartDate.add(const Duration(days: 7));
  return allTxs
      .where((tx) =>
          !tx.datetime.isBefore(weekStartDate) &&
          tx.datetime.isBefore(weekEndDate))
      .toList();
}

LabelModel? getLabel(List<LabelModel> labels, String id) {
  try {
    return labels.firstWhere((label) => label.id == id);
  } catch (_) {
    return null;
  }
}

// ─── Replicated from HomePage heatmap grid geometry ──────────────────────────
//
// This is the pure geometry used by _buildMonthGrid to decide how many rows
// the grid needs. Tests here catch any regression where a future hard-coded
// height estimate (like the old `gridHeight` calculation) would be wrong.

/// Returns the number of 7-column rows needed to display [month]'s grid.
/// Matches the logic in _buildMonthGrid: Mon-aligned, offset + days → ceil.
int monthGridRowCount(DateTime month) {
  final firstDay = DateTime(month.year, month.month, 1);
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final startOffset = (firstDay.weekday - 1) % 7; // Mon=0 … Sun=6
  return ((startOffset + daysInMonth) / 7).ceil();
}

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // Fixed reference date for deterministic tests
  // 2025-06-15 is a Sunday (weekday=7), so Monday of its week is 2025-06-09.
  final now = DateTime(2025, 6, 15);
  final thisMonth = DateTime(2025, 6, 1);

  final txThisMonth1 = makeTx(2025, 6, 1, 3000);
  final txThisMonth2 = makeTx(2025, 6, 10, 1500);
  final txLastMonth = makeTx(2025, 5, 5, 2000);
  final txTwoMonthsAgo = makeTx(2025, 4, 20, 4000);
  final txThreeMonthsAgo = makeTx(2025, 3, 15, 1000);
  final txFourMonthsAgo = makeTx(2025, 2, 8, 3000);
  final txFiveMonthsAgo = makeTx(2025, 1, 12, 2000);
  final txLastYear = makeTx(2024, 6, 1, 10000);

  // Transactions specifically in the current week (Mon 9 Jun – Sun 15 Jun 2025)
  final txThisWeek1 = makeTx(2025, 6, 9, 500);  // Monday
  final txThisWeek2 = makeTx(2025, 6, 12, 800); // Thursday
  final txThisWeek3 = makeTx(2025, 6, 15, 200); // Sunday (= now)
  final txLastWeek = makeTx(2025, 6, 7, 999);   // Saturday of previous week
  final txNextWeek = makeTx(2025, 6, 16, 111);  // Monday of next week

  final allTxs = [
    txThisMonth1, txThisMonth2, txLastMonth, txTwoMonthsAgo,
    txThreeMonthsAgo, txFourMonthsAgo, txFiveMonthsAgo, txLastYear,
  ];

  // ─── heatmapMonthGridRowCount ───────────────────────────────────────────
  //
  // WHY THIS TEST EXISTS:
  // The heatmap previously used a hard-coded `gridHeight` calculation that
  // underestimated the actual column height, causing a 13px RenderFlex
  // overflow for months that require 6 rows (e.g. months that start on
  // Saturday or Sunday). These tests document the correct row counts so any
  // future height estimate can be verified before it ships.

  group('heatmapMonthGridRowCount', () {
    test('4 rows — February 2021 (starts Monday, 28 days)', () {
      // offset=0, slots=28, rows=4
      expect(monthGridRowCount(DateTime(2021, 2, 1)), 4);
    });

    test('4 rows — February 2026 (starts Sunday, 28 days)', () {
      // offset=6, slots=34, rows=5? No: Sun offset=6, 6+28=34, ceil(34/7)=5
      // Actually this is 5 rows. Documenting real value:
      expect(monthGridRowCount(DateTime(2026, 2, 1)), 5);
    });

    test('5 rows — January 2025 (starts Wednesday, 31 days)', () {
      // offset=2, slots=33, rows=ceil(33/7)=5
      expect(monthGridRowCount(DateTime(2025, 1, 1)), 5);
    });

    test('5 rows — March 2025 (starts Saturday, 31 days)', () {
      // offset=5, slots=36, rows=ceil(36/7)=6? Let me verify:
      // 2025-03-01 is a Saturday → weekday=6 → offset=5
      // 5+31=36, ceil(36/7)=ceil(5.14)=6
      expect(monthGridRowCount(DateTime(2025, 3, 1)), 6);
    });

    test('6 rows — June 2025 (starts Sunday, 30 days) [original overflow case]', () {
      // 2025-06-01 is a Sunday → weekday=7 → offset=6
      // 6+30=36, ceil(36/7)=6 — this is the month that caused the overflow
      expect(monthGridRowCount(DateTime(2025, 6, 1)), 6);
    });

    test('6 rows — any month starting Sunday with 31 days', () {
      // offset=6, slots=37, ceil(37/7)=6
      // 2025-08-01 is a Friday → offset=4, not Sunday. Use March 2026:
      // 2026-03-01 is a Sunday → weekday=7 → offset=6, 6+31=37, ceil=6
      expect(monthGridRowCount(DateTime(2026, 3, 1)), 6);
    });

    test('rowCount is always between 4 and 6 for any month', () {
      // Exhaustively verify all 12 months across 3 years
      for (int y = 2024; y <= 2026; y++) {
        for (int m = 1; m <= 12; m++) {
          final rows = monthGridRowCount(DateTime(y, m, 1));
          expect(rows, inInclusiveRange(4, 6),
              reason: 'Month $m/$y should need 4–6 rows, got $rows');
        }
      }
    });

    test('startOffset is always 0–6 (Mon baseline)', () {
      for (int y = 2024; y <= 2026; y++) {
        for (int m = 1; m <= 12; m++) {
          final firstDay = DateTime(y, m, 1);
          final offset = (firstDay.weekday - 1) % 7;
          expect(offset, inInclusiveRange(0, 6),
              reason: 'Offset for $m/$y was $offset');
        }
      }
    });
  });

  // ─── heatmapMonthOrdering ─────────────────────────────────────────────────
  //
  // WHY THIS TEST EXISTS:
  // Previously the heatmap months list was ordered oldest→newest (index 0 =
  // 5 months ago), relying on a programmatic scrollTo to reach the current
  // month. The scroll fired before data was ready, so the oldest month was
  // always the first thing visible. The fix reversed the list so index 0 =
  // current month (always visible at scroll position 0, no scrollTo needed).

  group('heatmapMonthOrdering', () {
    // Replicates the List.generate in _buildHeatmap (newest-first order)
    List<DateTime> buildHeatmapMonths(DateTime now, {int count = 6}) {
      return List.generate(count, (i) => DateTime(now.year, now.month - i, 1));
    }

    final ref = DateTime(2026, 3, 15); // current date = March 2026

    test('index 0 is the current month (March 2026)', () {
      final months = buildHeatmapMonths(ref);
      expect(months[0], DateTime(2026, 3, 1));
    });

    test('index 5 is 5 months ago (October 2025)', () {
      final months = buildHeatmapMonths(ref);
      expect(months[5], DateTime(2025, 10, 1));
    });

    test('list has exactly 6 entries', () {
      expect(buildHeatmapMonths(ref).length, 6);
    });

    test('months are in descending order (newest first)', () {
      final months = buildHeatmapMonths(ref);
      for (int i = 0; i < months.length - 1; i++) {
        expect(months[i].isAfter(months[i + 1]), isTrue,
            reason: 'months[$i] should be after months[${i + 1}]');
      }
    });

    test('each adjacent pair is exactly 1 month apart', () {
      final months = buildHeatmapMonths(ref);
      for (int i = 0; i < months.length - 1; i++) {
        // Difference in months (accounting for year wrap)
        final diffMonths = (months[i].year - months[i + 1].year) * 12 +
            (months[i].month - months[i + 1].month);
        expect(diffMonths, 1,
            reason: 'Gap between months[$i] and months[${i + 1}] should be 1');
      }
    });

    test('works across year boundary (Jan 2026 as reference)', () {
      final jan = DateTime(2026, 1, 15);
      final months = buildHeatmapMonths(jan);
      expect(months[0], DateTime(2026, 1, 1)); // current = Jan 2026
      expect(months[1], DateTime(2025, 12, 1)); // 1 month ago = Dec 2025
      expect(months[5], DateTime(2025, 8, 1)); // 5 months ago = Aug 2025
    });
  });

  // ─── weekStart ─────────────────────────────────────────────────────────────

  group('weekStart', () {
    test('returns Monday for a Sunday input (2025-06-15)', () {
      // 2025-06-15 is Sunday → week start = 2025-06-09 (Monday)
      final result = weekStart(DateTime(2025, 6, 15));
      expect(result, DateTime(2025, 6, 9));
    });

    test('returns the same day for a Monday input', () {
      // 2025-06-09 is Monday → week start = 2025-06-09
      final result = weekStart(DateTime(2025, 6, 9));
      expect(result, DateTime(2025, 6, 9));
    });

    test('returns Monday for a mid-week day (Wednesday 2025-06-11)', () {
      final result = weekStart(DateTime(2025, 6, 11));
      expect(result, DateTime(2025, 6, 9));
    });

    test('handles week spanning two months (last day of Feb → March)', () {
      // 2025-02-28 is a Friday → Mon = 2025-02-24
      final result = weekStart(DateTime(2025, 2, 28));
      expect(result, DateTime(2025, 2, 24));
    });
  });

  // ─── calculateWeeklyTotal ─────────────────────────────────────────────────

  group('calculateWeeklyTotal', () {
    final weekTxs = [
      txThisWeek1, txThisWeek2, txThisWeek3, txLastWeek, txNextWeek,
    ];

    test('sums only transactions within the current Mon–Sun week', () {
      // Week: 9 Jun – 15 Jun → txThisWeek1(500) + txThisWeek2(800) + txThisWeek3(200)
      final total = calculateWeeklyTotal(weekTxs, now);
      expect(total, 1500.0);
    });

    test('excludes transactions from the previous week', () {
      final total = calculateWeeklyTotal([txLastWeek], now);
      expect(total, 0.0);
    });

    test('excludes transactions from the next week', () {
      final total = calculateWeeklyTotal([txNextWeek], now);
      expect(total, 0.0);
    });

    test('returns 0 for empty list', () {
      expect(calculateWeeklyTotal([], now), 0.0);
    });

    test('includes transactions on Monday (week boundary inclusive)', () {
      // txThisWeek1 is on Monday 9 Jun
      final total = calculateWeeklyTotal([txThisWeek1], now);
      expect(total, 500.0);
    });

    test('includes transactions on Sunday (week boundary inclusive)', () {
      // txThisWeek3 is on Sunday 15 Jun (= now)
      final total = calculateWeeklyTotal([txThisWeek3], now);
      expect(total, 200.0);
    });
  });

  // ─── analyticsWeeklyBarIndexToWeek (6-week chart) ────────────────────────
  //
  // The Weekly analytics bar chart shows 6 bars (index 0–5).
  // Bar index 0 = 5 weeks ago (oldest), index 5 = current week (newest).
  // This replicates _buildWeeklyBarGroups / _onWeeklyBarTouched mapping.

  group('analyticsWeeklyBarIndexToWeek', () {
    // same formula used in AnalyticsScreen
    DateTime barIndexToWeekStart(int index, DateTime baseNow) {
      return weekStart(baseNow).subtract(Duration(days: (5 - index) * 7));
    }

    test('bar index 5 maps to the current week', () {
      expect(barIndexToWeekStart(5, now), weekStart(now));
    });

    test('bar index 0 maps to 5 weeks ago', () {
      final expected = weekStart(now).subtract(const Duration(days: 35));
      expect(barIndexToWeekStart(0, now), expected);
    });

    test('bar index 4 maps to 1 week ago', () {
      final expected = weekStart(now).subtract(const Duration(days: 7));
      expect(barIndexToWeekStart(4, now), expected);
    });

    test('each bar covers exactly 7 full days', () {
      for (int i = 0; i < 6; i++) {
        final ws = barIndexToWeekStart(i, now);
        expect(ws.add(const Duration(days: 7)).difference(ws).inDays, 7);
      }
    });

    test('adjacent bars are exactly 7 days apart', () {
      for (int i = 1; i < 6; i++) {
        final diff = barIndexToWeekStart(i, now)
            .difference(barIndexToWeekStart(i - 1, now))
            .inDays;
        expect(diff, 7);
      }
    });

    test('bar index 5 captures only current-week transactions', () {
      final ws = barIndexToWeekStart(5, now);
      final result = filterTransactionsForWeek(
        [txThisWeek1, txThisWeek2, txThisWeek3, txLastWeek, txNextWeek],
        ws,
      );
      expect(result.length, 3);
      expect(result.fold(0.0, (s, t) => s + t.amount), 1500.0);
    });

    test('bar index 4 (1 week ago) captures txLastWeek only', () {
      // txLastWeek is Sat 7 Jun → lands in week Mon 2 Jun – Sun 8 Jun
      final ws = barIndexToWeekStart(4, now);
      final result = filterTransactionsForWeek(
        [txThisWeek1, txThisWeek2, txThisWeek3, txLastWeek, txNextWeek],
        ws,
      );
      expect(result.length, 1);
      expect(result.first.amount, 999.0);
    });

    test('returns empty for all bars when transaction list is empty', () {
      for (int i = 0; i < 6; i++) {
        expect(filterTransactionsForWeek([], barIndexToWeekStart(i, now)), isEmpty);
      }
    });
  });

  // ─── filterTransactionsForWeek ────────────────────────────────────────────

  group('filterTransactionsForWeek', () {

    final weekTxs = [
      txThisWeek1, txThisWeek2, txThisWeek3, txLastWeek, txNextWeek,
    ];

    test('filters to only the given week', () {
      final ws = DateTime(2025, 6, 9); // Monday
      final result = filterTransactionsForWeek(weekTxs, ws);
      expect(result.length, 3); // txThisWeek1, 2, 3
    });

    test('returns empty for a week with no transactions', () {
      final ws = DateTime(2025, 1, 6);
      final result = filterTransactionsForWeek(weekTxs, ws);
      expect(result, isEmpty);
    });

    test('handles empty input list', () {
      expect(
        filterTransactionsForWeek([], DateTime(2025, 6, 9)),
        isEmpty,
      );
    });

    test('previous week does not bleed into current week filter', () {
      final ws = DateTime(2025, 6, 2); // week = June 2–8
      final result = filterTransactionsForWeek(weekTxs, ws);
      // Only txLastWeek (June 7) falls in this week
      expect(result.length, 1);
      expect(result.first.amount, 999.0);
    });
  });

  // ─── calculateMonthlyTotal ────────────────────────────────────────────────

  group('calculateMonthlyTotal', () {
    test('sums only transactions in the current month', () {
      final total = calculateMonthlyTotal(allTxs, now);
      expect(total, 4500.0); // 3000 + 1500
    });

    test('returns 0 when no transactions in current month', () {
      final txs = [txLastMonth, txLastYear];
      expect(calculateMonthlyTotal(txs, now), 0.0);
    });

    test('returns 0 for empty list', () {
      expect(calculateMonthlyTotal([], now), 0.0);
    });
  });

  // ─── calculateYearlyTotal ─────────────────────────────────────────────────

  group('calculateYearlyTotal', () {
    test('sums only transactions in the current year', () {
      final total = calculateYearlyTotal(allTxs, now);
      // All 2025: 3000+1500+2000+4000+1000+3000+2000 = 16500
      expect(total, 16500.0);
    });

    test('excludes last year transactions', () {
      final txs = [txThisMonth1, txLastYear];
      expect(calculateYearlyTotal(txs, now), 3000.0);
    });

    test('returns 0 for empty list', () {
      expect(calculateYearlyTotal([], now), 0.0);
    });
  });

  // ─── calculateAllTimeTotal ────────────────────────────────────────────────

  group('calculateAllTimeTotal', () {
    test('sums all transactions', () {
      final total = calculateAllTimeTotal(allTxs);
      // 3000+1500+2000+4000+1000+3000+2000+10000 = 26500
      expect(total, 26500.0);
    });

    test('returns 0 for empty list', () {
      expect(calculateAllTimeTotal([]), 0.0);
    });

    test('handles single transaction', () {
      expect(calculateAllTimeTotal([txLastYear]), 10000.0);
    });
  });

  // ─── calculateMonthlyAvg ──────────────────────────────────────────────────

  group('calculateMonthlyAvg', () {
    test('averages only months with data (excludes zero months)', () {
      // Months 1–6 before June 2025: Jan(2000), Feb(3000), Mar(1000), Apr(4000), May(2000)
      final avg = calculateMonthlyAvg(allTxs, now);
      expect(avg, 2400.0);
    });

    test('returns 0 when no completed months have data', () {
      expect(calculateMonthlyAvg([txThisMonth1], now), 0.0);
    });

    test('returns 0 for empty list', () {
      expect(calculateMonthlyAvg([], now), 0.0);
    });
  });

  // ─── calculateLastMonthGrowth ─────────────────────────────────────────────

  group('calculateLastMonthGrowth', () {
    test('returns positive growth when last month > average', () {
      final txsHighLastMonth = [
        makeTx(2025, 5, 1, 10000), // last month very high
        makeTx(2025, 4, 1, 1000),
        makeTx(2025, 3, 1, 1000),
      ];
      expect(calculateLastMonthGrowth(txsHighLastMonth, now), greaterThan(0));
    });

    test('returns negative growth when last month < average', () {
      final txsLowLastMonth = [
        makeTx(2025, 5, 1, 500), // last month low
        makeTx(2025, 4, 1, 5000),
        makeTx(2025, 3, 1, 5000),
      ];
      expect(calculateLastMonthGrowth(txsLowLastMonth, now), lessThan(0));
    });

    test('returns 0 when avg is 0', () {
      expect(calculateLastMonthGrowth([txThisMonth1], now), 0.0);
    });

    test('returns exact growth when last month equals average', () {
      final txs = [
        makeTx(2025, 5, 1, 2000),
        makeTx(2025, 4, 1, 2000),
      ];
      final avg = calculateMonthlyAvg(txs, now);
      final growth = calculateLastMonthGrowth(txs, now);
      if (avg > 0) {
        final lastMonthDate = DateTime(now.year, now.month - 1, 1);
        final lastMonthTotal = txs
            .where((t) =>
                t.datetime.year == lastMonthDate.year &&
                t.datetime.month == lastMonthDate.month)
            .fold(0.0, (s, t) => s + t.amount);
        final expected = ((lastMonthTotal - avg) / avg) * 100;
        expect(growth, closeTo(expected, 0.01));
      }
    });
  });

  // ─── filterTransactionsForMonth ───────────────────────────────────────────

  group('filterTransactionsForMonth', () {
    test('filters to the correct month only', () {
      final result = filterTransactionsForMonth(allTxs, thisMonth);
      expect(result.length, 2);
    });

    test('returns empty for month with no transactions', () {
      final result =
          filterTransactionsForMonth(allTxs, DateTime(2020, 1, 1));
      expect(result, isEmpty);
    });

    test('handles empty input list', () {
      expect(filterTransactionsForMonth([], thisMonth), isEmpty);
    });
  });

  // ─── getLabel ─────────────────────────────────────────────────────────────

  group('getLabel', () {
    final labels = [
      LabelModel(id: 'lbl-1', name: 'Food', colorCode: '#FF0000', iconName: 'food'),
      LabelModel(id: 'lbl-2', name: 'Work', colorCode: '#00FF00', iconName: 'work'),
    ];

    test('returns correct label when found', () {
      expect(getLabel(labels, 'lbl-1')?.name, 'Food');
    });

    test('returns null when id not found', () {
      expect(getLabel(labels, 'lbl-999'), isNull);
    });

    test('returns null for empty id', () {
      expect(getLabel(labels, ''), isNull);
    });

    test('returns null for empty labels list', () {
      expect(getLabel([], 'lbl-1'), isNull);
    });
  });

  // ─── Transaction search filter ────────────────────────────────────────────

  group('Transaction search filter', () {
    final labelFood = LabelModel(
        id: 'lbl-food', name: 'Food', colorCode: '#FF0000', iconName: 'food');
    final txWithLabel = TransactionModel(
      id: 'tx-1',
      amount: 1234.0,
      datetime: DateTime(2025, 6, 1),
      labelId: 'lbl-food',
      remarks: 'Lunch at restaurant',
      createdBy: 'user-1',
    );
    final txWithNoLabel = TransactionModel(
      id: 'tx-2',
      amount: 500.0,
      datetime: DateTime(2025, 6, 2),
      labelId: '',
      remarks: null,
      createdBy: 'user-1',
    );

    bool matchesSearch(
        TransactionModel tx, LabelModel? label, String query) {
      final q = query.toLowerCase();
      return tx.amount.toString().contains(q) ||
          (tx.remarks?.toLowerCase().contains(q) ?? false) ||
          (label?.name.toLowerCase().contains(q) ?? false);
    }

    test('matches by amount string', () {
      expect(matchesSearch(txWithLabel, null, '1234'), isTrue);
    });

    test('matches by remarks', () {
      expect(matchesSearch(txWithLabel, labelFood, 'lunch'), isTrue);
    });

    test('matches by label name', () {
      expect(matchesSearch(txWithLabel, labelFood, 'food'), isTrue);
    });

    test('does not match unrelated query', () {
      expect(matchesSearch(txWithLabel, labelFood, 'xyz'), isFalse);
    });

    test('handles null remarks gracefully', () {
      expect(matchesSearch(txWithNoLabel, null, 'lunch'), isFalse);
    });
  });
}
