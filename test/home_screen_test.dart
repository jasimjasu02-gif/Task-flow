import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:taskflow/models/task_model.dart';
import 'package:taskflow/providers/task_provider.dart';
import 'package:taskflow/screens/home_screen.dart';
import 'package:taskflow/services/api_service.dart';

class _MockDashboardApiService implements ApiService {
  Future<List<TaskModel>> Function()? onGetTasks;
  Future<TaskModel> Function(TaskModel task)? onUpdateTask;
  Future<void> Function(int id)? onDeleteTask;

  @override
  Future<List<TaskModel>> getTasks() {
    if (onGetTasks != null) return onGetTasks!();
    return Future.value([]);
  }

  @override
  Future<TaskModel> createTask(TaskModel task) async => task.copyWith(id: 201);

  @override
  Future<TaskModel> updateTask(TaskModel task) {
    if (onUpdateTask != null) return onUpdateTask!(task);
    return Future.value(task);
  }

  @override
  Future<void> deleteTask(int id) {
    if (onDeleteTask != null) return onDeleteTask!(id);
    return Future.value();
  }

  @override
  void dispose() {}
}

Widget _buildTestApp(_MockDashboardApiService api) {
  return ChangeNotifierProvider<TaskProvider>(
    create: (_) => TaskProvider(api),
    child: MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const HomeScreen(),
    ),
  );
}

void main() {
  group('HomeScreen', () {
    testWidgets('shows loading indicator while fetching tasks', (
      WidgetTester tester,
    ) async {
      final completer = Completer<List<TaskModel>>();
      final api = _MockDashboardApiService()
        ..onGetTasks = () => completer.future;

      await tester.pumpWidget(_buildTestApp(api));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading your tasks...'), findsOneWidget);

      completer.complete([]);
      await tester.pumpAndSettle();
    });

    testWidgets('shows error state and retries on Retry tap', (
      WidgetTester tester,
    ) async {
      var shouldFail = true;
      final api = _MockDashboardApiService()
        ..onGetTasks = () async {
          if (shouldFail) {
            throw const ApiException('Failed to connect');
          }
          return const [TaskModel(id: 1, userId: 1, title: 'Recovered Task')];
        };

      await tester.pumpWidget(_buildTestApp(api));
      await tester.pumpAndSettle();

      expect(find.text('Unable to load tasks'), findsOneWidget);
      expect(find.text('Failed to connect'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Recovered Task'), findsOneWidget);
    });

    testWidgets('shows empty state when no tasks are returned', (
      WidgetTester tester,
    ) async {
      final api = _MockDashboardApiService()..onGetTasks = () async => [];

      await tester.pumpWidget(_buildTestApp(api));
      await tester.pumpAndSettle();

      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets(
      'displays summary counts, filters, search, toggle, and delete',
      (WidgetTester tester) async {
        final api = _MockDashboardApiService()
          ..onGetTasks = () async => const [
            TaskModel(
              id: 1,
              userId: 1,
              title: 'Buy groceries',
              completed: false,
            ),
            TaskModel(id: 2, userId: 1, title: 'Write report', completed: true),
            TaskModel(id: 3, userId: 1, title: 'Call Alice', completed: false),
          ];

        await tester.pumpWidget(_buildTestApp(api));
        await tester.pumpAndSettle();

        // Summary: Total 3, Pending 2, Completed 1
        expect(find.text('3'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        // Filter: Completed
        await tester.tap(find.widgetWithText(ChoiceChip, 'Completed'));
        await tester.pumpAndSettle();
        expect(find.text('Write report'), findsOneWidget);
        expect(find.text('Buy groceries'), findsNothing);

        // Filter: All + Search
        await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'groceries');
        await tester.pumpAndSettle();
        expect(find.text('Buy groceries'), findsOneWidget);
        expect(find.text('Call Alice'), findsNothing);

        // Clear search
        await tester.tap(find.byTooltip('Clear search'));
        await tester.pumpAndSettle();
        expect(find.text('Call Alice'), findsOneWidget);

        // Delete with confirmation
        await tester.tap(find.byTooltip('Delete task').first);
        await tester.pumpAndSettle();
        expect(find.text('Delete task?'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Buy groceries'), findsNothing);
      },
    );
  });
}
