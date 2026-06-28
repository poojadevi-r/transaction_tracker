import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../models/transaction_model.dart';
import '../models/label_model.dart';
import '../services/database_service.dart';
import 'transaction_detail_screen.dart';
import '../helpers/label_utils.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> with SingleTickerProviderStateMixin {
  final DatabaseService _db = DatabaseService();
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<List<LabelModel>>? _labelSubscription;
  
  late TabController _tabController;
  final List<DateTime> _months = [];
  String _searchQuery = '';
  List<LabelModel> _labels = [];

  @override
  void initState() {
    super.initState();
    // Generate the last 12 months for the tabs, oldest to newest
    final now = DateTime.now();
    for (int i = 11; i >= 0; i--) {
      _months.add(DateTime(now.year, now.month - i, 1));
    }
    
    // Focus the latest month by default (last index)
    _tabController = TabController(
      length: _months.length, 
      vsync: this, 
      initialIndex: _months.length - 1,
    );
    
    _labelSubscription = _db.getLabels().listen((data) {
      if (mounted) setState(() => _labels = data);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _labelSubscription?.cancel();
    super.dispose();
  }

  LabelModel? _getLabel(String id) => LabelUtils.getLabel(_labels, id);

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search remarks, label or amount...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                    filled: true,
                    fillColor: Colors.grey.shade200,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.all(0),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.toLowerCase();
                    });
                  },
                ),
              ),
              // Horizontal Tabs
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabs: _months.map((month) {
                  return Tab(text: DateFormat('MMM yyyy').format(month));
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _months.map((month) {
          return StreamBuilder<List<TransactionModel>>(
            stream: _db.getTransactions(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              // All transactions for this month
              final allMonthTxs = snapshot.data!.where((tx) => 
                tx.datetime.year == month.year && tx.datetime.month == month.month
              ).toList();

              // Apply search filter
              var filteredTxs = allMonthTxs;
              if (_searchQuery.isNotEmpty) {
                filteredTxs = allMonthTxs.where((tx) {
                  final label = _getLabel(tx.labelId);
                  final amountMatch = tx.amount.toString().contains(_searchQuery);
                  final remarkMatch = tx.remarks?.toLowerCase().contains(_searchQuery) ?? false;
                  final labelMatch = label?.name.toLowerCase().contains(_searchQuery) ?? false;
                  return amountMatch || remarkMatch || labelMatch;
                }).toList();
              }

              // Compute totals
              final monthTotal = allMonthTxs.fold(0.0, (sum, tx) => sum + tx.amount);
              final filteredTotal = filteredTxs.fold(0.0, (sum, tx) => sum + tx.amount);
              final isFiltered = _searchQuery.isNotEmpty;

              return Column(
                children: [
                  // --- Sticky Total Banner ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isFiltered ? Colors.amber.shade50 : primaryColor.withValues(alpha: 0.07),
                      border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isFiltered ? Icons.filter_alt : Icons.account_balance_wallet_outlined,
                          size: 16,
                          color: isFiltered ? Colors.amber.shade800 : primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isFiltered ? 'Filtered Total:' : 'Month Total:',
                          style: TextStyle(
                            fontSize: 13,
                            color: isFiltered ? Colors.amber.shade800 : primaryColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '₹${NumberFormat("#,##0.00").format(isFiltered ? filteredTotal : monthTotal)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isFiltered ? Colors.amber.shade900 : primaryColor,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          isFiltered
                            ? '${filteredTxs.length} of ${allMonthTxs.length}'
                            : '${allMonthTxs.length} txns',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),

                  // --- Transaction List ---
                  Expanded(
                    child: filteredTxs.isEmpty
                      ? Center(child: Text(isFiltered ? 'No matching transactions.' : 'No transactions found.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: filteredTxs.length,
                          itemBuilder: (context, index) {
                            final tx = filteredTxs[index];
                            final label = _getLabel(tx.labelId);

                            return Card(
                              elevation: 1,
                              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              child: ListTile(
                                onTap: () {
                                  Navigator.push(
                                    context, 
                                    MaterialPageRoute(builder: (_) => TransactionDetailScreen(transaction: tx, label: label))
                                  );
                                },
                                 leading: CircleAvatar(
                                   backgroundColor: label?.color.withValues(alpha: 0.1) ?? primaryColor.withValues(alpha: 0.1),
                                   child: Icon(label?.iconData ?? Icons.receipt, color: label?.color ?? primaryColor),
                                 ),
                                title: Row(
                                  children: [
                                    Text('₹${NumberFormat("#,##0.00").format(tx.amount)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    if (label != null) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: label.color.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          label.name, 
                                          style: TextStyle(
                                            fontSize: 10, 
                                            fontWeight: FontWeight.bold, 
                                            color: Color(int.parse(label.colorCode.replaceFirst('#', '0xFF')))
                                          )
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(DateFormat('MMM dd, yyyy').format(tx.datetime), style: const TextStyle(fontSize: 12)),
                                    if (tx.remarks != null && tx.remarks!.isNotEmpty) 
                                      Text(tx.remarks!, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                                trailing: const Icon(Icons.chevron_right),
                              ),
                            );
                          },
                        ),
                  ),
                ],
              );
            },
          );
        }).toList(),
      ),
    );
  }
}
