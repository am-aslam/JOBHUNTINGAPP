// lib/screens/applications_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';
import '../theme.dart';

class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadApplications();
      context.read<AppProvider>().loadEmails();
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tracker',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    )),
                  const Text('Applications & email history',
                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  const SizedBox(height: 16),
                  TabBar(
                    controller: _tabCtrl,
                    dividerColor: AppTheme.border,
                    indicatorColor: AppTheme.accent,
                    labelColor: AppTheme.accent,
                    unselectedLabelColor: AppTheme.textMuted,
                    labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    tabs: const [
                      Tab(text: 'Applications'),
                      Tab(text: 'Emails'),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  _ApplicationsList(),
                  _EmailsList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicationsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (_, provider, __) {
        if (provider.isLoading && provider.applications.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.accent, strokeWidth: 2));
        }
        if (provider.applications.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox_outlined, color: AppTheme.textMuted, size: 48),
                SizedBox(height: 12),
                Text('No applications yet', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16)),
                SizedBox(height: 6),
                Text('Apply to jobs from the Jobs tab', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: provider.loadApplications,
          color: AppTheme.accent,
          backgroundColor: AppTheme.surface,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            itemCount: provider.applications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _AppCard(app: provider.applications[i]),
          ),
        );
      },
    );
  }
}

class _AppCard extends StatelessWidget {
  final Application app;
  const _AppCard({required this.app});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(app.status);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.jobTitle.isNotEmpty ? app.jobTitle : 'Job #${app.jobId}',
                      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(app.company,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Text(app.status.toUpperCase(),
                  style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              ),
            ],
          ),
          if (app.hrEmail.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.email_outlined, color: AppTheme.textMuted, size: 13),
                const SizedBox(width: 5),
                Text(app.hrEmail, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              ],
            ),
          ],
          if (app.createdAt.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.schedule_outlined, color: AppTheme.textMuted, size: 13),
                const SizedBox(width: 5),
                Text(app.createdAt.substring(0, 10),
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EmailsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (_, provider, __) {
        if (provider.isLoading && provider.emails.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.accent, strokeWidth: 2));
        }
        if (provider.emails.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mark_email_unread_outlined, color: AppTheme.textMuted, size: 48),
                SizedBox(height: 12),
                Text('No emails yet', style: TextStyle(color: AppTheme.textPrimary, fontSize: 16)),
                SizedBox(height: 6),
                Text('Emails appear here after applying to jobs', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: provider.loadEmails,
          color: AppTheme.accent,
          backgroundColor: AppTheme.surface,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            itemCount: provider.emails.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _EmailCard(email: provider.emails[i]),
          ),
        );
      },
    );
  }
}

class _EmailCard extends StatelessWidget {
  final EmailRecord email;
  const _EmailCard({required this.email});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(email.status);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              email.status == 'sent' ? Icons.mark_email_read_outlined : Icons.hourglass_empty_outlined,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(email.subject,
                  style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(email.recipient,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (email.sentAt.isNotEmpty)
                  Text('Sent: ${email.sentAt.substring(0, 10)}',
                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(email.status.toUpperCase(),
              style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          ),
        ],
      ),
    );
  }
}

Color statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'sent': return AppTheme.success;
    case 'pending': return AppTheme.warning;
    case 'failed': return AppTheme.error;
    default: return AppTheme.textMuted;
  }
}
