import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/group_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  final String groupId;

  const AddExpenseScreen({super.key, required this.groupId});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  String _splitType = "equal";
  String? _paidBy;
  List<Map<String, dynamic>> _members = [];
  Map<String, double> _shareAmounts = {}; // For unequal/percent splits

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    try {
      final groupProvider = Provider.of<GroupProvider>(context, listen: false);
      final members = await groupProvider.fetchGroupMembers(widget.groupId);
      setState(() {
        _members = members.cast<Map<String, dynamic>>();
        _paidBy = _members.isNotEmpty ? _members.first['user_id'] : null;
        // Default shares
        for (var m in _members) {
          _shareAmounts[m['user_id']] = 0.0;
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Failed to load members: $e")));
    }
  }

  Future<void> _onSubmit12() async {
    if (!_formKey.currentState!.validate()) return;
    if (_paidBy == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select who paid")),
      );
      return;
    }

    final expenseProvider =
        Provider.of<ExpenseProvider>(context, listen: false);

    final amount = double.parse(_amountController.text);

    // Build participants array
    List<Map<String, dynamic>> participants = _members.map((m) {
      final userId = m['user_id'];
      return {
        "user_id": userId,
        "share_amount": _splitType == "unequal"
            ? _shareAmounts[userId]
            : _splitType == "percent"
                ? 0
                : 0,
        "percent":
            _splitType == "percent" ? _shareAmounts[userId] : 0, // percent mode
      };
    }).toList();

    try {
      await expenseProvider.createExpense(
        groupId: widget.groupId,
        description: _descController.text,
        amount: amount,
        currency: "INR",
        paidBy: _paidBy!,
        splitType: _splitType,
        participants: participants,
        externals: [],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Expense added successfully!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("❌ Error: $e")));
    }
  }

  Widget _buildSplitInputs() {
    if (_splitType == "equal") {
      return const Padding(
        padding: EdgeInsets.all(8.0),
        child: Text(
          "Each member will pay equally.",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _members.map((m) {
        final userId = m['user_id'];
        final name = m['name'];
        final currentValue =
            _shareAmounts[userId]?.toStringAsFixed(2) ?? '0.0';

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(flex: 4, child: Text(name)),
              Expanded(
                flex: 3,
                child: TextFormField(
                  keyboardType: TextInputType.number,
                  initialValue: currentValue,
                  decoration: InputDecoration(
                    labelText:
                        _splitType == "unequal" ? "Amount" : "Percent (%)",
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    setState(() {
                      _shareAmounts[userId] = double.tryParse(v) ?? 0.0;
                    });
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_paidBy == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select who paid")),
      );
      return;
    }

    final expenseProvider =
        Provider.of<ExpenseProvider>(context, listen: false);

    final amount = double.parse(_amountController.text);
    final equalShare = amount / _members.length;

    // 🧮 Build participants array correctly
    List<Map<String, dynamic>> participants = _members.map((m) {
      final userId = m['user_id'];
      double shareAmount = 0;

      if (_splitType == "equal") {
        shareAmount = equalShare;
      } else if (_splitType == "unequal") {
        shareAmount = _shareAmounts[userId] ?? 0.0;
      } else if (_splitType == "percent") {
        shareAmount = (amount * ((_shareAmounts[userId] ?? 0) / 100));
      }

      return {
        "user_id": userId,
        "share_amount": shareAmount,
        "percent": _splitType == "percent" ? _shareAmounts[userId] : 0,
      };
    }).toList();

    // 🧾 Final payload
    final expensePayload = {
      "description": _descController.text,
      "amount": amount,
      "currency": "INR",
      "paid_by": _paidBy,
      "split_type": _splitType,
      "participants": participants,
      "externals": []
    };

    try {
      debugPrint("🧾 Participants: $participants");
      await expenseProvider.createExpense(
        groupId: widget.groupId,
        description: _descController.text,
        amount: amount,
        currency: "INR",
        paidBy: _paidBy!,
        splitType: _splitType,
        participants: participants,
        externals: [],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ Expense added successfully!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("❌ Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Expense"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _members.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    TextFormField(
                      controller: _descController,
                      decoration: const InputDecoration(
                        labelText: "Description",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? "Enter description" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Total Amount",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? "Enter amount" : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _paidBy,
                      decoration: const InputDecoration(
                        labelText: "Paid by",
                        border: OutlineInputBorder(),
                      ),
                      items: _members
                          .map((m) => DropdownMenuItem<String>(
                                value: m['user_id'],
                                child: Text(m['name']),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _paidBy = v),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _splitType,
                      decoration: const InputDecoration(
                        labelText: "Split Type",
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: "equal", child: Text("Equal Split")),
                        DropdownMenuItem(
                            value: "unequal", child: Text("Unequal Split")),
                        DropdownMenuItem(
                            value: "percent", child: Text("Percent Split")),
                      ],
                      onChanged: (v) => setState(() => _splitType = v ?? "equal"),
                    ),
                    const SizedBox(height: 12),
                    _buildSplitInputs(),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(16),
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        "Add Expense",
                        style: TextStyle(fontSize: 16),
                      ),
                      onPressed: _onSubmit,
                    )
                  ],
                ),
              ),
            ),
    );
  }
}
