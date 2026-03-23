// lib/screens/resume_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme.dart';

class ResumeScreen extends StatefulWidget {
  const ResumeScreen({super.key});

  @override
  State<ResumeScreen> createState() => _ResumeScreenState();
}

class _ResumeScreenState extends State<ResumeScreen> {
  final _resumeCtrl = TextEditingController();
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<AppProvider>();
      await provider.loadResume();
      if (provider.resumeText != null) {
        _resumeCtrl.text = provider.resumeText!;
      }
    });
  }

  @override
  void dispose() {
    _resumeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<AppProvider>(
          builder: (ctx, provider, _) {
            final hasResume = provider.hasResume;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Resume',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    )),
                  const Text('Paste your resume text to enable tailored applications',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),

                  const SizedBox(height: 24),

                  // Status indicator
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: hasResume
                        ? AppTheme.success.withOpacity(0.08)
                        : AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasResume
                          ? AppTheme.success.withOpacity(0.3)
                          : AppTheme.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          hasResume ? Icons.check_circle_outline : Icons.description_outlined,
                          color: hasResume ? AppTheme.success : AppTheme.textMuted,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hasResume ? 'Resume Active' : 'No Resume Uploaded',
                                style: TextStyle(
                                  color: hasResume ? AppTheme.success : AppTheme.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                hasResume
                                  ? '${provider.resumeText?.length ?? 0} characters'
                                  : 'Paste your resume below to enable automated applications',
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (hasResume)
                          TextButton(
                            onPressed: () => setState(() => _editing = !_editing),
                            child: Text(_editing ? 'Cancel' : 'Edit',
                              style: const TextStyle(color: AppTheme.accent, fontSize: 13)),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Resume input area
                  if (!hasResume || _editing) ...[
                    const Text('RESUME CONTENT',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      )),
                    const SizedBox(height: 8),

                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: TextField(
                        controller: _resumeCtrl,
                        maxLines: 18,
                        minLines: 12,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 13,
                          fontFamily: 'monospace',
                          height: 1.5,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(16),
                          hintText: 'Paste your full resume text here...\n\nExample:\nJohn Doe\njohn@email.com | +91-XXXXXXXXXX\n\nSKILLS\nPython, FastAPI, React, SQL, Docker...\n\nEXPERIENCE\n...',
                          hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: provider.isLoading
                          ? null
                          : () async {
                              final text = _resumeCtrl.text.trim();
                              if (text.length < 50) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Resume too short. Please paste your full resume.')));
                                return;
                              }
                              final result = await provider.uploadResumeText(text);
                              if (context.mounted) {
                                if (result != null) {
                                  setState(() => _editing = false);
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text('Resume saved! ${result['keyword_count']} skills detected.'),
                                    backgroundColor: AppTheme.success.withOpacity(0.9),
                                  ));
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text('Error: ${provider.error}'),
                                    backgroundColor: AppTheme.error.withOpacity(0.9),
                                  ));
                                }
                              }
                            },
                        child: provider.isLoading
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Resume'),
                      ),
                    ),
                  ],

                  // Show resume preview if uploaded and not editing
                  if (hasResume && !_editing && provider.resumeText != null) ...[
                    const Text('PREVIEW',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      )),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        provider.resumeText!.length > 600
                          ? '${provider.resumeText!.substring(0, 600)}...'
                          : provider.resumeText!,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontFamily: 'monospace',
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Tips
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
                        const Row(
                          children: [
                            Icon(Icons.tips_and_updates_outlined, color: AppTheme.accent, size: 16),
                            SizedBox(width: 8),
                            Text('Resume Tips',
                              style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...[
                          'Include technical skills like Python, React, SQL clearly',
                          'Add "remote work" experience if applicable',
                          'Mention time zones or async work comfort',
                          'Use keywords from job descriptions you target',
                        ].map((tip) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(color: AppTheme.accent, fontSize: 12)),
                              Expanded(
                                child: Text(tip,
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                              ),
                            ],
                          ),
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
