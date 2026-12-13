import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:myday_mobile/core/database/app_database.dart';
import 'package:myday_mobile/models/habit_model.dart';
import 'package:myday_mobile/models/job_lead_model.dart';
import 'package:myday_mobile/models/social_models.dart';
import 'package:myday_mobile/models/task_model.dart';
import 'package:myday_mobile/services/habit_service.dart';
import 'package:myday_mobile/services/job_lead_service.dart';
import 'package:myday_mobile/services/social_service.dart';
import 'package:myday_mobile/services/task_service.dart';

void main() {
  setUpAll(() {
    AppDatabase.instance.configureForTesting();
  });

  test('Offline SQLite stores ABA SBL Job Leads, auto-calculates Net Cash Flow, and generates SBL codes', () async {
    final jobService = JobLeadService();

    final nextCode = await jobService.generateNextLeadCode();
    expect(nextCode, startsWith('SBL-'));

    final created = await jobService.createLead(
      const JobLeadModel(
        id: 0,
        leadCode: '',
        clientName: 'Dara Meas',
        phoneNumber: '012 555 777',
        businessName: 'Dara Coffee & Bakery',
        businessType: 'Food/Cafe',
        requestedAmount: 15000,
        requestedCurrency: 'USD',
        loanPurpose: 'Expansion',
        pipelineStage: 'New Lead',
        monthlyRevenue: 8000,
        monthlyOperatingExpense: 4500,
        existingDebtMonthly: 500,
      ),
    );

    expect(created.id, greaterThan(0));
    expect(created.leadCode, nextCode);
    expect(created.netCashFlow, equals(3000));

    final updated = await jobService.updatePipelineStage(created.id, 'Site Visit Scheduled');
    expect(updated.pipelineStage, equals('Site Visit Scheduled'));

    final csv = await jobService.exportCsv();
    expect(csv, contains('Dara Meas'));
    expect(csv, contains('Dara Coffee & Bakery'));

    await jobService.deleteLead(created.id);
  });

  test('Offline SQLite persists Tasks and computes local Habit Streaks', () async {
    final taskService = TaskService();
    final habitService = HabitService();

    final task = await taskService.createTask(
      TaskModel(
        id: 0,
        title: 'Visit Phnom Penh Thmey shop',
        status: TaskStatusEnum.todo,
        priority: TaskPriorityEnum.high,
        category: 'Work',
      ),
    );
    expect(task.id, greaterThan(0));

    final completed = await taskService.updateTaskStatus(task.id, TaskStatusEnum.completed);
    expect(completed.isCompleted, isTrue);

    final habit = await habitService.createHabit(
      HabitModel(
        id: 0,
        name: 'Morning Pipeline Review',
        frequency: 'DAILY',
        active: true,
        currentStreak: 0,
        longestStreak: 0,
        completedToday: false,
        completionHistory: {},
      ),
    );
    expect(habit.currentStreak, equals(0));

    final checkedIn = await habitService.toggleHabitCompletion(habit.id, false);
    expect(checkedIn.completedToday, isTrue);
    expect(checkedIn.currentStreak, equals(1));

    final undone = await habitService.toggleHabitCompletion(habit.id, true);
    expect(undone.completedToday, isFalse);
    expect(undone.currentStreak, equals(0));

    await taskService.deleteTask(task.id);
    await habitService.deleteHabit(habit.id);
  });

  test('Offline SQLite stores Social Hub channels, content pipeline, and computes posting streak', () async {
    final social = SocialService();

    final ch = await social.saveChannel(
      const SocialChannelModel(
        platform: SocialPlatform.youtube,
        name: 'Test YT Channel',
        handle: '@testyt',
        followers: 1200,
        totalViews: 50000,
        postsCount: 10,
        engagementRate: 5.5,
      ),
    );
    expect(ch.id, greaterThan(0));
    final hist = await social.getFollowerHistory(ch.id);
    expect(hist, equals([1200]));

    final post = await social.savePost(
      const SocialPostModel(
        platform: SocialPlatform.tiktok,
        title: 'Test Short Clip',
        stage: 'Idea',
        views: 1000,
        likes: 100,
        comments: 10,
        shares: 10,
      ),
    );
    expect(post.engagementRate, closeTo(12.0, 0.01));

    // Moving to Published without a date stamps today so streak becomes >= 1
    await social.moveStage(post.id, 'Published');
    final allPosts = await social.getPosts();
    expect(SocialService.computePostingStreak(allPosts), greaterThanOrEqualTo(1));

    await social.deletePost(post.id);
    await social.deleteChannel(ch.id);
  });

  test('Real-file SQLite Backup & Restore recovers deleted leads cleanly', () async {
    final tempDir = await Directory.systemTemp.createTemp('myday_sqlite_test_');
    final dbFilePath = p.join(tempDir.path, 'my_personal_app.db');
    final backupPath = p.join(tempDir.path, 'backup.db');

    try {
      await AppDatabase.instance.close();
      AppDatabase.instance.configureForTesting(customPath: dbFilePath);

      final jobService = JobLeadService();
      final lead = await jobService.createLead(
        const JobLeadModel(
          id: 0,
          leadCode: 'SBL-099',
          clientName: 'Backup Test Client',
          phoneNumber: '012 111 222',
          businessName: 'Backup Test Shop',
        ),
      );

      expect(File(dbFilePath).existsSync(), isTrue);

      // Backup database file
      await AppDatabase.instance.backupDatabaseTo(backupPath);
      expect(File(backupPath).existsSync(), isTrue);

      // Delete lead from live DB
      await jobService.deleteLead(lead.id);
      final afterDelete = await jobService.getLeads();
      expect(afterDelete.where((l) => l.leadCode == 'SBL-099'), isEmpty);

      // Restore from backup and verify lead returns
      await AppDatabase.instance.restoreDatabaseFrom(backupPath);
      final afterRestore = await jobService.getLeads();
      expect(afterRestore.where((l) => l.leadCode == 'SBL-099').length, equals(1));
    } finally {
      await AppDatabase.instance.close();
      AppDatabase.instance.configureForTesting();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
