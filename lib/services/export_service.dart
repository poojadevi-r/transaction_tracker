import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/transaction_model.dart';
import '../models/activity_model.dart';

class ExportService {
  Future<String> exportTransactionsToCSV(List<TransactionModel> transactions) async {
    List<List<dynamic>> rows = [];
    // Header
    rows.add(["ID", "Amount", "Date", "Label ID", "Remarks", "Created By"]);

    for (var tx in transactions) {
      rows.add([
        tx.id,
        tx.amount,
        DateFormat('yyyy-MM-dd HH:mm').format(tx.datetime),
        tx.labelId,
        tx.remarks ?? "",
        tx.createdBy
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);
    return await _saveCsvFile(csv, "transactions_export");
  }

  Future<String> exportActivityToCSV(List<ActivityModel> activities) async {
    List<List<dynamic>> rows = [];
    // Header
    rows.add(["ID", "Transaction ID", "Action", "Timestamp", "User Name", "Note"]);

    for (var act in activities) {
      rows.add([
        act.id,
        act.transactionId,
        act.action,
        DateFormat('yyyy-MM-dd HH:mm').format(act.timestamp),
        act.userName,
        act.note ?? ""
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);
    return await _saveCsvFile(csv, "activity_export");
  }

  Future<String> _saveCsvFile(String csvData, String fileNamePrefix) async {
    // Get external storage directory
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final path = "${directory.path}/${fileNamePrefix}_$timestamp.csv";

    final file = File(path);
    await file.writeAsString(csvData);
    
    return path;
  }
}
