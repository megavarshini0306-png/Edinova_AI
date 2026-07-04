/// skill_gap_screen.dart
/// ----------------------
/// Compares user's skills against the requirements of a selected role.
/// Shows owned vs missing skills and gap percentage.

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';
import 'learning_roadmap_screen.dart';

class SkillGapScreen extends StatefulWidget {
  final List<String> skills;
  final String defaultRole;

  const SkillGapScreen({
    super.key,
    required this.skills,
    required this.defaultRole,
  });

  @override
  State<SkillGapScreen> createState() => _SkillGapScreenState();
}

class _SkillGapScreenState extends State<SkillGapScreen> {
  late TextEditingController _roleController;
  Map<String, dynamic>? _result;
  bool _isLoading = false;
  String? _error;

  // List of available roles for the dropdown
  final List<String> _availableRoles = [
    'Data Analyst', 'Data Scientist', 'ML Engineer', 'Web Developer',
    'Flutter Developer', 'Backend Developer', 'DevOps Engineer',
    'Cybersecurity Analyst', 'Cloud Engineer', 'AI Research Scientist',
    'Business Intelligence Developer', 'Database Administrator',
    'React Developer', 'Python Developer', 'Android Developer',
    'iOS Developer', 'Data Engineer', 'NLP Engineer',
    'Computer Vision Engineer', 'Full Stack Developer',
  ];

  @override
  void initState() {
    super.initState();
    _roleController = TextEditingController(text: widget.defaultRole);
    if (widget.defaultRole.isNotEmpty) _analyze();
  }

  @override
  void dispose() {
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final role = _roleController.text.trim();
    if (role.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
    });

    try {
      final data = await ApiService.analyzeSkillGap(widget.skills, role);
      setState(() {
        _result = data;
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
      appBar: AppBar(title: const Text('Skill Gap Analysis')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Select Target Role',
              icon: Icons.analytics_outlined,
            ),
            const SizedBox(height: 16),

            // Role autocomplete dropdown
            DropdownButtonFormField<String>(
              value: _availableRoles.contains(_roleController.text)
                  ? _roleController.text
                  : null,
              decoration: const InputDecoration(
                labelText: 'Target Job Role',
                prefixIcon: Icon(Icons.work_outline, color: AppTheme.primary),
              ),
              dropdownColor: AppTheme.card,
              style: const TextStyle(color: AppTheme.textPrimary),
              items: _availableRoles
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  _roleController.text = val;
                }
              },
            ),

            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _analyze,
                icon: _isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search),
                label: Text(_isLoading ? 'Analysing...' : 'Analyse Gap'),
              ),
            ),

            // Error
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_error!,
                    style: const TextStyle(color: AppTheme.danger)),
              ),
            ],

            // Results
            if (_result != null) ...[
              const SizedBox(height: 28),
              _buildResults(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    final owned = List<String>.from(_result!['owned_skills'] ?? []);
    final missing = List<String>.from(_result!['missing_skills'] ?? []);
    final matchPct = (_result!['match_percentage'] as num?)?.toDouble() ?? 0;
    final gapPct = (_result!['gap_percentage'] as num?)?.toDouble() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Score row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ScoreCircle(
              percent: matchPct / 100,
              label: 'Skills Match',
              radius: 55,
            ),
            ScoreCircle(
              percent: gapPct / 100,
              label: 'Skill Gap',
              radius: 55,
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Owned skills
        SectionHeader(
          title: 'You Already Have (${owned.length})',
          icon: Icons.check_circle_outline,
        ),
        const SizedBox(height: 10),
        owned.isEmpty
            ? const Text('None of the required skills found.',
                style: TextStyle(color: AppTheme.textSecondary))
            : Wrap(
                spacing: 8,
                runSpacing: 6,
                children: owned
                    .map((s) => SkillChip(label: s, color: AppTheme.accent))
                    .toList(),
              ),
        const SizedBox(height: 24),

        // Missing skills
        SectionHeader(
          title: 'Skills to Learn (${missing.length})',
          icon: Icons.warning_amber_outlined,
        ),
        const SizedBox(height: 10),
        missing.isEmpty
            ? const Text('No skill gaps! You are fully qualified.',
                style: TextStyle(color: AppTheme.accent))
            : Wrap(
                spacing: 8,
                runSpacing: 6,
                children: missing
                    .map((s) => SkillChip(label: s, color: AppTheme.danger))
                    .toList(),
              ),
        const SizedBox(height: 24),

        // Navigate to roadmap
        if (missing.isNotEmpty)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      LearningRoadmapScreen(missingSkills: missing),
                ),
              ),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Build Learning Roadmap'),
            ),
          ),
      ],
    );
  }
}
