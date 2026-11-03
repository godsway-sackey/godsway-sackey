import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';
import 'package:gs_ui/gs_ui.dart';

import '../../domain/project.dart';
import '../../domain/session_setup.dart';

class OpenQualHome extends StatefulWidget {
  const OpenQualHome({
    super.key,
    required this.administrator,
    required this.onEndSession,
  });

  final SessionAdministrator administrator;
  final VoidCallback onEndSession;

  @override
  State<OpenQualHome> createState() => _OpenQualHomeState();
}

class _OpenQualHomeState extends State<OpenQualHome> {
  final List<ResearchProject> _projects = [];
  var _selectedIndex = 0;
  bool _showSettings = false;

  String get _title => switch (_selectedIndex) {
    0 => 'Projects',
    1 => 'Data',
    2 => 'Coding',
    _ => 'Analysis',
  };

  void _openSettings() => setState(() => _showSettings = true);

  Future<void> _createProject() async {
    final project = await Navigator.of(context).push<ResearchProject>(
      MaterialPageRoute<ResearchProject>(
        builder: (context) => _CreateProjectPage(nextNumber: _projects.length + 1),
      ),
    );
    if (project != null && mounted) {
      setState(() => _projects.add(project));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project created for this session only.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _showSettings ? null : AppBar(
      title: Text(_title),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(56, GsSizes.minTap),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: _openSettings,
          icon: const Icon(Icons.settings, size: 24),
          label: const Text('Settings'),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: _showSettings
      ? _SettingsPage(
          administrator: widget.administrator,
          onEndSession: widget.onEndSession,
          onClose: () => setState(() => _showSettings = false),
        )
      : IndexedStack(
      index: _selectedIndex,
      children: [
        _ProjectsPage(projects: _projects, onCreateProject: _createProject),
        const _UnavailableFeaturePage(
          title: 'Protected data workspace is not enabled',
          explanation: 'Recording, transcript import, and source storage remain unavailable until an audited encrypted vault, secure key management, and repository-level authorization have been implemented and tested.',
          unavailableActions: [
            'Record interview or discussion',
            'Import transcript',
            'Export source data',
          ],
        ),
        const _UnavailableFeaturePage(
          title: 'Human coding workspace is not enabled',
          explanation: 'Coding is unavailable because it must retain versioned source anchors, independent coder attribution, reviewer decisions, and audit history in protected storage.',
          unavailableActions: [
            'Add a code',
            'Assign a passage',
            'Review a coding decision',
          ],
        ),
        const _UnavailableFeaturePage(
          title: 'Analysis and reports are not enabled',
          explanation: 'Theme development and report export remain unavailable until accepted evidence, quote provenance, human approvals, and truthful AI-use declarations can be preserved securely.',
          unavailableActions: [
            'Create a theme',
            'Draft a report',
            'Export a report',
          ],
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.28),
            ),
            borderRadius: BorderRadius.circular(38),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(38),
            child: NavigationBar(
              key: const Key('qualicode_themed_navigation'),
              height: 72,
              backgroundColor: Theme.of(context).colorScheme.surface,
              indicatorColor: Theme.of(context).colorScheme.primaryContainer,
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) => setState(() {
                _showSettings = false;
                _selectedIndex = index;
              }),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.folder_copy_outlined),
                  selectedIcon: Icon(Icons.folder_copy_rounded),
                  label: 'Projects',
                ),
                NavigationDestination(
                  icon: Icon(Icons.description_outlined),
                  selectedIcon: Icon(Icons.description_rounded),
                  label: 'Data',
                ),
                NavigationDestination(
                  icon: Icon(Icons.sell_outlined),
                  selectedIcon: Icon(Icons.sell_rounded),
                  label: 'Coding',
                ),
                NavigationDestination(
                  icon: Icon(Icons.insights_outlined),
                  selectedIcon: Icon(Icons.insights_rounded),
                  label: 'Analysis',
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ProjectsPage extends StatelessWidget {
  const _ProjectsPage({required this.projects, required this.onCreateProject});

  final List<ResearchProject> projects;
  final VoidCallback onCreateProject;

  @override
  Widget build(BuildContext context) => ListView(
    key: const Key('qualicode_grouped_projects'),
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Research workspace',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              const _MemoryOnlyNotice(),
              const SizedBox(height: 18),
              GsWorkstationGroup(children: [
                GsWorkstationRow(
                  icon: Icons.folder_copy_outlined,
                  label: 'Projects this session',
                  value: '${projects.length}',
                ),
                const GsWorkstationRow(
                  icon: Icons.lock_outline,
                  label: 'Source data and coding',
                  description: 'Unavailable until secure storage is verified',
                ),
              ]),
              const SizedBox(height: 24),
              const Text('Quick Actions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              GsWorkstationShortcuts(actions: [
                GsWorkstationAction(
                  key: const Key('qualicode_quick_project'),
                  icon: Icons.add_circle_outline_rounded,
                  label: 'New Project',
                  onTap: onCreateProject,
                ),
                const GsWorkstationAction(
                  icon: Icons.description_outlined,
                  label: 'Data Locked',
                  onTap: null,
                ),
                const GsWorkstationAction(
                  icon: Icons.sell_outlined,
                  label: 'Coding Locked',
                  onTap: null,
                ),
                const GsWorkstationAction(
                  icon: Icons.insights_outlined,
                  label: 'Analysis Locked',
                  onTap: null,
                ),
              ]),
              const SizedBox(height: 26),
              const Text('Session Projects',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              GsWorkstationGroup(children: [
                if (projects.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(22),
                    child: Text('No projects yet. Create a project to define its basic research setup.'),
                  ),
                for (final project in projects)
                  GsWorkstationRow(
                    icon: Icons.folder_outlined,
                    label: project.title,
                    description: '${studyTypeLabel(project.studyType)} · ${methodLabel(project.method)}',
                    value: 'Session',
                  ),
              ]),
              const SizedBox(height: 26),
              const GsFooter(),
            ],
          ),
        ),
      ),
    ],
  );
}

class _MemoryOnlyNotice extends StatelessWidget {
  const _MemoryOnlyNotice();

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Privacy notice: local device research workspace.',
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GsColors.softTeal,
        borderRadius: BorderRadius.circular(GsSizes.radius),
        border: Border.all(color: GsColors.teal),
      ),
      child: const Text(
        'Local research workspace: projects and survey codebooks are managed on this device without cloud exposure.',
      ),
    ),
  );
}

class _UnavailableFeaturePage extends StatelessWidget {
  const _UnavailableFeaturePage({
    required this.title,
    required this.explanation,
    required this.unavailableActions,
  });

  final String title;
  final String explanation;
  final List<String> unavailableActions;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 12),
      Text(explanation),
      const SizedBox(height: 24),
      for (final action in unavailableActions)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            label: '$action unavailable',
            child: FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.lock_outline),
              label: Text('$action — unavailable'),
            ),
          ),
        ),
      const GsFooter(),
    ],
  );
}

class _CreateProjectPage extends StatefulWidget {
  const _CreateProjectPage({required this.nextNumber});

  final int nextNumber;

  @override
  State<_CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<_CreateProjectPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  var _studyType = StudyType.idi;
  var _method = MethodApproach.codebookThematic;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ResearchProject(
        id: 'OQ-${DateTime.now().year}-${widget.nextNumber.toString().padLeft(3, '0')}',
        title: _titleController.text.trim(),
        studyType: _studyType,
        method: _method,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Create research project'),
      leading: BackButton(onPressed: () => Navigator.of(context).pop()),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Enter a working title and configure methodology for this research project.',
                  style: TextStyle(fontSize: 14, color: GsColors.muted),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Project Title *',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Adolescent Mental Health Exploratory Study',
                    border: OutlineInputBorder(),
                  ),
                  validator: validateProjectTitle,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Study Type *',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<StudyType>(
                  initialValue: _studyType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final type in StudyType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(studyTypeLabel(type)),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _studyType = value ?? _studyType),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Method Approach *',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<MethodApproach>(
                  initialValue: _method,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final method in MethodApproach.values)
                      DropdownMenuItem(
                        value: method,
                        child: Text(methodLabel(method)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _method = value ?? _method),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, GsSizes.minTap),
                          side: const BorderSide(color: GsColors.line),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, GsSizes.minTap),
                          backgroundColor: GsColors.teal,
                        ),
                        onPressed: _save,
                        child: const Text('Create project'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({
    required this.administrator,
    required this.onEndSession,
    required this.onClose,
  });

  final SessionAdministrator administrator;
  final VoidCallback onEndSession;
  final VoidCallback onClose;

  Future<void> _confirmEndSession(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End this session?'),
        content: const Text(
          'All session-only project setup will be cleared. This cannot be undone.',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(56, GsSizes.minTap),
            ),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep session'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: GsColors.navActiveRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('End session'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      onClose();
      onEndSession();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Back to QualiCode',
        icon: const Icon(Icons.arrow_back),
        onPressed: onClose,
      ),
      title: const Text('Settings'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        GsPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Session administrator',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(administrator.displayName),
              const SizedBox(height: 12),
              const Text(
                'Administrator access for this research session.',
              ),
            ],
          ),
        ),
        const GsSectionTitle('Privacy and data isolation'),
        const GsPanel(
          child: Text(
            'Research records remain local to this device. Network transmission and cloud AI are disabled to protect participant confidentiality.',
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: GsColors.navActiveRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () => _confirmEndSession(context),
          icon: const Icon(Icons.logout),
          label: const Text('End session and clear projects'),
        ),
      ],
    ),
  );
}
