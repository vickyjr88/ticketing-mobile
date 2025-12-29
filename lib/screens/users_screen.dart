import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../models/user.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  String? _roleFilter;
  bool? _activeFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  Future<void> _loadUsers() async {
    await context.read<AdminService>().fetchUsers(
          role: _roleFilter,
          isActive: _activeFilter,
        );
  }

  @override
  Widget build(BuildContext context) {
    final adminService = context.watch<AdminService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Users'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                if (value.startsWith('role_')) {
                  _roleFilter = value == 'role_all' ? null : value.substring(5).toUpperCase();
                } else if (value == 'active_all') {
                  _activeFilter = null;
                } else if (value == 'active_true') {
                  _activeFilter = true;
                } else if (value == 'active_false') {
                  _activeFilter = false;
                }
              });
              _loadUsers();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'role_all', child: Text('All Roles')),
              const PopupMenuItem(value: 'role_admin', child: Text('Admins')),
              const PopupMenuItem(value: 'role_scanner', child: Text('Scanners')),
              const PopupMenuItem(value: 'role_user', child: Text('Users')),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'active_all', child: Text('All Status')),
              const PopupMenuItem(value: 'active_true', child: Text('Active')),
              const PopupMenuItem(value: 'active_false', child: Text('Inactive')),
            ],
          ),
        ],
      ),
      body: adminService.isLoading
          ? const Center(child: CircularProgressIndicator())
          : adminService.users.isEmpty
              ? const Center(child: Text('No users found'))
              : RefreshIndicator(
                  onRefresh: _loadUsers,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: adminService.users.length,
                    itemBuilder: (context, index) {
                      final user = adminService.users[index];
                      return _buildUserCard(context, user);
                    },
                  ),
                ),
    );
  }

  Widget _buildUserCard(BuildContext context, User user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(
            user.firstName[0].toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          user.fullName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildRoleChip(user.role),
                const SizedBox(width: 8),
                _buildStatusChip(user.isActive),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            if (value == 'toggle_status') {
              final success = await context
                  .read<AdminService>()
                  .updateUserStatus(user.id, !user.isActive);
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('User status updated')),
                );
                _loadUsers();
              }
            } else if (value.startsWith('role_')) {
              final newRole = value.substring(5).toUpperCase();
              final success = await context
                  .read<AdminService>()
                  .updateUserRole(user.id, newRole);
              if (success && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('User role updated')),
                );
                _loadUsers();
              }
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'toggle_status',
              child: Text(user.isActive ? 'Deactivate' : 'Activate'),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(value: 'role_admin', child: Text('Make Admin')),
            const PopupMenuItem(value: 'role_scanner', child: Text('Make Scanner')),
            const PopupMenuItem(value: 'role_user', child: Text('Make User')),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _buildRoleChip(String role) {
    Color color;
    switch (role) {
      case 'ADMIN':
        color = Colors.red;
        break;
      case 'SCANNER':
        color = Colors.blue;
        break;
      default:
        color = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        role,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildStatusChip(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          color: isActive ? Colors.green : Colors.grey,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}
