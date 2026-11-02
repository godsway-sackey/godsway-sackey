import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';
import 'role_form_page.dart';

class GsRolesManagementView extends StatelessWidget {
  const GsRolesManagementView({
    super.key,
    required this.authService,
    this.availableModules = const {
      'attendance': 'Attendance',
      'people': 'People (Members & Visitors)',
      'finance': 'Finance & Cashbook',
      'settings': 'Settings & Administration',
    },
  });

  final GsAuthService authService;
  final Map<String, String> availableModules;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authService,
      builder: (context, _) {
        final roles = authService.roles;
        return Scaffold(
          appBar: AppBar(title: const Text('Role & Module Permissions')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showRoleDialog(context),
            backgroundColor: GsColors.teal,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_moderator),
            label: const Text('Create Role', style: TextStyle(fontWeight: FontWeight.w700)),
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
                          'Roles (${roles.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: GsColors.ink,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _showRoleDialog(context),
                          icon: const Icon(Icons.add_moderator, size: 18),
                          label: const Text('Create Role'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Define roles and select which application modules users in each role are permitted to view and manage.',
                      style: TextStyle(fontSize: 14, color: GsColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...roles.map((role) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: GsPanel(
                    padding: const EdgeInsets.all(16),
                    child: InkWell(
                      onTap: role.isSystem ? null : () => _showRoleDialog(context, role),
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                role.isSystem ? Icons.lock : Icons.shield_outlined,
                                size: 20,
                                color: role.isSystem ? GsColors.muted : GsColors.teal,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  role.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: GsColors.ink,
                                  ),
                                ),
                              ),
                              if (role.isSystem)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: const Text(
                                    'Built-in System Role',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: GsColors.muted),
                                  ),
                                )
                              else ...[
                                IconButton(
                                  tooltip: 'Edit Role',
                                  icon: const Icon(Icons.edit_outlined, size: 20, color: GsColors.teal),
                                  onPressed: () => _showRoleDialog(context, role),
                                ),
                                IconButton(
                                  tooltip: 'Delete Role',
                                  icon: const Icon(Icons.delete_outline, size: 20, color: GsColors.navActiveRed),
                                  onPressed: () => _confirmDeleteRole(context, role),
                                ),
                              ],
                            ],
                          ),
                          if (role.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(role.description, style: const TextStyle(fontSize: 13, color: GsColors.muted)),
                          ],
                          const SizedBox(height: 12),
                          const Text(
                            'Permitted Modules:',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: GsColors.ink),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: (role.modules.contains('*') || role.modules.contains('all'))
                                ? [
                                    const Chip(
                                      label: Text('All Modules (*)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                      backgroundColor: GsColors.softTeal,
                                      side: BorderSide(color: Color(0xFFB5E8DF)),
                                      padding: EdgeInsets.zero,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    )
                                  ]
                                : role.modules.map((m) {
                                    final label = availableModules[m] ?? m;
                                    return Chip(
                                      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                      backgroundColor: GsColors.softTeal,
                                      side: const BorderSide(color: Color(0xFFB5E8DF)),
                                      padding: EdgeInsets.zero,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    );
                                  }).toList(),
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

  void _showRoleDialog(BuildContext context, [GsRole? existing]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GsRoleFormPage(
          authService: authService,
          availableModules: availableModules,
          existing: existing,
        ),
      ),
    );
  }

  void _confirmDeleteRole(BuildContext context, GsRole role) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Role?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to delete role "${role.name}"? Users assigned to this role must be reassigned first.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GsColors.navActiveRed),
            onPressed: () {
              try {
                authService.deleteRole(role.id);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: GsColors.teal,
                    content: Text('Role "${role.name}" deleted.'),
                  ),
                );
              } catch (e) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: GsColors.navActiveRed,
                    content: Text(e.toString().replaceAll('StateError: ', '').replaceAll('Exception: ', '')),
                  ),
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
typedef SoosRolesManagementView = GsRolesManagementView;


// Backward compatibility aliases
