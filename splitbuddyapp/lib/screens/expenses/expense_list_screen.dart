import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/expense_provider.dart';
import '../expenses/add_expense_screen.dart';

class ExpenseListScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const ExpenseListScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  bool _isLoading = true;
  double _totalAmount = 0;

  @override
  void initState() {
    super.initState();
    _fetchExpenses();
  }

  Future<void> _fetchExpenses() async {
    final expenseProvider =
        Provider.of<ExpenseProvider>(context, listen: false);

    try {
      await expenseProvider.fetchGroupExpenses(widget.groupId);

      // Calculate total amount
      final total = expenseProvider.expenses.fold<double>(
          0, (sum, e) => sum + (e['amount'] as num).toDouble());

      setState(() {
        _totalAmount = total;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("❌ Error fetching expenses: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error fetching expenses")));
      setState(() => _isLoading = false);
    }
  }

  void _navigateToAddExpense() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddExpenseScreen(groupId: widget.groupId),
      ),
    );
    _fetchExpenses();
  }

  @override
  Widget build(BuildContext context) {
    final expenses = context.watch<ExpenseProvider>().expenses;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : expenses.isEmpty
              ? const Center(
                  child: Text(
                    "No expenses yet!",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchExpenses,
                  child: ListView.builder(
                    itemCount: expenses.length,
                    itemBuilder: (context, index) {
                      final exp = expenses[index];
                      return Card(
                        margin:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        elevation: 2,
                        child: ListTile(
                          leading: const Icon(Icons.receipt_long,
                              color: Colors.deepPurple),
                          title: Text(
                            exp['description'] ?? "No description",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          subtitle: Text(
                            "Paid by: ${exp['paid_by_name'] ?? 'Unknown'} | ${exp['split_type'] ?? 'N/A'}",
                            style: const TextStyle(color: Colors.grey),
                          ),
                          trailing: Text(
                            "₹${exp['amount']}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.deepPurple),
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddExpense,
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: _isLoading
          ? null
          : Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade50,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Total Expenses:",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    "₹${_totalAmount.toStringAsFixed(2)}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                        fontSize: 16),
                  ),
                ],
              ),
            ),
    );
  }
}
