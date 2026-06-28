import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../models/label_model.dart';
import '../models/activity_model.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import 'edit_transaction_screen.dart';


class TransactionDetailScreen extends StatefulWidget {
  final TransactionModel transaction;
  final LabelModel? label;
  
  const TransactionDetailScreen({super.key, required this.transaction, this.label});

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late TransactionModel _currentTx;
  LabelModel? _currentLabel;
  final DatabaseService _db = DatabaseService();
  final AuthService _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _currentTx = widget.transaction;
    _currentLabel = widget.label;
  }

  Future<void> _deleteTransaction(BuildContext context) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User not signed in.')));
      return;
    }

    final activity = ActivityModel(
      id: '',
      transactionId: _currentTx.id,
      action: 'Deleted',
      timestamp: DateTime.now(),
      userId: user.uid,
      userName: user.displayName ?? 'Unknown',
    );

    try {
      await _db.deleteTransaction(_currentTx.id, activity);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaction deleted.')));
        Navigator.pop(context); // Go back home
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context, 
                MaterialPageRoute(builder: (_) => EditTransactionScreen(transaction: _currentTx, label: _currentLabel))
              );
              if (result == true) {
                // We'll use a StreamBuilder for the body instead of local state for the main data 
                // but we can also refresh local state if needed.
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Transaction?'),
                  content: const Text('Are you sure you want to delete this transaction?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _deleteTransaction(context);
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<TransactionModel?>(
        stream: _db.getTransactionStream(_currentTx.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          
          final tx = snapshot.data ?? _currentTx;
          // Update local copy for edit/delete actions
          _currentTx = tx;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Amount Card
                Card(
                  color: Theme.of(context).primaryColor,
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      children: [
                        Text('₹${NumberFormat("#,##0.00").format(tx.amount)}', 
                            style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 8),
                        Text(DateFormat('EEEE, MMMM d, yyyy').format(tx.datetime), 
                            style: const TextStyle(fontSize: 16, color: Colors.white70)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Details
                // We fetch the label again if labelId changed
                StreamBuilder<LabelModel?>(
                  stream: _db.getLabelStream(tx.labelId),
                  builder: (context, labelSnapshot) {
                    final label = labelSnapshot.data ?? _currentLabel;
                    _currentLabel = label;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: (label?.color ?? Colors.grey).withValues(alpha: 0.1),
                        child: Icon(
                          label?.iconData ?? Icons.label, 
                          color: label?.color ?? Colors.grey
                        ),
                      ),
                      title: const Text('Label'),
                      subtitle: Text(label?.name ?? 'No Label'),
                    );
                  }
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.notes),
                  title: const Text('Remarks'),
                  subtitle: Text(tx.remarks?.isNotEmpty == true ? tx.remarks! : 'No remarks'),
                ),
                const Divider(thickness: 1, height: 48),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                  child: Text('Activity History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                StreamBuilder<List<ActivityModel>>(
                  stream: _db.getActivityLog(tx.id),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return Text('History error.');
                    if (!snapshot.hasData) return const SizedBox();
                    
                    final activities = snapshot.data!;
                    activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));
                    
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: activities.length,
                      itemBuilder: (context, index) {
                        final act = activities[index];
                        return ListTile(
                          leading: Icon(
                            act.action == 'Added' ? Icons.add_circle : (act.action == 'Deleted' ? Icons.remove_circle : Icons.edit),
                            color: act.action == 'Deleted' ? Colors.red : Colors.green,
                          ),
                          title: Text('${act.action} by ${act.userName}'),
                          subtitle: Text(DateFormat('yyyy-MM-dd HH:mm').format(act.timestamp)),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
