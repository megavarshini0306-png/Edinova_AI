/// api_service.dart
/// ----------------
/// Central HTTP client for communicating with the Edinova AI Flask backend.
/// All API calls are routed through this service.

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  // Base URL – change this if deploying to a server
  static const String baseUrl = 'http://127.0.0.1:5000';

  // Timeout duration for all requests
  static const Duration _timeout = Duration(seconds: 30);

  // -------------------------------------------------------------------------
  // Resume Analyzer
  // -------------------------------------------------------------------------
  /// Upload a PDF resume and get back skills + score.
  static Future<Map<String, dynamic>> analyzeResume(File pdfFile) async {
    final uri = Uri.parse('$baseUrl/analyze_resume');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(await http.MultipartFile.fromPath('resume', pdfFile.path));

    final streamed = await request.send().timeout(_timeout);
    final response = await http.Response.fromStream(streamed);
    return _parseResponse(response);
  }

  // -------------------------------------------------------------------------
  // Job Recommendation
  // -------------------------------------------------------------------------
  /// Given a list of skills, return top matching job roles.
  static Future<Map<String, dynamic>> recommendJobs(List<String> skills) async {
    return _post('/recommend_jobs', {'skills': skills});
  }

  // -------------------------------------------------------------------------
  // Skill Gap Analyzer
  // -------------------------------------------------------------------------
  /// Compare user skills against a target role's requirements.
  static Future<Map<String, dynamic>> analyzeSkillGap(
      List<String> skills, String role) async {
    return _post('/skill_gap', {'skills': skills, 'role': role});
  }

  // -------------------------------------------------------------------------
  // Learning Roadmap
  // -------------------------------------------------------------------------
  /// Generate a learning roadmap for a list of missing skills.
  static Future<Map<String, dynamic>> getLearningRoadmap(
      List<String> missingSkills) async {
    return _post('/learning_roadmap', {'missing_skills': missingSkills});
  }

  // -------------------------------------------------------------------------
  // Interview Questions
  // -------------------------------------------------------------------------
  /// Get role-specific technical and HR interview questions.
  static Future<Map<String, dynamic>> getInterviewQuestions(String role) async {
    return _post('/interview_questions', {'role': role});
  }

  // -------------------------------------------------------------------------
  // Fake Job Detection
  // -------------------------------------------------------------------------
  /// Analyse a job description for red flags.
  static Future<Map<String, dynamic>> detectFakeJob(String description) async {
    return _post('/fake_job_detection', {'description': description});
  }

  // -------------------------------------------------------------------------
  // Career Readiness
  // -------------------------------------------------------------------------
  /// Calculate overall career readiness score.
  static Future<Map<String, dynamic>> getCareerReadiness({
    required List<String> skills,
    required int resumeScore,
    required String recommendedRole,
    required double matchPercentage,
  }) async {
    return _post('/career_readiness', {
      'skills': skills,
      'resume_score': resumeScore,
      'recommended_role': recommendedRole,
      'match_percentage': matchPercentage,
    });
  }

  // -------------------------------------------------------------------------
  // Private helpers
  // -------------------------------------------------------------------------
  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _parseResponse(response);
  }

  static Map<String, dynamic> _parseResponse(http.Response response) {
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(decoded['error'] ?? 'Unknown server error');
    }
    return decoded;
  }
}
