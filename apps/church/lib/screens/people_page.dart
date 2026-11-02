import 'package:flutter/material.dart';
import 'package:gs_admin/gs_admin.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';
import '../data/church_demo_store.dart';

class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  bool showVisitors = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.store.canAccessModule('people')) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          GsSectionTitle('People'),
          SizedBox(height: 12),
          GsPanel(
            child: Text(
              'Access restricted: your current staff role is not authorized to view or modify the congregation member and visitor directory.',
              style: TextStyle(fontSize: 16, color: GsColors.muted),
            ),
          ),
        ],
      );
    }
    return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const GsSectionTitle('People'),
          const Text('Members and visitors directory with contact and address details.',
              style: TextStyle(color: GsColors.muted, fontSize: 16)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _segment('Members (${widget.store.members.length})', !showVisitors, () => setState(() => showVisitors = false))),
            const SizedBox(width: 10),
            Expanded(child: _segment('Visitors (${widget.store.visitors.length})', showVisitors, () => setState(() => showVisitors = true))),
          ]),
          const SizedBox(height: 18),
          GsLargeAction(
            label: showVisitors ? 'Register visitor' : 'Add member',
            icon: showVisitors ? Icons.person_add_alt_1 : Icons.person_add,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => showVisitors
                  ? VisitorFormPage(store: widget.store)
                  : MemberFormPage(store: widget.store),
            )),
          ),
          const SizedBox(height: 18),
          if (showVisitors) ...[
            Text('Visitors (${widget.store.visitors.length})', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (widget.store.visitors.isEmpty)
              const GsPanel(child: Text('No visitors recorded yet.', style: TextStyle(fontSize: 16)))
            else
              for (final visitor in widget.store.visitors) ...[
                GsPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(visitor.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: GsColors.ink)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: GsColors.softPurple,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('Visitor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GsColors.purple)),
                          ),
                        ],
                      ),
                      if (visitor.phone.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.phone_outlined, size: 16, color: GsColors.muted),
                          const SizedBox(width: 6),
                          Text(visitor.phone, style: const TextStyle(fontSize: 14, color: GsColors.ink)),
                        ]),
                      ],
                      if (visitor.address.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: GsColors.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(visitor.address, style: const TextStyle(fontSize: 14, color: GsColors.muted)),
                          ),
                        ]),
                      ],
                      const SizedBox(height: 6),
                      Text('Follow-up permission: ${_permission(visitor.permission)}',
                          style: const TextStyle(fontSize: 13, color: GsColors.muted)),
                      if (visitor.convertedMemberId != null)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('✓ Converted to member', style: TextStyle(color: GsColors.emerald, fontSize: 14, fontWeight: FontWeight.w600)),
                        )
                      else ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () {
                            widget.store.convertVisitor(visitor.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Visitor converted to member. Original visit record preserved.')),
                            );
                          },
                          icon: const Icon(Icons.how_to_reg, size: 20),
                          label: const Text('Convert to member'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ] else ...[
            Text('Members (${widget.store.members.length})', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (widget.store.members.isEmpty)
              const GsPanel(child: Text('No members added yet.', style: TextStyle(fontSize: 16)))
            else
              for (final member in widget.store.members) ...[
                GsPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(member.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: GsColors.ink)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('Member', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: GsColors.blue)),
                          ),
                        ],
                      ),
                      if (member.phone.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.phone_outlined, size: 16, color: GsColors.muted),
                          const SizedBox(width: 6),
                          Text(member.phone, style: const TextStyle(fontSize: 14, color: GsColors.ink)),
                        ]),
                      ],
                      if (member.address.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          const Icon(Icons.location_on_outlined, size: 16, color: GsColors.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(member.address, style: const TextStyle(fontSize: 14, color: GsColors.muted)),
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ],
      );
  }

  Widget _segment(String label, bool active, VoidCallback onTap) => SizedBox(
        height: 52,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: active ? GsColors.purple : Colors.white,
            foregroundColor: active ? Colors.white : GsColors.ink,
            side: BorderSide(color: active ? GsColors.purple : GsColors.line),
          ),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      );

  String _permission(FollowUpPermission p) {
    switch (p) {
      case FollowUpPermission.yes:
        return 'Yes — permission granted';
      case FollowUpPermission.no:
        return 'No — do not contact';
      case FollowUpPermission.notAsked:
        return 'Not asked';
    }
  }
}

class MemberFormPage extends StatefulWidget {
  const MemberFormPage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<MemberFormPage> createState() => _MemberFormPageState();
}

class _MemberFormPageState extends State<MemberFormPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add Member')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name *'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter a name' : null,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                inputFormatters: const [GhanaPhoneFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Phone (10 digits, e.g. 024 478 9900)',
                  hintText: '024 478 9900',
                ),
                validator: (v) => validateGhanaPhone(v, required: false),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: address,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Residential Address / Locality',
                  hintText: 'e.g. Accra Central / GA-183-9022',
                ),
              ),
              const SizedBox(height: 28),
              GsLargeAction(
                label: 'Save member',
                icon: Icons.check_circle_outline,
                onPressed: () {
                  if (!(form.currentState?.validate() ?? false)) return;
                  widget.store.addMember(
                    name: name.text,
                    phone: phone.text,
                    address: address.text,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}

class VisitorFormPage extends StatefulWidget {
  const VisitorFormPage({super.key, required this.store});
  final ChurchDemoStore store;

  @override
  State<VisitorFormPage> createState() => _VisitorFormPageState();
}

class _VisitorFormPageState extends State<VisitorFormPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  FollowUpPermission permission = FollowUpPermission.notAsked;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Register Visitor')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Visitor name *'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter a name' : null,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                inputFormatters: const [GhanaPhoneFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Phone (10 digits, e.g. 024 478 9900)',
                  hintText: '024 478 9900',
                ),
                validator: (v) => validateGhanaPhone(v, required: false),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: address,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Residential Address / Locality',
                  hintText: 'e.g. Osu / GPS Address',
                ),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<FollowUpPermission>(
                initialValue: permission,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Can the church contact this visitor?'),
                items: const [
                  DropdownMenuItem(value: FollowUpPermission.notAsked, child: Text('Not asked')),
                  DropdownMenuItem(value: FollowUpPermission.yes, child: Text('Yes — permission given')),
                  DropdownMenuItem(value: FollowUpPermission.no, child: Text('No — do not contact')),
                ],
                onChanged: (v) => setState(() => permission = v ?? FollowUpPermission.notAsked),
              ),
              const SizedBox(height: 28),
              GsLargeAction(
                label: 'Save visitor',
                icon: Icons.check_circle_outline,
                onPressed: () {
                  if (!(form.currentState?.validate() ?? false)) return;
                  widget.store.addVisitor(
                    name: name.text,
                    phone: phone.text,
                    address: address.text,
                    permission: permission,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      );
}
