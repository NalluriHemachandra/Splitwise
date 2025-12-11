import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/expense_provider.dart';
import '../expenses/add_expense_screen.dart';
import '../balances/balances_screen.dart';

class GroupDetailsScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupDetailsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _members = [];
  List<dynamic> _expenses = [];
  double _totalAmount = 0;

  @override
  void initState() {
    super.initState();
    _loadGroupData();
  }

  Future<void> _loadGroupData() async {
    try {
      final groupProvider =
          Provider.of<GroupProvider>(context, listen: false);
      final expenseProvider =
          Provider.of<ExpenseProvider>(context, listen: false);

      final members = await groupProvider.fetchGroupMembers(widget.groupId);
      await expenseProvider.fetchGroupExpenses(widget.groupId);

      final expenses = expenseProvider.expenses;

      final total = expenses.fold<double>(
          0, (sum, e) => sum + (e['amount'] as num).toDouble());

      setState(() {
        _members = members.cast<Map<String, dynamic>>();
        _expenses = expenses;
        _totalAmount = total;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Failed to load group: $e")),
      );
    }
  }

  void _addExpense() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddExpenseScreen(groupId: widget.groupId),
      ),
    );
    _loadGroupData();
  }

  void _openBalances() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BalancesScreen(
          groupId: widget.groupId,
          groupName: widget.groupName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'View Balances',
            onPressed: _openBalances,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload Data',
            onPressed: _loadGroupData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadGroupData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🧑‍🤝‍🧑 Members Section
                      const Text(
                        "Group Members",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        elevation: 2,
                        child: ListView.builder(
                          itemCount: _members.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (context, index) {
                            final m = _members[index];
                            return ListTile(
                              leading: const Icon(Icons.person,
                                  color: Colors.deepPurple),
                              title: Text(m['name'] ?? 'Unknown'),
                              subtitle: Text(m['email'] ?? ''),
                              trailing: Text(
                                m['role'] ?? 'member',
                                style: TextStyle(
                                  color: m['role'] == 'admin'
                                      ? Colors.deepPurple
                                      : Colors.grey,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 💸 Expenses Section
                      const Text(
                        "Expense Activity",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      _expenses.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Center(
                                child: Text(
                                  "No expenses added yet!",
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _expenses.length,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemBuilder: (context, index) {
                                final exp = _expenses[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                      vertical: 6, horizontal: 4),
                                  child: ListTile(
                                    leading: const Icon(Icons.receipt_long,
                                        color: Colors.deepPurple),
                                    title: Text(
                                      exp['description'] ?? "No description",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      "Paid by: ${exp['paid_by']?['name'] ?? 'Unknown'} • ${exp['split_type'] ?? 'N/A'}",
                                    ),
                                    trailing: Text(
                                      "₹${exp['amount']}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.deepPurple),
                                    ),
                                  ),
                                );
                              },
                            ),

                      const SizedBox(height: 20),
                      if (_expenses.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Total Spent",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                "₹${_totalAmount.toStringAsFixed(2)}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExpense,
        backgroundColor: Colors.deepPurple,
        icon: const Icon(Icons.add),
        label: const Text("Add Expense"),
      ),
    );
  }
}
