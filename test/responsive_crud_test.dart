import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:taskflow/models/task_model.dart';
import 'package:taskflow/providers/task_provider.dart';
import 'package:taskflow/screens/add_edit_task_screen.dart';
import 'package:taskflow/screens/home_screen.dart';
import 'package:taskflow/services/api_service.dart';

class _CrudMockApiService implements ApiService {
  final List<String> calls = [];

  @override
  Future<List<TaskModel>> getTasks() async {
    calls.add('GET');
    return const [
      TaskModel(
        id: 1,
        userId: 1,
        title:
            'A very long task title that should wrap cleanly across mobile, tablet, and desktop layouts without overflowing',
        completed: false,
      ),
      TaskModel(
        id: 2,
        userId: 1,
        title: 'Completed sample task',
        completed: true,
      ),
    ];
  }

  @override
  Future<TaskModel> createTask(TaskModel task) async {
    calls.add('POST');
    return task.copyWith(id: 201);
  }

  @override
  Future<TaskModel> updateTask(TaskModel task) async {
    calls.add('PUT:${task.id}');
    return task;
  }

  @override
  Future<void> deleteTask(int id) async {
    calls.add('DELETE:$id');
  }

  @override
  void dispose() {}
}

Widget _buildApp(_CrudMockApiService api, Widget home) {
  return ChangeNotifierProvider<TaskProvider>(
    create: (_) => TaskProvider(api),
    child: MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: home,
    ),
  );
}

void main() {
  group('Responsive layout audit', () {
    for (final width in [360.0, 390.0, 768.0, 1366.0]) {
      testWidgets('HomeScreen renders without overflow at ${width}px width', (
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _CrudMockApiService();
        await tester.pumpWidget(_buildApp(api, const HomeScreen()));
        await tester.pumpAndSettle();

        expect(find.text('TaskFlow'), findsOneWidget);
        expect(find.text('Completed sample task'), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (width >= 1366.0) {
          final taskCardRect = tester.getRect(
            find.text('Completed sample task'),
          );
          expect(taskCardRect.left, greaterThan(100));
        }
      });

      testWidgets(
        'AddEditTaskScreen renders without overflow at ${width}px width',
        (WidgetTester tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final api = _CrudMockApiService();
          await tester.pumpWidget(
            _buildApp(
              api,
              const AddEditTaskScreen(
                task: TaskModel(
                  id: 1,
                  userId: 1,
                  title: 'Responsive form test',
                  completed: false,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Edit Task'), findsOneWidget);
          expect(find.text('Save Changes'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Complete CRUD flow integration', () {
    testWidgets(
      'verifies Read, Create, Update, Toggle, and Delete end-to-end',
      (WidgetTester tester) async {
        final api = _CrudMockApiService();
        await tester.pumpWidget(_buildApp(api, const HomeScreen()));
        await tester.pumpAndSettle();

        // 1. READ
        expect(api.calls, contains('GET'));
        expect(find.text('Completed sample task'), findsOneWidget);

        // 2. CREATE
        await tester.tap(find.byTooltip('Add Task'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'CRUD Created Task');
        await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
        await tester.pumpAndSettle();

        expect(api.calls, contains('POST'));
        expect(find.text('CRUD Created Task'), findsOneWidget);

        // 3. UPDATE (Edit title)
        await tester.tap(find.byTooltip('Edit task').first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'CRUD Updated Task');
        await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
        await tester.pumpAndSettle();

        expect(api.calls, contains('PUT:201'));
        expect(find.text('CRUD Updated Task'), findsOneWidget);

        // 4. UPDATE (Toggle completion)
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();
        expect(api.calls.where((c) => c == 'PUT:201'), hasLength(2));

        // 5. DELETE
        await tester.tap(find.byTooltip('Delete task').first);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();

        expect(api.calls, contains('DELETE:201'));
        expect(find.text('CRUD Updated Task'), findsNothing);
      },
    );
  });
}
