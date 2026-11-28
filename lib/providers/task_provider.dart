import 'package:flutter/foundation.dart';

import '../models/task_model.dart';
import '../services/api_service.dart';

/// Manages task list state and coordinates CRUD operations with [ApiService].
class TaskProvider extends ChangeNotifier {
  TaskProvider(this._apiService);

  final ApiService _apiService;

  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  /// Unmodifiable view of the current tasks.
  List<TaskModel> get tasks => List.unmodifiable(_tasks);

  /// Whether the initial or refresh fetch is currently in progress.
  bool get isLoading => _isLoading;

  /// Whether a create, update, or delete operation is currently in progress.
  bool get isSubmitting => _isSubmitting;

  /// Latest error message from a failed operation, or `null` if none.
  String? get errorMessage => _errorMessage;

  /// Fetches tasks from the API and replaces the local list on success.
  Future<void> fetchTasks() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _apiService.getTasks();
    } catch (e) {
      _errorMessage = _formatError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Creates a task via the API and adds the returned task to the local list.
  Future<bool> addTask(TaskModel task) {
    return _runSubmission(() async {
      final createdTask = await _apiService.createTask(task);
      _tasks = [createdTask, ..._tasks];
    });
  }

  /// Updates a task via the API and replaces the matching item in the local list.
  Future<bool> editTask(TaskModel task) {
    return _runSubmission(() async {
      final updatedTask = await _apiService.updateTask(task);
      _tasks = [
        for (final existing in _tasks)
          if (existing.id == updatedTask.id) updatedTask else existing,
      ];
    });
  }

  /// Deletes a task by [id] via the API and removes it from the local list.
  Future<bool> deleteTask(int id) {
    return _runSubmission(() async {
      await _apiService.deleteTask(id);
      _tasks = _tasks.where((task) => task.id != id).toList();
    });
  }

  /// Toggles [task.completed] via the update API and updates local state.
  Future<bool> toggleTaskCompletion(TaskModel task) {
    return editTask(task.copyWith(completed: !task.completed));
  }

  Future<bool> _runSubmission(Future<void> Function() operation) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await operation();
      return true;
    } catch (e) {
      _errorMessage = _formatError(e);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _formatError(Object error) {
    if (error is ApiException) {
      return error.message;
    }
    return error.toString();
  }
}
