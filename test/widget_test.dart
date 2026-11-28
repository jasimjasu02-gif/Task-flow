import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/main.dart';
import 'package:taskflow/models/task_model.dart';
import 'package:taskflow/services/api_service.dart';

class _StubApiService implements ApiService {
  @override
  Future<List<TaskModel>> getTasks() async => const [
        TaskModel(id: 1, userId: 1, title: 'Sample Task'),
      ];

  @override
  Future<TaskModel> createTask(TaskModel task) async => task.copyWith(id: 2);

  @override
  Future<TaskModel> updateTask(TaskModel task) async => task;

  @override
  Future<void> deleteTask(int id) async {}

  @override
  void dispose() {}
}

void main() {
  testWidgets('TaskFlowApp renders HomeScreen dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(TaskFlowApp(apiService: _StubApiService()));
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(find.text('Manage your day'), findsOneWidget);
    expect(find.text('Sample Task'), findsOneWidget);
  });
}
