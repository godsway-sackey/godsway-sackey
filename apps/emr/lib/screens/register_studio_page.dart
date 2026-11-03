import 'package:flutter/material.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/emr_store.dart';
import '../data/models.dart';
import '../data/models.dart';
import 'register_builder_page.dart';

/// Register Studio is for schema design, not entering clinical records.
class RegisterStudioPage extends StatelessWidget {
  const RegisterStudioPage({super.key, required this.store});
  final EmrStore store;

  bool get _canDesign => store.activeRole == UserRole.admin;

  void _edit(BuildContext context, [RegisterDef? register]) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => RegisterBuilderPage(store: store, initialRegister: register),
    ));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => Scaffold(
      backgroundColor: const Color(0xFFF3F3F5),
      appBar: AppBar(title: const Text('Register Studio')),
      body: ListView(
        key: const Key('emr_register_studio'),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Create and manage register structures and fields. Data entry happens in Available Registers. Schema changes require the Administrator role.'),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('emr_studio_create_register'),
                  onPressed: _canDesign ? () => _edit(context) : null,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create Register'),
                ),
              ),
              const SizedBox(height: 20),
              Text('${store.registers.length} configured registers',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              GsWorkstationGroup(children: [
                if (store.registers.isEmpty)
                  const Padding(padding: EdgeInsets.all(24),
                    child: Text('No registers yet. Create one to begin.')),
                for (final register in store.registers)
                  GsWorkstationRow(
                    icon: Icons.tune_rounded,
                    label: register.name,
                    description: '${register.programTag} · ${register.fields.length} fields · Version ${register.version}',
                    value: _canDesign ? 'Edit' : 'View only',
                    onTap: _canDesign ? () => _edit(context, register) : null,
                  ),
              ]),
            ]),
          )),
        ],
      ),
    ),
  );
}
