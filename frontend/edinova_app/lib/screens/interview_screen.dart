/// interview_screen.dart
/// ----------------------
/// AI Interview Preparation — displays role-specific technical and HR questions.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';

class InterviewScreen extends StatefulWidget {
  final String defaultRole;

  const InterviewScreen({super.key, required this.defaultRole});

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _roleController;
  List<String> _technical = [];
  List<String> _hr = [];
  bool _isLoading = false;
  String? _error;
  String _currentRole = '';

  final List<String> _roles = [
    'Data Scientist', 'Data Analyst', 'Flutter Developer',
    'Web Developer', 'ML Engineer', 'Backend Developer',
    'DevOps Engineer', 'Cloud Engineer', 'Android Developer',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _roleController = TextEditingController(text: widget.defaultRole);
    if (widget.defaultRole.isNotEmpty) _loadQuestions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    final role = _roleController.text.trim();
    if (role.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await ApiService.getInterviewQuestions(role);
      setState(() {
        _technical = List<String>.from(result['technical_questions'] ?? []);
        _hr = List<String>.from(result['hr_questions'] ?? []);
        _currentRole = result['role'] ?? role;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Interview Preparation'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: [
            Tab(
              icon: const Icon(Icons.code, size: 18),
              text: 'Technical (${_technical.length})',
            ),
            Tab(
              icon: const Icon(Icons.people, size: 18),
              text: 'HR (${_hr.length})',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Role selector
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _roles.contains(_roleController.text)
                        ? _roleController.text
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Select Role',
                      prefixIcon:
                          Icon(Icons.work, color: AppTheme.primary, size: 18),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    dropdownColor: AppTheme.card,
                    style: const TextStyle(
                        color: AppTheme.textPrimary, fontSize: 14),
                    items: _roles
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) _roleController.text = val;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isLoading ? null : _loadQuestions,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.search),
                ),
              ],
            ),
          ),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_error!,
                    style: const TextStyle(color: AppTheme.danger)),
              ),
            ),

          // Role header
          if (_currentRole.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.star, color: AppTheme.warning, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Questions for: $_currentRole',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ),

          // Tab content
          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppTheme.primary))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _QuestionList(
                          questions: _technical,
                          emptyMessage:
                              'Select a role and tap search to load questions.',
                          color: AppTheme.primary),
                      _QuestionList(
                          questions: _hr,
                          emptyMessage: 'HR questions will appear here.',
                          color: AppTheme.secondary),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Question List
// ---------------------------------------------------------------------------
class _QuestionList extends StatelessWidget {
  final List<String> questions;
  final String emptyMessage;
  final Color color;

  const _QuestionList({
    required this.questions,
    required this.emptyMessage,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 15),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: questions.length,
      itemBuilder: (context, index) {
        return _QuestionCard(
          number: index + 1,
          question: questions[index],
          color: color,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Question Card
// ---------------------------------------------------------------------------
class _QuestionCard extends StatefulWidget {
  final int number;
  final String question;
  final Color color;

  const _QuestionCard({
    required this.number,
    required this.question,
    required this.color,
  });

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  bool _copied = false;

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.question));
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2),
        () => mounted ? setState(() => _copied = false) : null);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Number badge
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${widget.number}',
                  style: TextStyle(
                    color: widget.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.question,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                _copied ? Icons.check : Icons.copy,
                size: 18,
                color: _copied ? AppTheme.accent : AppTheme.textSecondary,
              ),
              onPressed: _copyToClipboard,
              tooltip: 'Copy question',
            ),
          ],
        ),
      ),
    );
  }
}
