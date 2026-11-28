import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/models/task_model.dart';
import 'package:taskflow/providers/task_provider.dart';
import 'package:taskflow/services/api_service.dart';

class MockApiService implements ApiService {
  Future<List<TaskModel>> Function()? onGetTasks;
  Future<TaskModel> Function(TaskModel task)? onCreateTask;
  Future<TaskModel> Function(TaskModel task)? onUpdateTask;
  Future<void> Function(int id)? onDeleteTask;

  int createCallCount = 0;

  @override
  Future<List<TaskModel>> getTasks() {
    if (onGetTasks != null) return onGetTasks!();
    return Future.value([]);
  }

  @override
  Future<TaskModel> createTask(TaskModel task) {
    createCallCount++;
    if (onCreateTask != null) return onCreateTask!(task);
    return Future.value(task.copyWith(id: 201));
  }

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

void main() {
  late MockApiService mockApi;
  late TaskProvider provider;

  setUp(() {
    mockApi = MockApiService();
    provider = TaskProvider(mockApi);
  });

  group('TaskProvider', () {
    test('initial state is empty and idle', () {
      expect(provider.tasks, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.isSubmitting, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('fetchTasks loads tasks and updates loading state', () async {
      final fetched = [
        const TaskModel(id: 1, userId: 1, title: 'Task 1'),
        const TaskModel(id: 2, userId: 1, title: 'Task 2', completed: true),
      ];
      mockApi.onGetTasks = () async => fetched;

      final loadingStates = <bool>[];
      provider.addListener(() => loadingStates.add(provider.isLoading));

      await provider.fetchTasks();

      expect(provider.tasks, fetched);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(loadingStates, [true, false]);
    });

    test(
      'fetchTasks sets errorMessage and preserves existing tasks on failure',
      () async {
        mockApi.onGetTasks = () async => [
          const TaskModel(id: 1, userId: 1, title: 'Existing'),
        ];
        await provider.fetchTasks();

        mockApi.onGetTasks = () async =>
            throw const ApiException('Network error');
        await provider.fetchTasks();

        expect(provider.tasks, hasLength(1));
        expect(provider.tasks.first.title, 'Existing');
        expect(provider.errorMessage, 'Network error');
        expect(provider.isLoading, isFalse);
      },
    );

    test('addTask adds returned task on success', () async {
      mockApi.onCreateTask = (task) async => task.copyWith(id: 201);

      final result = await provider.addTask(
        const TaskModel(userId: 1, title: 'New Task'),
      );

      expect(result, isTrue);
      expect(provider.tasks, hasLength(1));
      expect(provider.tasks.first.id, 201);
      expect(provider.tasks.first.title, 'New Task');
      expect(provider.isSubmitting, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('addTask does not modify local tasks on failure', () async {
      mockApi.onCreateTask = (_) async =>
          throw const ApiException('Create failed');

      final result = await provider.addTask(
        const TaskModel(userId: 1, title: 'Failing Task'),
      );

      expect(result, isFalse);
      expect(provider.tasks, isEmpty);
      expect(provider.errorMessage, 'Create failed');
      expect(provider.isSubmitting, isFalse);
    });

    test('editTask updates matching task on success', () async {
      mockApi.onGetTasks = () async => [
        const TaskModel(id: 1, userId: 1, title: 'Old Title'),
        const TaskModel(id: 2, userId: 1, title: 'Other Task'),
      ];
      await provider.fetchTasks();

      mockApi.onUpdateTask = (task) async => task;
      final result = await provider.editTask(
        const TaskModel(id: 1, userId: 1, title: 'Updated Title'),
      );

      expect(result, isTrue);
      expect(provider.tasks.first.title, 'Updated Title');
      expect(provider.tasks.last.title, 'Other Task');
      expect(provider.errorMessage, isNull);
    });

    test('editTask preserves local tasks on failure', () async {
      mockApi.onGetTasks = () async => [
        const TaskModel(id: 1, userId: 1, title: 'Original'),
      ];
      await provider.fetchTasks();

      mockApi.onUpdateTask = (_) async =>
          throw const ApiException('Update failed');
      final result = await provider.editTask(
        const TaskModel(id: 1, userId: 1, title: 'Should Not Apply'),
      );

      expect(result, isFalse);
      expect(provider.tasks.first.title, 'Original');
      expect(provider.errorMessage, 'Update failed');
    });

    test('deleteTask removes task on success', () async {
      mockApi.onGetTasks = () async => [
        const TaskModel(id: 1, userId: 1, title: 'Keep'),
        const TaskModel(id: 2, userId: 1, title: 'Delete'),
      ];
      await provider.fetchTasks();

      final result = await provider.deleteTask(2);

      expect(result, isTrue);
      expect(provider.tasks, hasLength(1));
      expect(provider.tasks.first.id, 1);
      expect(provider.errorMessage, isNull);
    });

    test('deleteTask keeps task in list on failure', () async {
      mockApi.onGetTasks = () async => [
        const TaskModel(id: 1, userId: 1, title: 'Keep'),
      ];
      await provider.fetchTasks();

      mockApi.onDeleteTask = (_) async =>
          throw const ApiException('Delete failed');
      final result = await provider.deleteTask(1);

      expect(result, isFalse);
      expect(provider.tasks, hasLength(1));
      expect(provider.errorMessage, 'Delete failed');
    });

    test(
      'toggleTaskCompletion toggles completed status via updateTask',
      () async {
        const task = TaskModel(
          id: 1,
          userId: 1,
          title: 'Toggle me',
          completed: false,
        );
        mockApi.onGetTasks = () async => [task];
        await provider.fetchTasks();

        mockApi.onUpdateTask = (updated) async => updated;
        final result = await provider.toggleTaskCompletion(task);

        expect(result, isTrue);
        expect(provider.tasks.first.completed, isTrue);
      },
    );

    test('prevents duplicate submissions while isSubmitting is true', () async {
      final completer = Completer<TaskModel>();
      mockApi.onCreateTask = (_) => completer.future;

      final firstCall = provider.addTask(
        const TaskModel(userId: 1, title: 'First'),
      );
      expect(provider.isSubmitting, isTrue);

      final duplicateResult = await provider.addTask(
        const TaskModel(userId: 1, title: 'Duplicate'),
      );
      expect(duplicateResult, isFalse);
      expect(mockApi.createCallCount, 1);

      completer.complete(const TaskModel(id: 201, userId: 1, title: 'First'));
      expect(await firstCall, isTrue);
      expect(provider.isSubmitting, isFalse);
    });
  });
}
