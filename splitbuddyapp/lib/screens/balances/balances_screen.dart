import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/balance_provider.dart';
import '../../providers/settlement_provider.dart';
import '../groups/settle_up_screen.dart';

class BalancesScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const BalancesScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<BalancesScreen> createState() => _BalancesScreenState();
}

class _BalancesScreenState extends State<BalancesScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBalances();
  }

  Future<void> _loadBalances() async {
    try {
      final provider = Provider.of<BalanceProvider>(context, listen: false);
      await provider.fetchGroupBalances(widget.groupId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load balances: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final balanceProvider = context.watch<BalanceProvider>();
    final settlementProvider = context.watch<SettlementProvider>();
    final balances = balanceProvider.balances;
    final settlements = balanceProvider.settlements;

    return Scaffold(
      appBar: AppBar(
        title: Text("Balances - ${widget.groupName}"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadBalances,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadBalances,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "💰 Member Balances",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ✅ Balances List
                    if (balances.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: Text(
                            "No balances yet!",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: balances.length,
                          itemBuilder: (context, index) {
                            final b = balances[index];
                            final net = (b['net_balance'] ?? 0.0) as num;
                            final isPositive = net > 0;
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isPositive
                                    ? Colors.green.shade100
                                    : Colors.red.shade100,
                                child: Icon(
                                  isPositive
                                      ? Icons.arrow_upward
                                      : Icons.arrow_downward,
                                  color: isPositive
                                      ? Colors.green
                                      : Colors.redAccent,
                                ),
                              ),
                              title: Text(
                                b['name'] ?? "Unknown User",
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                              subtitle: Text(b['email'] ?? ""),
                              trailing: Text(
                                (isPositive ? "+₹" : "-₹") +
                                    net.abs().toStringAsFixed(2),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isPositive
                                      ? Colors.green
                                      : Colors.redAccent,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 24),

                    const Text(
                      "🤝 Suggested Settlements",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // ✅ Suggested Settlements List
                    if (settlements.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Center(
                          child: Text(
                            "All settled up! 🎉",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: settlements.length,
                          itemBuilder: (context, index) {
                            final s = settlements[index];
                            return ListTile(
                              leading: const Icon(Icons.compare_arrows,
                                  color: Colors.deepPurple),
                              title:
                                  Text("${s['from_user']} → ${s['to_user']}"),
                              trailing: Text(
                                "₹${(s['amount'] as num).toStringAsFixed(2)}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),

      // ✅ Floating Settle Up Button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: settlementProvider.isLoading
            ? null
            : () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SettleUpScreen(
                      groupId: widget.groupId,
                      groupName: widget.groupName,
                    ),
                  ),
                );

                // 🔄 Refresh after settlement recorded
                if (result == true && mounted) {
                  await _loadBalances();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Balances refreshed after settlement ✅"),
                    ),
                  );
                }
              },
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        icon: settlementProvider.isLoading
            ? const CircularProgressIndicator(
                color: Colors.white,
              )
            : const Icon(Icons.payments_outlined),
        label: const Text("Settle Up"),
      ),
    );
  }
}
