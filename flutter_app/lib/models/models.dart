// lib/models/models.dart - Data models for the app

class Job {
  final int id;
  final String title;
  final String company;
  final String location;
  final String description;
  final String url;
  final String salary;
  final String tags;
  final String source;
  final String status;
  final String createdAt;

  Job({
    required this.id,
    required this.title,
    required this.company,
    this.location = 'Remote',
    this.description = '',
    this.url = '',
    this.salary = '',
    this.tags = '',
    this.source = '',
    this.status = 'new',
    this.createdAt = '',
  });

  factory Job.fromJson(Map<String, dynamic> json) => Job(
    id: json['id'] ?? 0,
    title: json['title'] ?? '',
    company: json['company'] ?? '',
    location: json['location'] ?? 'Remote',
    description: json['description'] ?? '',
    url: json['url'] ?? '',
    salary: json['salary'] ?? '',
    tags: json['tags'] ?? '',
    source: json['source'] ?? '',
    status: json['status'] ?? 'new',
    createdAt: json['created_at'] ?? '',
  );

  List<String> get tagList => 
    tags.isNotEmpty ? tags.split(',').map((t) => t.trim()).toList() : [];
}


class Application {
  final int id;
  final int jobId;
  final String status;
  final String hrEmail;
  final String coverLetter;
  final String jobTitle;
  final String company;
  final String createdAt;

  Application({
    required this.id,
    required this.jobId,
    this.status = 'pending',
    this.hrEmail = '',
    this.coverLetter = '',
    this.jobTitle = '',
    this.company = '',
    this.createdAt = '',
  });

  factory Application.fromJson(Map<String, dynamic> json) => Application(
    id: json['id'] ?? 0,
    jobId: json['job_id'] ?? 0,
    status: json['status'] ?? 'pending',
    hrEmail: json['hr_email'] ?? '',
    coverLetter: json['cover_letter'] ?? '',
    jobTitle: json['job_title'] ?? '',
    company: json['company'] ?? '',
    createdAt: json['created_at'] ?? '',
  );
}


class EmailRecord {
  final int id;
  final String recipient;
  final String subject;
  final String status;
  final String sentAt;
  final int replyReceived;
  final int followUpSent;

  EmailRecord({
    required this.id,
    required this.recipient,
    required this.subject,
    this.status = 'pending',
    this.sentAt = '',
    this.replyReceived = 0,
    this.followUpSent = 0,
  });

  factory EmailRecord.fromJson(Map<String, dynamic> json) => EmailRecord(
    id: json['id'] ?? 0,
    recipient: json['recipient'] ?? '',
    subject: json['subject'] ?? '',
    status: json['status'] ?? 'pending',
    sentAt: json['sent_at'] ?? '',
    replyReceived: json['reply_received'] ?? 0,
    followUpSent: json['follow_up_sent'] ?? 0,
  );
}


class Stats {
  final int totalJobs;
  final int totalApplications;
  final int emailsSent;
  final int emailsPending;

  Stats({
    this.totalJobs = 0,
    this.totalApplications = 0,
    this.emailsSent = 0,
    this.emailsPending = 0,
  });

  factory Stats.fromJson(Map<String, dynamic> json) => Stats(
    totalJobs: json['total_jobs'] ?? 0,
    totalApplications: json['total_applications'] ?? 0,
    emailsSent: json['emails_sent'] ?? 0,
    emailsPending: json['emails_pending'] ?? 0,
  );
}
