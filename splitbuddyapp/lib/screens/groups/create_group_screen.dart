import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/group_provider.dart';
import '../../services/api_service.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _currencyController = TextEditingController(text: "INR");
  final List<TextEditingController> _memberControllers = [];
  final List<bool> _isValidMember = [];

  Future<bool> checkUserExists(String email) async {
    try {
      final res = await ApiService.dio.get('/users/exists', queryParameters: {"email": email});
      return res.data["exists"] == true;
    } catch (_) {
      return false;
    }
  }

  void addMemberField() {
    setState(() {
      _memberControllers.add(TextEditingController());
      _isValidMember.add(false);
    });
  }

  void removeMemberField(int index) {
    setState(() {
      _memberControllers.removeAt(index);
      _isValidMember.removeAt(index);
    });
  }

  Future<void> createGroup() async {
    if (!_formKey.currentState!.validate()) return;

    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    final members = _memberControllers
        .map((controller) => {"email": controller.text.trim()})
        .where((m) => m["email"]!.isNotEmpty)
        .toList();

    await groupProvider.createGroup({
      "name": _nameController.text.trim(),
      "base_currency": _currencyController.text.trim(),
      "members": members,
    });

    if (mounted) Navigator.pop(context, true);
  }

  @override
  void initState() {
    super.initState();
    addMemberField(); // at least one field
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Group")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Group Name"),
                validator: (v) => v!.isEmpty ? "Enter group name" : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _currencyController,
                decoration: const InputDecoration(labelText: "Currency (e.g., INR)"),
              ),
              const Divider(height: 30),
              const Text("Add Members", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ..._memberControllers.asMap().entries.map((entry) {
                final index = entry.key;
                final controller = entry.value;
                return Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: controller,
                        decoration: InputDecoration(
                          labelText: "Member Email",
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.check_circle_outline),
                            onPressed: () async {
                              final exists = await checkUserExists(controller.text.trim());
                              setState(() => _isValidMember[index] = exists);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(exists
                                      ? "✅ User exists"
                                      : "❌ No user with this email"),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                      onPressed: () => removeMemberField(index),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: addMemberField,
                icon: const Icon(Icons.add),
                label: const Text("Add Another Member"),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: createGroup,
                child: const Text("Create Group"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
