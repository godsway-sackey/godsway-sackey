import 'package:flutter/material.dart';

import '../services/myhealth_service.dart';
import '../theme/gs_brand.dart';
import '../theme/gs_spacing.dart';

/// Offline-first Ideas & Feedback screen.
/// Allows patients and companion app users to submit feature ideas, report issues,
/// or rate healthcare facility interactions without requiring online connectivity.
class MyHealthFeedbackScreen extends StatefulWidget {
  final MyHealthService service;

  const MyHealthFeedbackScreen({super.key, required this.service});

  @override
  State<MyHealthFeedbackScreen> createState() => _MyHealthFeedbackScreenState();
}

class _MyHealthFeedbackScreenState extends State<MyHealthFeedbackScreen> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  String _category = 'Suggestion';
  int _rating = 5;

  final List<Map<String, dynamic>> _savedFeedback = [];

  static const List<String> _categories = [
    'Suggestion',
    'Bug / Issue',
    'Facility Experience',
    'Feature Idea',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadFeedback();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _loadFeedback() {
    // Load feedback from diary/observations with category 'user_feedback'
    final entries = widget.service.getDiaryEntries().where((e) => e.category == 'user_feedback').toList();
    setState(() {
      _savedFeedback.clear();
      for (final e in entries) {
        _savedFeedback.add({
          'id': e.id.value,
          'title': e.notes,
          'category': e.extraDetails['category'] ?? 'Feedback',
          'rating': e.extraDetails['rating'] ?? 5,
          'details': e.extraDetails['message'] ?? '',
          'date': e.timestamp,
        });
      }
    });
  }

  void _submitFeedback() {
    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a brief subject.')),
      );
      return;
    }

    widget.service.addCategorizedDiaryEntry(
      category: 'user_feedback',
      mood: 'Feedback',
      notes: title,
      extraDetails: {
        'category': _category,
        'message': message,
        'rating': _rating,
        'submittedAt': DateTime.now().toUtc().toIso8601String(),
      },
    );

    _titleController.clear();
    _messageController.clear();
    _loadFeedback();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Thank you! Your feedback has been recorded locally.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.gsBrand;

    return Scaffold(
      backgroundColor: brand.background,
      appBar: AppBar(
        title: const Text('Ideas & Feedback'),
        backgroundColor: brand.background,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(GSSpacing.phonePagePadding),
        children: [
          Text(
            'We value your feedback',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: brand.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Share suggestions for myHealth, report issues, or rate your healthcare facility exchange.',
            style: TextStyle(color: brand.muted, fontSize: 14),
          ),
          const SizedBox(height: 16),

          // Offline Notice
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: brand.accentGlow,
              border: Border.all(color: brand.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.offline_bolt_outlined, color: brand.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Offline-First: Feedback is securely stored in your personal encrypted vault. You can review past submissions anytime.',
                    style: TextStyle(fontSize: 12.5, color: brand.text, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Form Card
          Card(
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Submit Feedback or Idea',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),

                  // Category Selector
                  const Text('Category', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: _categories.map((cat) {
                      final isSel = _category == cat;
                      return ChoiceChip(
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                        selected: isSel,
                        label: Text(cat, style: const TextStyle(fontSize: 12)),
                        onSelected: (val) {
                          if (val) setState(() => _category = cat);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Rating Selector
                  const Text('Rating', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(5, (index) {
                      final starValue = index + 1;
                      return IconButton(
                        icon: Icon(
                          starValue <= _rating ? Icons.star : Icons.star_border,
                          color: Colors.amber.shade700,
                          size: 28,
                        ),
                        onPressed: () => setState(() => _rating = starValue),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),

                  // Title / Subject
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Subject / Title *',
                      hintText: 'e.g. Add blood pressure reminder, issue scanning QR...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Message / Details
                  TextField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Details / Description',
                      hintText: 'Describe what you would like to see improved or what happened...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.zero),
                    ),
                  ),
                  const SizedBox(height: 16),

                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: _submitFeedback,
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: const Text('Save Feedback Offline'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Saved Submissions
          Text(
            'Your Past Feedback (${_savedFeedback.length})',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),

          if (_savedFeedback.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text('No previous submissions.', style: TextStyle(color: brand.muted)),
              ),
            )
          else
            for (final item in _savedFeedback)
              Card(
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${item['category']} • Rating: ${item['rating']}/5\n${item['details']}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  isThreeLine: (item['details'] as String).isNotEmpty,
                ),
              ),
        ],
      ),
    );
  }
}
