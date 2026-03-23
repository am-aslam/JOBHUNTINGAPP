// lib/providers/app_provider.dart - Provider state management

import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AppProvider extends ChangeNotifier {
  // State
  Stats? _stats;
  List<Job> _jobs = [];
  List<Application> _applications = [];
  List<EmailRecord> _emails = [];
  bool _isLoading = false;
  String? _error;
  String? _resumeText;
  bool _hasResume = false;

  // Getters
  Stats? get stats => _stats;
  List<Job> get jobs => _jobs;
  List<Application> get applications => _applications;
  List<EmailRecord> get emails => _emails;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get resumeText => _resumeText;
  bool get hasResume => _hasResume;

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _setError(String? msg) {
    _error = msg;
    notifyListeners();
  }

  // ── Stats ──────────────────────────────────────────────────────────────────

  Future<void> loadStats() async {
    try {
      final data = await ApiService.get('/api/stats');
      _stats = Stats.fromJson(data);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    }
  }

  // ── Jobs ───────────────────────────────────────────────────────────────────

  Future<void> loadJobs() async {
    _setLoading(true);
    _setError(null);
    try {
      final data = await ApiService.getList('/api/jobs');
      _jobs = (data as List).map((j) => Job.fromJson(j)).toList();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> fetchJobs() async {
    _setLoading(true);
    try {
      await ApiService.post('/api/jobs/fetch', {});
      await loadJobs();
      await loadStats();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ── Resume ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> uploadResumeText(String text) async {
    _setLoading(true);
    try {
      // Use multipart form for text upload
      final bytes = text.codeUnits;
      final result = await ApiService.postMultipart(
        '/api/resume/upload',
        'file',
        bytes,
        'resume.txt',
      );
      _hasResume = true;
      _resumeText = text;
      notifyListeners();
      return result;
    } catch (e) {
      _setError(e.toString());
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadResume() async {
    try {
      final data = await ApiService.get('/api/resume');
      _resumeText = data['raw_text'];
      _hasResume = true;
      notifyListeners();
    } catch (e) {
      _hasResume = false;
    }
  }

  // ── Applications ───────────────────────────────────────────────────────────

  Future<void> loadApplications() async {
    _setLoading(true);
    try {
      final data = await ApiService.getList('/api/applications');
      _applications = (data as List).map((a) => Application.fromJson(a)).toList();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<Map<String, dynamic>?> applyToJob({
    required int jobId,
    required String jobTitle,
    required String company,
    required String jobDescription,
    required String hrEmail,
  }) async {
    _setLoading(true);
    try {
      final result = await ApiService.post('/api/apply', {
        'job_id': jobId,
        'job_title': jobTitle,
        'company': company,
        'job_description': jobDescription,
        'hr_email': hrEmail,
      });
      await loadApplications();
      await loadStats();
      return result;
    } catch (e) {
      _setError(e.toString());
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // ── Emails ─────────────────────────────────────────────────────────────────

  Future<void> loadEmails() async {
    _setLoading(true);
    try {
      final data = await ApiService.getList('/api/emails');
      _emails = (data as List).map((e) => EmailRecord.fromJson(e)).toList();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> sendEmailsNow() async {
    _setLoading(true);
    try {
      await ApiService.post('/api/emails/send-now', {});
      await loadEmails();
      await loadStats();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> sendTestEmail(String email) async {
    try {
      await ApiService.post('/api/emails/test', {'recipient': email});
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Init ───────────────────────────────────────────────────────────────────

  Future<void> init() async {
    await loadStats();
    await loadResume();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
