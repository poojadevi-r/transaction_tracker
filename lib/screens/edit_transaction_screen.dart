import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../models/activity_model.dart';
import '../models/label_model.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';

class EditTransactionScreen extends StatefulWidget {
  final TransactionModel transaction;
  final LabelModel? label;

  const EditTransactionScreen({super.key, required this.transaction, this.label});

  @override
  State<EditTransactionScreen> createState() => _EditTransactionScreenState();
}

class _EditTransactionScreenState extends State<EditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late TextEditingController _remarksController;
  
  late DateTime _selectedDate;
  LabelModel? _selectedLabel;
  bool _isLoading = false;

  final DatabaseService _dbService = DatabaseService();

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.transaction.amount.toString());
    _remarksController = TextEditingController(text: widget.transaction.remarks ?? '');
    _selectedDate = widget.transaction.datetime;
    _selectedLabel = widget.label;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null && pickedDate != _selectedDate) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  Future<void> _saveTransaction() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        final amount = double.parse(_amountController.text);
        final user = AuthService().currentUser;
        
        if (user == null) {
          throw Exception("User not signed in. Please log in again.");
        }

        final updatedTransaction = TransactionModel(
          id: widget.transaction.id,
          amount: amount,
          datetime: _selectedDate,
          labelId: _selectedLabel?.id ?? '',
          remarks: _remarksController.text.isEmpty ? null : _remarksController.text,
          createdBy: widget.transaction.createdBy,
        );

        final activity = ActivityModel(
          id: '',
          transactionId: widget.transaction.id,
          action: 'Edited',
          timestamp: DateTime.now(),
          userId: user.uid,
          userName: user.displayName ?? 'Unknown',
        );

        await _dbService.updateTransaction(widget.transaction.id, updatedTransaction, activity);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Transaction updated!')),
          );
          Navigator.pop(context, true); // Return true to indicate change
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Transaction'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _amountController,
                      decoration: const InputDecoration(
                        labelText: 'Amount (in Rupees)',
                        prefixIcon: Icon(Icons.currency_rupee),
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Please enter an amount';
                        if (double.tryParse(value) == null) return 'Please enter a valid number';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Colors.grey),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      title: Text('Date: ${DateFormat.yMMMd().format(_selectedDate)}'),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _pickDate,
                    ),
                    const SizedBox(height: 16),
                    StreamBuilder<List<LabelModel>>(
                      stream: _dbService.getLabels(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const CircularProgressIndicator();
                        final labels = snapshot.data ?? [];
                        return DropdownButtonFormField<LabelModel>(
                          decoration: const InputDecoration(
                            labelText: 'Label (Optional)',
                            border: OutlineInputBorder(),
                          ),
                          value: labels.any((l) => l.id == _selectedLabel?.id) 
                              ? labels.firstWhere((l) => l.id == _selectedLabel?.id) 
                              : null,
                          items: labels.map((label) {
                            return DropdownMenuItem(
                              value: label,
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12, // Smaller radius for dropdown item
                                    backgroundColor: label.color,
                                    child: Icon(
                                      label.iconData, 
                                      color: Colors.white, 
                                      size: 16 // Smaller icon size
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(label.name),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) => setState(() => _selectedLabel = value),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _remarksController,
                      decoration: const InputDecoration(
                        labelText: 'Remarks (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _saveTransaction,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      child: const Text('Save Changes', style: TextStyle(fontSize: 18)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
