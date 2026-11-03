import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import 'available_registers_page.dart';
import 'register_studio_page.dart';
import 'summary_reports_page.dart';

/// Compact, task-first menu for three independent register workspaces.
class RegistersPage extends StatelessWidget {
  const RegistersPage({super.key, required this.store});
  final EmrStore store;

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => Scaffold(
      backgroundColor: const Color(0xFFF3F3F5),
      appBar: AppBar(title: const Text('Registers')),
      body: ListView(
        key: const Key('emr_register_hub'),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Choose the workspace for your task.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 18),
                  GsWorkstationGroup(
                    children: [
                      GsWorkstationRow(
                        key: const Key('emr_hub_available'),
                        icon: Icons.menu_book_outlined,
                        label: 'Available Registers',
                        description: 'Enter data and review register entries',
                        value: '${store.registers.length}',
                        onTap: () => _open(
                          context,
                          AvailableRegistersPage(store: store),
                        ),
                      ),
                      GsWorkstationRow(
                        key: const Key('emr_hub_studio'),
                        icon: Icons.tune_rounded,
                        label: 'Register Studio',
                        description: 'Create and configure register fields',
                        onTap: () => _open(
                          context,
                          RegisterStudioPage(store: store),
                        ),
                      ),
                      GsWorkstationRow(
                        key: const Key('emr_hub_summary'),
                        icon: Icons.bar_chart_outlined,
                        label: 'Summary Reports',
                        description: 'Generate analytics from local entries',
                        onTap: () => _open(
                          context,
                          SummaryReportsPage(store: store),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Preview: the current app uses demonstration records and does not yet persist clinical entries safely across browser restarts.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF66666C)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
