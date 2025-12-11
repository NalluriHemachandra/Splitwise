import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/settlement_provider.dart';

class SettleUpScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const SettleUpScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<SettleUpScreen> createState() => _SettleUpScreenState();
}

class _SettleUpScreenState extends State<SettleUpScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _members = [];
  String? _fromUser;
  String? _toUser;
  final _amountController = TextEditingController();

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
        _loading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to load members: $e")),
      );
      setState(() => _loading = false);
    }
  }

  Future<void> _onSubmit() async {
    if (_fromUser == null || _toUser == null || _amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    if (_fromUser == _toUser) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("From and To cannot be the same")),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter a valid amount")),
      );
      return;
    }

    try {
      final provider = Provider.of<SettlementProvider>(context, listen: false);
      await provider.createSettlement(
        groupId: widget.groupId,
        fromUserId: _fromUser!,
        toUserId: _toUser!,
        amount: amount,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Settlement recorded successfully ✅")),
        );
        Navigator.pop(context, true); // return true to refresh balances
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to record settlement: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Settle Up - ${widget.groupName}"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _fromUser,
                    decoration: const InputDecoration(
                      labelText: "From (payer)",
                      border: OutlineInputBorder(),
                    ),
                    items: _members.map<DropdownMenuItem<String>>((m) {
                      return DropdownMenuItem<String>(
                        value: m['user_id'] as String,
                        child: Text(m['name'] ?? m['email'] ?? "Unknown"),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _fromUser = v),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _toUser,
                    decoration: const InputDecoration(
                      labelText: "To (receiver)",
                      border: OutlineInputBorder(),
                    ),
                    items: _members.map<DropdownMenuItem<String>>((m) {
                      return DropdownMenuItem<String>(
                        value: m['user_id'] as String,
                        child: Text(m['name'] ?? m['email'] ?? "Unknown"),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => _toUser = v),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Amount",
                      border: OutlineInputBorder(),
                      prefixText: "₹ ",
                    ),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton.icon(
                    onPressed: _onSubmit,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text("Record Settlement"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
