// lib/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiUrlCtrl = TextEditingController();
  final _testEmailCtrl = TextEditingController();
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _apiUrlCtrl.text = prefs.getString('api_url') ?? 'http://10.0.2.2:8000';
    });
  }

  Future<void> _saveApiUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_url', _apiUrlCtrl.text.trim());
    setState(() => _saved = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API URL saved. Restart app to apply.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Settings',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                )),
              const Text('Configure your job hunting automation',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),

              const SizedBox(height: 28),

              _SectionHeader('BACKEND CONNECTION'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _apiUrlCtrl,
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Backend API URL',
                        hintText: 'http://10.0.2.2:8000',
                        prefixIcon: Icon(Icons.link, color: AppTheme.textMuted, size: 18),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '10.0.2.2 = Android Emulator → Host Machine\n'
                      'Use your local IP (e.g. 192.168.x.x) for physical device',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveApiUrl,
                        child: const Text('Save URL'),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              _SectionHeader('EMAIL CONFIGURATION'),
              const SizedBox(height: 10),
              _InfoCard(
                icon: Icons.info_outline,
                color: AppTheme.accent,
                title: 'SMTP is configured in backend .env',
                description: 'Edit /backend/.env file with your Gmail credentials and App Password. '
                    'Do not hardcode credentials in the app.',
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Test Email',
                      style: TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _testEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Send test email to',
                        hintText: 'your@email.com',
                        prefixIcon: Icon(Icons.email_outlined, color: AppTheme.textMuted, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Consumer<AppProvider>(
                      builder: (_, provider, __) => SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.send_outlined, size: 16),
                          label: const Text('Send Test Email'),
                          onPressed: () async {
                            final email = _testEmailCtrl.text.trim();
                            if (!email.contains('@')) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Enter a valid email')));
                              return;
                            }
                            final ok = await provider.sendTestEmail(email);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(ok ? 'Test email sent!' : 'Failed: ${provider.error}'),
                              ));
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              _SectionHeader('SCHEDULER'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Column(
                  children: [
                    _ScheduleRow(
                      time: '8:00 AM',
                      task: 'Fetch new remote jobs',
                      icon: Icons.search,
                    ),
                    Divider(color: AppTheme.border, height: 24),
                    _ScheduleRow(
                      time: '9:00 AM',
                      task: 'Send queued application emails',
                      icon: Icons.send,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              _SectionHeader('ABOUT'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('JobHunter App v1.0.0',
                      style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
                    SizedBox(height: 4),
                    Text('Stack: Flutter + FastAPI + SQLite',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    Text('Automates remote job search for India-based developers',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    SizedBox(height: 8),
                    Text('GitHub: github.com/am-aslam/JOBHUNTINGAPP',
                      style: TextStyle(color: AppTheme.accent, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: AppTheme.textMuted,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
    ),
  );
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  const _InfoCard({required this.icon, required this.color, required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 3),
                Text(description, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  final String time;
  final String task;
  final IconData icon;

  const _ScheduleRow({required this.time, required this.task, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppTheme.accent, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(task, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.border),
          ),
          child: Text(time, style: const TextStyle(color: AppTheme.accent, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
