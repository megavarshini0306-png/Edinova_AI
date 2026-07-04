/// resume_screen.dart
/// ------------------
/// Resume upload screen.
/// On Flutter Web, file_picker returns bytes (path is null).
/// On mobile/desktop it returns a path.
/// This screen handles BOTH cases correctly.

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../utils/app_theme.dart';
import '../utils/widgets.dart';
import '../services/api_service.dart';
import 'dashboard_screen.dart';

class ResumeScreen extends StatefulWidget {
  const ResumeScreen({super.key});

  @override
  State<ResumeScreen> createState() => _ResumeScreenState();
}

class _ResumeScreenState extends State<ResumeScreen> {
  // For mobile/desktop: file path
  File? _pickedFile;
  // For web: raw bytes
  Uint8List? _pickedBytes;
  String? _fileName;
  bool _isLoading = false;
  String? _errorMessage;

  // True when user has actually selected a file
  bool get _hasFile => kIsWeb ? _pickedBytes != null : _pickedFile != null;

  // ── Pick PDF ─────────────────────────────────────────────────────────────
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true, // Always request bytes — needed for web
      );

      if (result == null || result.files.isEmpty) return;

      final picked = result.files.single;

      setState(() {
        _fileName = picked.name;
        _errorMessage = null;

        if (kIsWeb) {
          // Web: use bytes directly (path is always null on web)
          _pickedBytes = picked.bytes;
          _pickedFile = null;
        } else {
          // Mobile / Desktop: prefer path, fall back to bytes written to temp
          if (picked.path != null) {
            _pickedFile = File(picked.path!);
            _pickedBytes = null;
          } else if (picked.bytes != null) {
            // Fallback: write bytes to a temp file
            final tempDir = Directory.systemTemp;
            final tempFile = File('${tempDir.path}/${picked.name}');
            tempFile.writeAsBytesSync(picked.bytes!);
            _pickedFile = tempFile;
            _pickedBytes = null;
          }
        }
      });
    } catch (e) {
      setState(() => _errorMessage = 'Could not pick file: ${e.toString()}');
    }
  }

  // ── Analyse Resume ────────────────────────────────────────────────────────
  Future<void> _analyzeResume() async {
    if (!_hasFile) {
      setState(() => _errorMessage = 'Please select a PDF resume first.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      Map<String, dynamic> result;

      if (kIsWeb) {
        // Web path: send raw bytes as multipart
        result = await _analyzeResumeWeb(_pickedBytes!, _fileName!);
      } else {
        // Native path: send file
        result = await ApiService.analyzeResume(_pickedFile!);
      }

      final skills = List<String>.from(result['skills'] ?? []);
      final resumeScore = (result['resume_score'] as num?)?.toInt() ?? 0;

      // Auto-fetch top job recommendation
      String topRole = '';
      double confidence = 0.0;

      if (skills.isNotEmpty) {
        try {
          final jobResult = await ApiService.recommendJobs(skills);
          final recs = jobResult['recommendations'] as List?;
          if (recs != null && recs.isNotEmpty) {
            topRole = recs[0]['role'] ?? '';
            confidence =
                (recs[0]['confidence'] as num?)?.toDouble() ?? 0.0;
          }
        } catch (_) {
          // Job recommendation failure is non-fatal
        }
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardScreen(
            skills: skills,
            resumeScore: resumeScore,
            topRole: topRole,
            confidence: confidence,
          ),
        ),
      );
    } catch (e) {
      setState(() => _errorMessage = 'Error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Send PDF bytes directly to backend (used on Flutter Web).
  Future<Map<String, dynamic>> _analyzeResumeWeb(
      Uint8List bytes, String filename) async {
    final uri = Uri.parse('${ApiService.baseUrl}/analyze_resume');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(http.MultipartFile.fromBytes(
      'resume',
      bytes,
      filename: filename,
    ));

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 400) {
      throw Exception(decoded['error'] ?? 'Server error ${response.statusCode}');
    }
    return decoded;
  }

  // ── UI ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0F0F1A), AppTheme.surface],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Logo
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primary, Color(0xFF7C3AED)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.auto_awesome,
                        color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Edinova AI',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Intelligent Resume Analyzer\n& Career Recommendation System',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 15),
                  ),
                  const SizedBox(height: 40),

                  // Feature list
                  _FeatureRow(icon: Icons.description,  text: 'Resume Analysis & Scoring'),
                  _FeatureRow(icon: Icons.work,          text: 'AI-Powered Job Matching'),
                  _FeatureRow(icon: Icons.analytics,     text: 'Skill Gap & Learning Roadmap'),
                  _FeatureRow(icon: Icons.help_outline,  text: 'Interview Preparation'),
                  _FeatureRow(icon: Icons.security,      text: 'Fake Job Detection'),
                  const SizedBox(height: 36),

                  // Upload box
                  GestureDetector(
                    onTap: _isLoading ? null : _pickFile,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppTheme.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _hasFile
                              ? AppTheme.accent
                              : AppTheme.primary.withOpacity(0.4),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            _hasFile
                                ? Icons.check_circle
                                : Icons.cloud_upload_outlined,
                            size: 52,
                            color: _hasFile
                                ? AppTheme.accent
                                : AppTheme.primary,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _hasFile
                                ? _fileName!
                                : 'Tap to upload your resume',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _hasFile
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                              fontSize: 15,
                              fontWeight: _hasFile
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _hasFile
                                ? '✓ Ready to analyse'
                                : 'PDF format only',
                            style: TextStyle(
                              color: _hasFile
                                  ? AppTheme.accent
                                  : AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Error banner
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.danger.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.danger.withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: AppTheme.danger, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                  color: AppTheme.danger, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Analyse button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _analyzeResume,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.auto_awesome),
                      label: Text(_isLoading
                          ? 'Analysing...'
                          : 'Analyse My Resume'),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Demo button
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const DashboardScreen(
                                  skills: [
                                    'python', 'machine learning',
                                    'sql', 'pandas', 'deep learning', 'nlp'
                                  ],
                                  resumeScore: 72,
                                  topRole: 'Data Scientist',
                                  confidence: 90.9,
                                ),
                              ),
                            ),
                    child: const Text(
                      'Try with demo data →',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Loading overlay
          if (_isLoading)
            const LoadingOverlay(message: 'Analysing your resume...'),
        ],
      ),
    );
  }
}

// ── Feature row widget ────────────────────────────────────────────────────
class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: AppTheme.primary, size: 16),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
