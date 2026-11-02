import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import 'user_form_page.dart';

class GsUsersManagementView extends StatelessWidget {
  const GsUsersManagementView({super.key, required this.authService});
  final GsAuthService authService;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authService,
      builder: (context, _) {
        final users = authService.users;
        return Scaffold(
          appBar: AppBar(title: const Text('User Management')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddUserDialog(context),
            backgroundColor: GsColors.teal,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add User', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              GsPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Users (${users.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: GsColors.ink,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _showAddUserDialog(context),
                          icon: const Icon(Icons.person_add_alt_1, size: 18),
                          label: const Text('Add User'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Manage staff and volunteer accounts. Each user receives a 6-digit PIN and role-based permissions to access specific modules.',
                      style: TextStyle(fontSize: 14, color: GsColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (users.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No users defined yet.', style: TextStyle(color: GsColors.muted)),
                  ),
                )
              else
                ...users.map((user) {
                  final role = authService.getRole(user.roleId);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: GsPanel(
                      padding: const EdgeInsets.all(14),
                      child: InkWell(
                        onTap: () => _showEditUserDialog(context, user),
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: user.isActive ? GsColors.softTeal : Colors.grey.shade200,
                              foregroundColor: user.isActive ? GsColors.teal : Colors.grey.shade600,
                              child: Icon(user.roleId == GsRole.admin.id ? Icons.shield : Icons.person),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          user.name,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: GsColors.ink,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: user.isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(
                                            color: user.isActive ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA),
                                          ),
                                        ),
                                        child: Text(
                                          user.isActive ? 'Active' : 'Disabled',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: user.isActive ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${role?.name ?? 'Unknown role'} • Phone: ${user.phone.isEmpty ? "None" : user.phone}',
                                    style: const TextStyle(fontSize: 13, color: GsColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20, color: GsColors.teal),
                              tooltip: 'Edit User',
                              onPressed: () => _showEditUserDialog(context, user),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, size: 20, color: GsColors.ink),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showEditUserDialog(context, user);
                                } else if (value == 'reset_pin') {
                                  _showResetPinDialog(context, user);
                                } else if (value == 'toggle') {
                                  try {
                                    authService.toggleUserStatus(user.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: GsColors.teal,
                                        content: Text(
                                          user.isActive ? '${user.name} disabled' : '${user.name} activated',
                                        ),
                                      ),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: GsColors.navActiveRed,
                                        content: Text(e.toString()),
                                      ),
                                    );
                                  }
                                } else if (value == 'delete') {
                                  _confirmDelete(context, user);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined, size: 18, color: GsColors.teal),
                                      SizedBox(width: 8),
                                      Text('Edit Details'),
                                    ],
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'reset_pin',
                                  child: Row(
                                    children: [
                                      Icon(Icons.password_outlined, size: 18, color: GsColors.blue),
                                      SizedBox(width: 8),
                                      Text('Reset 6-digit PIN'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'toggle',
                                  child: Row(
                                    children: [
                                      Icon(
                                        user.isActive ? Icons.block_outlined : Icons.check_circle_outline,
                                        size: 18,
                                        color: user.isActive ? Colors.orange : GsColors.emerald,
                                      ),
                                      SizedBox(width: 8),
                                      Text(user.isActive ? 'Deactivate' : 'Activate'),
                                    ],
                                  ),
                                ),
                                if (!(user.roleId == GsRole.admin.id &&
                                    users.where((u) => u.roleId == GsRole.admin.id).length <= 1))
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_outline, size: 18, color: GsColors.navActiveRed),
                                        SizedBox(width: 8),
                                        Text('Delete user', style: TextStyle(color: GsColors.navActiveRed)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  void _showAddUserDialog(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GsUserFormPage(authService: authService),
      ),
    );
  }

  void _showEditUserDialog(BuildContext context, GsUser user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GsUserFormPage(authService: authService, user: user),
      ),
    );
  }

  void _showResetPinDialog(BuildContext context, GsUser user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GsResetPinPage(authService: authService, user: user),
      ),
    );
  }

  void _confirmDelete(BuildContext context, GsUser user) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete User?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to delete "${user.name}"? This staff account will be permanently removed and cannot access the app.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GsColors.navActiveRed),
            onPressed: () {
              try {
                authService.deleteUser(user.id);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: GsColors.teal,
                    content: Text('User "${user.name}" deleted.'),
                  ),
                );
              } catch (e) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(backgroundColor: GsColors.navActiveRed, content: Text('Error: $e')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}


// Backward compatibility aliases
typedef SoosUsersManagementView = GsUsersManagementView;


// Backward compatibility aliases
