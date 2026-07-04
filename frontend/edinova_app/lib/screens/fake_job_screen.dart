/// fake_job_screen.dart
/// ---------------------
/// Detects suspicious/fake job postings by analysing description text.

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';

class FakeJobScreen extends StatefulWidget {
  const FakeJobScreen({super.key});

  @override
  State<FakeJobScreen> createState() => _FakeJobScreenState();
}

class _FakeJobScreenState extends State<FakeJobScreen> {
  final _controller = TextEditingController();
  Map<String, dynamic>? _result;
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _analyse() async {
    final text = _controller.text.trim();
    if (text.length < 20) {
      setState(
          () => _error = 'Please enter a more detailed job description (at least 20 characters).');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await ApiService.detectFakeJob(text);
      setState(() {
        _result = result;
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
      appBar: AppBar(title: const Text('Fake Job Detector')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppTheme.warning.withOpacity(0.3)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.info_outline, color: AppTheme.warning, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Paste a job description below. Our AI will scan for suspicious patterns and red flags.',
                      style:
                          TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const SectionHeader(
              title: 'Job Description',
              icon: Icons.security,
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _controller,
              maxLines: 8,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText:
                    'Paste the job description here...\n\nExample:\n"Earn ₹50,000 per week from home! No experience needed. Immediate joining. Send registration fee of ₹500 to confirm..."',
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color: AppTheme.primary.withOpacity(0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color: AppTheme.primary.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.primary),
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: AppTheme.danger, fontSize: 13)),
            ],

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _analyse,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.security_outlined),
                label: Text(_isLoading ? 'Scanning...' : 'Scan for Fake Job'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.danger),
              ),
            ),

            // Results
            if (_result != null) ...[
              const SizedBox(height: 28),
              _buildResults(),
            ],

            // Example suspicious job
            const SizedBox(height: 24),
            ExpansionTile(
              title: const Text(
                'Try a suspicious example',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              iconColor: AppTheme.textSecondary,
              collapsedIconColor: AppTheme.textSecondary,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      const Text(
                        '"Guaranteed salary of ₹1,00,000 per week! No experience needed, no interview required. Work from home unlimited hours. Earn thousands weekly from your phone. Send registration fee of ₹999 to join. Dream job waiting for you! Get rich from day one."',
                        style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                            fontStyle: FontStyle.italic),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () {
                          _controller.text =
                              'Guaranteed salary of ₹1,00,000 per week! No experience needed, no interview required. Work from home unlimited hours. Earn thousands weekly from your phone. Send registration fee of ₹999 to join. Dream job waiting for you! Get rich from day one.';
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor:
                                AppTheme.warning.withOpacity(0.2),
                            foregroundColor: AppTheme.warning),
                        child: const Text('Use this example'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults() {
    final verdict = _result!['verdict'] as String? ?? 'UNKNOWN';
    final risk = (_result!['risk_percentage'] as num?)?.toDouble() ?? 0;
    final suspicious =
        List<String>.from(_result!['suspicious_keywords_found'] ?? []);
    final missing = List<String>.from(_result!['missing_information'] ?? []);

    Color verdictColor;
    IconData verdictIcon;

    switch (verdict) {
      case 'SAFE':
        verdictColor = AppTheme.accent;
        verdictIcon = Icons.verified_outlined;
        break;
      case 'MODERATE RISK':
        verdictColor = AppTheme.warning;
        verdictIcon = Icons.warning_amber_outlined;
        break;
      default:
        verdictColor = AppTheme.danger;
        verdictIcon = Icons.dangerous_outlined;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Verdict banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: verdictColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: verdictColor.withOpacity(0.4), width: 1.5),
          ),
          child: Column(
            children: [
              Icon(verdictIcon, color: verdictColor, size: 48),
              const SizedBox(height: 10),
              Text(
                verdict,
                style: TextStyle(
                  color: verdictColor,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ScoreBar(
                label: 'Risk Level',
                percent: risk / 100,
                color: verdictColor,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Suspicious keywords
        if (suspicious.isNotEmpty) ...[
          const SectionHeader(
            title: 'Red Flags Found',
            icon: Icons.flag_outlined,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: suspicious
                .map((k) => SkillChip(label: k, color: AppTheme.danger))
                .toList(),
          ),
          const SizedBox(height: 20),
        ] else ...[
          const ListTile(
            leading: Icon(Icons.check_circle, color: AppTheme.accent),
            title: Text('No suspicious keywords found',
                style: TextStyle(color: AppTheme.accent)),
          ),
        ],

        // Missing information
        if (missing.isNotEmpty) ...[
          const SectionHeader(
            title: 'Missing Information',
            icon: Icons.info_outline,
          ),
          const SizedBox(height: 10),
          ...missing.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.remove_circle_outline,
                      color: AppTheme.warning, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(m,
                        style: const TextStyle(
                            color: AppTheme.textPrimary, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
