import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_app/main.dart';
import 'package:task_app/models/employee.dart';
import 'package:task_app/models/task_item.dart';
import 'package:task_app/screens/attendance_screen.dart';
import 'package:task_app/screens/team_screen.dart';
import 'package:task_app/services/supabase_service.dart';

void main() {
  setUp(() {
    SupabaseService.isTestMode = true;
  });
  testWidgets('Cobalt Task Manager Login and Dashboard flow test', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // 1. Verify Login Screen renders with company identity
    expect(find.text('Company Tasks'), findsOneWidget);
    expect(find.text('👑 Admin / Lead'), findsOneWidget);
    expect(find.text('🚀 Team Member'), findsOneWidget);

    // 2. Perform Admin Login with credentials
    await tester.enterText(find.bySemanticsLabel('Username'), 'admin');
    await tester.enterText(find.bySemanticsLabel('Password'), 'admin123');
    await tester.tap(find.text('Login as Tech Lead'));
    await tester.pumpAndSettle();

    // 3. Verify Dashboard Screen rendered with Cobalt features & navigation tabs
    expect(find.text('No Active Tasks'), findsOneWidget);
    expect(find.text('+ New Task'), findsOneWidget);
    expect(find.text('Jump to a task or project...'), findsOneWidget);
    expect(find.text('Tasks'), findsWidgets);
    expect(find.text('Analytics'), findsWidgets);

    // 4. Verify Active Role Banner indicates Saleem
    expect(find.textContaining('Saleem'), findsWidgets);
  });

  testWidgets('Admin Login validates incorrect credentials', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Enter wrong credentials
    await tester.enterText(find.bySemanticsLabel('Username'), 'admin');
    await tester.enterText(find.bySemanticsLabel('Password'), 'wrongpass');
    await tester.tap(find.text('Login as Tech Lead'));
    await tester.pumpAndSettle();

    // Expect error message
    expect(find.text('Invalid Admin ID or Password. Please try again.'), findsOneWidget);
  });

  testWidgets('Team Member Login flow works seamlessly', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Switch to Team Member tab
    await tester.tap(find.text('🚀 Team Member'));
    await tester.pumpAndSettle();

    // Verify team members appear
    expect(find.text('Khadija Yaseen'), findsOneWidget);
    expect(find.text('Continue as Khadija Yaseen'), findsOneWidget);

    // Login as Khadija Yaseen
    await tester.enterText(find.widgetWithText(TextField, 'Password').last, 'password123');
    await tester.ensureVisible(find.text('Continue as Khadija Yaseen'));
    await tester.tap(find.text('Continue as Khadija Yaseen'));
    await tester.pumpAndSettle();

    // Verify logged in dashboard reflects Khadija
    expect(find.textContaining('Khadija Yaseen'), findsWidgets);
    expect(find.text('Deliverables & Milestones (0)'), findsOneWidget);
  });

  testWidgets('Task Creation with Due Date, Edit, and Delete flow', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Login as Admin
    await tester.enterText(find.bySemanticsLabel('Username'), 'admin');
    await tester.enterText(find.bySemanticsLabel('Password'), 'admin123');
    await tester.tap(find.text('Login as Tech Lead'));
    await tester.pumpAndSettle();

    // Open + New Task modal
    await tester.tap(find.text('+ New Task'));
    await tester.pumpAndSettle();

    expect(find.text('Create New Task'), findsOneWidget);
    expect(find.text('Deadline & Due Date'), findsOneWidget);

    // Enter Title & Project
    await tester.enterText(find.widgetWithText(TextField, 'Task Title'), 'Build Supabase DB Schema');
    await tester.enterText(find.widgetWithText(TextField, 'Project Name'), 'Task-App Engine');

    // Tap Assign Task
    await tester.tap(find.text('Assign Task'));
    await tester.pumpAndSettle();

    // Verify task card appears with Due Date chip
    expect(find.text('Build Supabase DB Schema'), findsOneWidget);
    expect(find.textContaining('Due:'), findsOneWidget);

    // Test Edit Task
    await tester.tap(find.byTooltip('Edit Task'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Task'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Task Title'), 'Build Supabase DB Schema v2');
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Build Supabase DB Schema v2'), findsOneWidget);

    // Test Delete Task confirmation dialog
    await tester.tap(find.byTooltip('Delete Task'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Task'), findsOneWidget);
    expect(find.textContaining('Are you sure you want to delete'), findsOneWidget);

    // Confirm Delete
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('No Active Tasks'), findsOneWidget);
  });

  testWidgets('Analytics Tab renders Task Summary and metrics correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Login as Admin
    await tester.enterText(find.bySemanticsLabel('Username'), 'admin');
    await tester.enterText(find.bySemanticsLabel('Password'), 'admin123');
    await tester.tap(find.text('Login as Tech Lead'));
    await tester.pumpAndSettle();

    // Switch to Analytics Tab
    await tester.tap(find.text('Analytics').first);
    await tester.pumpAndSettle();

    // Verify Task Summary header and metrics
    expect(find.text('TASK SUMMARY'), findsOneWidget);
    expect(find.text('Your tasks, at a glance 🚀'), findsOneWidget);
    expect(find.text('Total Tasks'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Completion Status'), findsOneWidget);
    expect(find.text('Overdue vs Upcoming Tasks'), findsOneWidget);
  });

  testWidgets('Non-admin team member cannot edit or delete tasks and can only toggle own tasks', (WidgetTester tester) async {
    const member = Employee.khadija;
    const peer = Employee.hamza;

    final myTask = TaskItem(
      id: 'task-1',
      title: 'Design UI Layout',
      description: 'Create modern responsive layout',
      projectId: 'proj-1',
      projectName: 'Task-App Engine',
      assignee: member,
      status: TaskStatus.inProgress,
      priority: TaskPriority.high,
      dueDate: DateTime.now().add(const Duration(days: 2)),
    );

    final otherTask = TaskItem(
      id: 'task-2',
      title: 'Export Vector Icons',
      description: 'Export brand SVG assets',
      projectId: 'proj-1',
      projectName: 'Task-App Engine',
      assignee: peer,
      status: TaskStatus.inProgress,
      priority: TaskPriority.medium,
      dueDate: DateTime.now().add(const Duration(days: 1)),
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DashboardScreen(
          currentUser: member,
          employees: const [member, peer],
          tasks: [myTask, otherTask],
          onLogout: () {},
          onAddEmployee: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // Verify both tasks render
    expect(find.text('Design UI Layout'), findsOneWidget);
    expect(find.text('Export Vector Icons'), findsOneWidget);

    // Verify non-admin has no edit or delete access
    expect(find.byTooltip('Edit Task'), findsNothing);
    expect(find.byTooltip('Delete Task'), findsNothing);

    // Tasks assigned to peers show a lock icon
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    // Tapping locked task shows permission restriction
    await tester.ensureVisible(find.byIcon(Icons.lock_outline));
    await tester.tap(find.byIcon(Icons.lock_outline));
    await tester.pumpAndSettle();
    expect(find.text('Only Hamza Khan or Tech Lead can update this deliverable.'), findsOneWidget);

    // Tapping own task toggles status
    await tester.ensureVisible(find.byTooltip('Mark as Done'));
    await tester.tap(find.byTooltip('Mark as Done'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark as In Progress'), findsOneWidget);
  });

  testWidgets('Duplicate task validation is project-scoped', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Admin login
    await tester.enterText(find.bySemanticsLabel('Username'), 'admin');
    await tester.enterText(find.bySemanticsLabel('Password'), 'admin123');
    await tester.tap(find.text('Login as Tech Lead'));
    await tester.pumpAndSettle();

    // Add first task in Project A
    await tester.tap(find.text('+ New Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Task Title'), 'API Integration');
    await tester.enterText(find.widgetWithText(TextField, 'Project Name'), 'Project Alpha');
    await tester.tap(find.text('Assign Task'));
    await tester.pumpAndSettle();
    expect(find.text('API Integration'), findsOneWidget);

    // Try to add same task in Project Alpha again -> should fail with error
    await tester.tap(find.text('+ New Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Task Title'), 'API Integration');
    await tester.enterText(find.widgetWithText(TextField, 'Project Name'), 'Project Alpha');
    await tester.tap(find.text('Assign Task'));
    await tester.pumpAndSettle();
    expect(find.textContaining('already assigned within project "Project Alpha"'), findsOneWidget);

    // Change Project Name to Project Beta in the modal -> should SUCCEED
    await tester.enterText(find.widgetWithText(TextField, 'Project Name'), 'Project Beta');
    await tester.tap(find.text('Assign Task'), warnIfMissed: false);
    await tester.pumpAndSettle();

    // Both tasks now exist!
    expect(find.text('API Integration'), findsNWidgets(2));
    expect(find.text('Project Alpha'), findsOneWidget);
    expect(find.text('Project Beta'), findsOneWidget);
  });

  testWidgets('Smart Search filters by title, assignee name, and "my task" keyword', (WidgetTester tester) async {
    const saleem = Employee.saleem;
    const khadija = Employee.khadija;

    final task1 = TaskItem(
      id: 'task-1',
      title: 'Fix Authentication',
      description: 'Fix token expiry',
      projectId: 'p1',
      projectName: 'Security',
      assignee: saleem,
      status: TaskStatus.inProgress,
      priority: TaskPriority.urgent,
      dueDate: DateTime.now().add(const Duration(days: 1)),
    );

    final task2 = TaskItem(
      id: 'task-2',
      title: 'Build Search Bar',
      description: 'Add quick jump filter',
      projectId: 'p2',
      projectName: 'UI Engine',
      assignee: khadija,
      status: TaskStatus.todo,
      priority: TaskPriority.high,
      dueDate: DateTime.now().add(const Duration(days: 3)),
    );

    await tester.pumpWidget(MaterialApp(
      home: DashboardScreen(
        currentUser: khadija,
        employees: const [saleem, khadija],
        tasks: [task1, task2],
        onLogout: () {},
        onAddEmployee: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    // Initially both tasks visible (All view)
    expect(find.text('Fix Authentication'), findsOneWidget);
    expect(find.text('Build Search Bar'), findsOneWidget);

    // Search "my task" -> should filter only current user's task
    await tester.enterText(find.widgetWithText(TextField, 'Jump to a task or project...'), 'my task');
    await tester.pumpAndSettle();

    expect(find.text('Build Search Bar'), findsOneWidget);
    expect(find.text('Fix Authentication'), findsNothing);

    // Tap clear (x) button
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Both visible again
    expect(find.text('Fix Authentication'), findsOneWidget);
    expect(find.text('Build Search Bar'), findsOneWidget);
  });

  testWidgets('Attendance Tab renders Hero Clock In card, dynamic Calendar, and single-session Clock In/Out without emp_1 ID', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Login as Admin
    await tester.enterText(find.bySemanticsLabel('Username'), 'admin');
    await tester.enterText(find.bySemanticsLabel('Password'), 'admin123');
    await tester.tap(find.text('Login as Tech Lead'));
    await tester.pumpAndSettle();

    // Switch to Attendance Tab
    await tester.tap(find.text('Attendance').first);
    await tester.pumpAndSettle();

    // Verify Admin Attendance Controls & Roster selector
    expect(find.text('Tech Lead Attendance Controls'), findsOneWidget);
    expect(find.text('All Roster'), findsOneWidget);

    // Verify Hero Clock In / Punch Card starts OFFLINE when no open session exists
    expect(find.text('HOURS LOGGED TODAY'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('Clock In'), findsOneWidget);
    expect(find.text('CLOCK IN'), findsOneWidget);
    expect(find.text('SHIFT TARGET'), findsOneWidget);
    expect(find.text('OVERTIME'), findsOneWidget);

    // BUG-07: Internal database IDs (emp_1, emp_2) should NOT be exposed
    expect(find.text('emp_1'), findsNothing);

    // BUG-01: Calendar shows current month dynamically and updates when arrows tapped
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final now = DateTime.now();
    final currentHeader = '${monthNames[now.month - 1]} ${now.year}';
    final prevDate = DateTime(now.year, now.month - 1, 1);
    final prevHeader = '${monthNames[prevDate.month - 1]} ${prevDate.year}';

    expect(find.text(currentHeader), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.chevron_left_rounded));
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.text(prevHeader), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.chevron_right_rounded));
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(find.text(currentHeader), findsOneWidget);

    // BUG-03: Clock In creates 1 session, Clock Out updates it in place (no duplicate records)
    await tester.ensureVisible(find.textContaining('Attendance Records ('));
    final initialCountMatch = RegExp(r'Attendance Records \((\d+)\)').firstMatch(
      (tester.widget(find.textContaining('Attendance Records (')) as Text).data!,
    );
    final initialCount = int.parse(initialCountMatch!.group(1)!);

    await tester.ensureVisible(find.text('Clock In'));
    await tester.tap(find.text('Clock In'));
    await tester.pumpAndSettle();
    expect(find.text('CLOCKED IN'), findsOneWidget);
    expect(find.text('Clock Out'), findsOneWidget);
    expect(find.text('Attendance Records (${initialCount + 1})'), findsOneWidget);

    await tester.ensureVisible(find.text('Clock Out'));
    await tester.tap(find.text('Clock Out'));
    await tester.pumpAndSettle();
    expect(find.text('OFFLINE'), findsOneWidget);
    expect(find.text('Clock In'), findsOneWidget);
    // Count stays initialCount + 1 (updated in-place, not duplicated!)
    expect(find.text('Attendance Records (${initialCount + 1})'), findsOneWidget);
  });

  test('BUG-02: calculateWorkedHours computes multi-hour and overnight shifts accurately', () {
    final day = DateTime(2026, 12, 2);
    expect(
      AttendanceScreen.calculateWorkedHours(day, '8:44 PM', day, '11:32 PM'),
      2.8,
    );
    expect(
      AttendanceScreen.calculateWorkedHours(day, '9:00 PM', day, '1:00 AM'),
      4.0,
    );
  });

  testWidgets('BUG-04/05/06: Onboarding rejects weak password, masks plaintext password, fixes title and sender email', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TeamScreen(
        currentUser: Employee.saleem,
        employees: Employee.initialEmployees,
        onAddEmployee: (_) {},
      ),
    ));

    await tester.tap(find.text('+ Add Member'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Full Name'), 'Afraz Ahmad');
    await tester.enterText(find.widgetWithText(TextField, 'Role'), 'QA Intern');
    await tester.enterText(find.widgetWithText(TextField, 'Member Email'), 'afraz@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'Initial Password (Set by Admin)'), '12345677');

    await tester.ensureVisible(find.text('Save & Prepare Onboarding Email'));
    await tester.tap(find.text('Save & Prepare Onboarding Email'));
    await tester.pumpAndSettle();

    // Weak numeric password rejected
    expect(find.textContaining('at least 8 characters and include both letters and numbers'), findsOneWidget);

    // Enter strong password
    await tester.enterText(find.widgetWithText(TextField, 'Initial Password (Set by Admin)'), 'SecurePass2026');
    await tester.ensureVisible(find.text('Save & Prepare Onboarding Email'));
    await tester.tap(find.text('Save & Prepare Onboarding Email'));
    await tester.pumpAndSettle();

    // BUG-05: Accurate title instead of 'Welcome Email Dispatched'
    expect(find.text('Onboarding Email Draft Ready'), findsOneWidget);
    expect(find.text('Welcome Email Dispatched'), findsNothing);

    // BUG-06: Single-a company email spelling
    expect(find.text('khawajalabs@gmail.com (Khawaja Labs)'), findsOneWidget);

    // BUG-04: Password is NOT exposed in plain text in preview
    expect(find.textContaining('SecurePass2026'), findsNothing);
    expect(find.textContaining('••••••••••'), findsOneWidget);
  });

  testWidgets('BUG-08: Very long task titles truncate cleanly with ellipsis', (WidgetTester tester) async {
    final longTitle = 'A' * 300;
    final longTask = TaskItem(
      id: 'long-1',
      title: longTitle,
      description: 'Detailed task description',
      projectId: 'p1',
      projectName: 'QA Project',
      assignee: Employee.hamza,
      status: TaskStatus.inProgress,
      priority: TaskPriority.high,
      dueDate: DateTime.now().add(const Duration(days: 2)),
    );

    await tester.pumpWidget(MaterialApp(
      home: DashboardScreen(
        currentUser: Employee.saleem,
        employees: Employee.initialEmployees,
        tasks: [longTask],
        onLogout: () {},
        onAddEmployee: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    final titleWidget = tester.widget<Text>(find.text(longTitle));
    expect(titleWidget.maxLines, 3);
    expect(titleWidget.overflow, TextOverflow.ellipsis);
  });

  testWidgets('Attendance Role Privacy Guard: Non-admin only sees own records and confidentiality notice', (WidgetTester tester) async {
    await tester.pumpWidget(const TaskApp());

    // Switch to Team Member tab and login as Khadija Yaseen
    await tester.tap(find.text('🚀 Team Member'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Password').last, 'password123');
    await tester.ensureVisible(find.text('Continue as Khadija Yaseen'));
    await tester.tap(find.text('Continue as Khadija Yaseen'));
    await tester.pumpAndSettle();

    // Switch to Attendance Tab
    await tester.tap(find.text('Attendance').first);
    await tester.pumpAndSettle();

    // Verify Confidential Privacy Notice
    expect(find.textContaining('Confidential: Attendance is strictly private between you & Tech Lead (Saleem).'), findsOneWidget);

    // Verify Admin controls are NOT present
    expect(find.text('Tech Lead Attendance Controls'), findsNothing);
    expect(find.text('All Roster'), findsNothing);

    // Verify Khadija's name is on her attendance records
    expect(find.text('Khadija Yaseen'), findsWidgets);

    // Verify Saleem (Lead) individual records are NOT visible in Khadija's ledger
    expect(find.text('Saleem (Tech Lead)'), findsNothing);
  });
}
