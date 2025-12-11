import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../groups/create_group_screen.dart';
import '../groups/group_detail_screen.dart';

class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});

  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  bool _showActive = true; // toggle active/inactive groups

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    await Provider.of<GroupProvider>(context, listen: false)
        .fetchGroups(isActive: _showActive);
  }

  @override
  Widget build(BuildContext context) {
    final groupProvider = Provider.of<GroupProvider>(context);
    final groups = groupProvider.groups;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Groups'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_alt),
            onSelected: (value) async {
              setState(() => _showActive = value == 'active');
              await _loadGroups();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'active', child: Text("Active Groups")),
              const PopupMenuItem(
                  value: 'inactive', child: Text("Inactive Groups")),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadGroups,
        child: groupProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : groups.isEmpty
                ? const Center(child: Text("No groups found"))
                : ListView.builder(
                    itemCount: groups.length,
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        elevation: 3,
                        child: ListTile(
                          title: Text(
                            group['name'] ?? 'Unnamed Group',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 16),
                          ),
                          subtitle: Text(
                            group['base_currency'] ?? 'No currency',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GroupDetailsScreen(
                                  groupId: group['id'],
                                  groupName: group['name'],
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
          ).then((_) => _loadGroups());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
