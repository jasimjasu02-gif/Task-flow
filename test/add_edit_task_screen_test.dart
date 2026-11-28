import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:taskflow/models/task_model.dart';
import 'package:taskflow/providers/task_provider.dart';
import 'package:taskflow/screens/add_edit_task_screen.dart';
import 'package:taskflow/screens/home_screen.dart';
import 'package:taskflow/services/api_service.dart';

class _MockAddEditApiService implements ApiService {
  Future<List<TaskModel>> Function()? onGetTasks;
  Future<TaskModel> Function(TaskModel task)? onCreateTask;
  Future<TaskModel> Function(TaskModel task)? onUpdateTask;

  int createCalls = 0;
  int updateCalls = 0;

  @override
  Future<List<TaskModel>> getTasks() {
    if (onGetTasks != null) return onGetTasks!();
    return Future.value([]);
  }

  @override
  Future<TaskModel> createTask(TaskModel task) {
    createCalls++;
    if (onCreateTask != null) return onCreateTask!(task);
    return Future.value(task.copyWith(id: 201));
  }

  @override
  Future<TaskModel> updateTask(TaskModel task) {
    updateCalls++;
    if (onUpdateTask != null) return onUpdateTask!(task);
    return Future.value(task);
  }

  @override
  Future<void> deleteTask(int id) async {}

  @override
  void dispose() {}
}

Widget _wrapWithProvider(_MockAddEditApiService api, Widget child) {
  return ChangeNotifierProvider<TaskProvider>(
    create: (_) => TaskProvider(api),
    child: MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: child,
    ),
  );
}

void main() {
  group('AddEditTaskScreen validation', () {
    testWidgets('shows validation error for empty or whitespace-only title', (
      WidgetTester tester,
    ) async {
      final api = _MockAddEditApiService();
      await tester.pumpWidget(
        _wrapWithProvider(api, const AddEditTaskScreen()),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pump();
      expect(find.text('Task title is required.'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pump();
      expect(find.text('Task title is required.'), findsOneWidget);
      expect(api.createCalls, 0);
    });

    testWidgets('shows validation error for title shorter than 3 characters', (
      WidgetTester tester,
    ) async {
      final api = _MockAddEditApiService();
      await tester.pumpWidget(
        _wrapWithProvider(api, const AddEditTaskScreen()),
      );

      await tester.enterText(find.byType(TextFormField), 'ab');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pump();

      expect(
        find.text('Task title must be at least 3 characters.'),
        findsOneWidget,
      );
      expect(api.createCalls, 0);
    });

    testWidgets('shows validation error for title longer than 100 characters', (
      WidgetTester tester,
    ) async {
      final api = _MockAddEditApiService();
      await tester.pumpWidget(
        _wrapWithProvider(api, const AddEditTaskScreen()),
      );

      final longTitle = 'a' * 101;
      await tester.enterText(find.byType(TextFormField), longTitle);
      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pump();

      expect(
        find.text('Task title cannot exceed 100 characters.'),
        findsOneWidget,
      );
      expect(api.createCalls, 0);
    });
  });

  group('Add & Edit Task flows', () {
    testWidgets('completes Add Task flow from HomeScreen FAB', (
      WidgetTester tester,
    ) async {
      TaskModel? capturedTask;
      final api = _MockAddEditApiService();
      api.onGetTasks = () async => [];
      api.onCreateTask = (task) async {
        capturedTask = task;
        return task.copyWith(id: 201);
      };

      await tester.pumpWidget(_wrapWithProvider(api, const HomeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add Task'));
      await tester.pumpAndSettle();

      expect(find.text('Add Task'), findsWidgets);

      await tester.enterText(
        find.byType(TextFormField),
        '  Prepare release notes  ',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pumpAndSettle();

      expect(capturedTask?.userId, 1);
      expect(capturedTask?.completed, isFalse);
      expect(capturedTask?.title, 'Prepare release notes');
      expect(find.text('Prepare release notes'), findsOneWidget);
      expect(find.text('Task added successfully'), findsOneWidget);
    });

    testWidgets('prefills edit form and preserves id, userId, and completed', (
      WidgetTester tester,
    ) async {
      TaskModel? capturedUpdate;
      final existingTask = const TaskModel(
        id: 42,
        userId: 7,
        title: 'Initial Title',
        completed: true,
      );
      final api = _MockAddEditApiService();
      api.onGetTasks = () async => [existingTask];
      api.onUpdateTask = (task) async {
        capturedUpdate = task;
        return task;
      };

      await tester.pumpWidget(_wrapWithProvider(api, const HomeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Edit task'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Task'), findsOneWidget);
      expect(find.text('Initial Title'), findsOneWidget);
      expect(find.text('Status: Completed (preserved)'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Updated Title');
      await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
      await tester.pumpAndSettle();

      expect(capturedUpdate?.id, 42);
      expect(capturedUpdate?.userId, 7);
      expect(capturedUpdate?.completed, isTrue);
      expect(capturedUpdate?.title, 'Updated Title');
      expect(find.text('Updated Title'), findsOneWidget);
      expect(find.text('Task updated successfully'), findsOneWidget);
    });

    testWidgets('remains on form and preserves input on API failure', (
      WidgetTester tester,
    ) async {
      final api = _MockAddEditApiService()
        ..onCreateTask = (_) async => throw const ApiException('Server down');

      await tester.pumpWidget(
        _wrapWithProvider(api, const AddEditTaskScreen()),
      );

      await tester.enterText(find.byType(TextFormField), 'Keep this text');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pumpAndSettle();

      expect(find.text('Add Task'), findsOneWidget);
      expect(find.text('Server down'), findsOneWidget);
      expect(find.text('Keep this text'), findsOneWidget);
    });

    testWidgets('shows loading state and prevents duplicate submissions', (
      WidgetTester tester,
    ) async {
      final completer = Completer<TaskModel>();
      final api = _MockAddEditApiService()
        ..onCreateTask = (_) => completer.future;

      await tester.pumpWidget(
        _wrapWithProvider(api, const AddEditTaskScreen()),
      );

      await tester.enterText(find.byType(TextFormField), 'Submit once');
      await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
      await tester.pump();

      expect(find.text('Creating...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Attempt duplicate tap while request is in flight.
      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(api.createCalls, 1);

      completer.complete(
        const TaskModel(id: 201, userId: 1, title: 'Submit once'),
      );
      await tester.pumpAndSettle();
    });
  });
}
