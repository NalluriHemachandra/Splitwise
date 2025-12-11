import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/activity_provider.dart';

class ActivityTab extends StatefulWidget {
  final String groupId;
  const ActivityTab({super.key, required this.groupId});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    await Provider.of<ActivityProvider>(context, listen: false)
        .fetchGroupActivity(widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final activityProvider = Provider.of<ActivityProvider>(context);
    final activities = activityProvider.activities;

    return Scaffold(
      body: activities.isEmpty
          ? const Center(child: Text("No activity yet"))
          : ListView.builder(
              itemCount: activities.length,
              itemBuilder: (context, index) {
                final a = activities[index];
                return ListTile(
                  leading: Icon(_getIcon(a['type']), color: Colors.deepPurple),
                  title: Text(a['message']),
                  subtitle: Text(a['created_at']),
                );
              },
            ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case "expense":
        return Icons.receipt_long_outlined;
      case "settlement":
        return Icons.compare_arrows_rounded;
      case "member_added":
        return Icons.person_add_alt_1;
      case "group_update":
        return Icons.edit;
      default:
        return Icons.info_outline;
    }
  }
}
