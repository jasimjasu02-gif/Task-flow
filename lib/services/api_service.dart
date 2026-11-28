import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/task_model.dart';

/// Exception thrown when an API request fails or returns an invalid response.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() {
    if (statusCode != null) {
      return 'ApiException($statusCode): $message';
    }
    return 'ApiException: $message';
  }
}

/// REST API client for managing tasks via JSONPlaceholder.
///
/// Note: JSONPlaceholder is a mock REST API; `POST`, `PUT`, and `DELETE`
/// requests return simulated responses and do not persist changes on the
/// server. Callers must update local application state from the returned
/// values.
class ApiService {
  ApiService({
    http.Client? client,
    Duration timeout = _defaultTimeout,
  })  : _client = client ?? http.Client(),
        _timeout = timeout;

  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
  static const Duration _defaultTimeout = Duration(seconds: 15);
  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json; charset=UTF-8',
    'Accept': 'application/json',
  };

  final http.Client _client;
  final Duration _timeout;

  /// Fetches up to 20 tasks from `GET /todos?_limit=20`.
  Future<List<TaskModel>> getTasks() {
    final uri = Uri.parse('$baseUrl/todos?_limit=20');

    return _executeRequest('loading tasks', () async {
      final response = await _client
          .get(uri, headers: _jsonHeaders)
          .timeout(_timeout);

      _ensureSuccessStatus(response, 'Failed to load tasks');

      final decoded = _decodeJson(response.body);
      if (decoded is! List) {
        throw const ApiException('Expected a JSON list of tasks.');
      }

      return decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const ApiException('Invalid task item format in response.');
        }
        return TaskModel.fromJson(item);
      }).toList();
    });
  }

  /// Creates a new task via `POST /todos` and returns the created [TaskModel].
  Future<TaskModel> createTask(TaskModel task) {
    final uri = Uri.parse('$baseUrl/todos');

    return _executeRequest('creating task', () async {
      final response = await _client
          .post(
            uri,
            headers: _jsonHeaders,
            body: jsonEncode(task.toJson()),
          )
          .timeout(_timeout);

      _ensureSuccessStatus(response, 'Failed to create task');

      final decoded = _decodeJsonMap(response.body);
      return TaskModel.fromJson(decoded);
    });
  }

  /// Updates an existing task via `PUT /todos/{id}` and returns the updated [TaskModel].
  Future<TaskModel> updateTask(TaskModel task) {
    final taskId = task.id;
    if (taskId == null) {
      throw const ApiException('Cannot update a task without an id.');
    }

    final uri = Uri.parse('$baseUrl/todos/$taskId');

    return _executeRequest('updating task', () async {
      final response = await _client
          .put(
            uri,
            headers: _jsonHeaders,
            body: jsonEncode(task.toJson()),
          )
          .timeout(_timeout);

      _ensureSuccessStatus(response, 'Failed to update task');

      final decoded = _decodeJsonMap(response.body);
      return TaskModel.fromJson(decoded);
    });
  }

  /// Deletes a task by [id] via `DELETE /todos/{id}`.
  Future<void> deleteTask(int id) {
    final uri = Uri.parse('$baseUrl/todos/$id');

    return _executeRequest('deleting task', () async {
      final response = await _client
          .delete(uri, headers: _jsonHeaders)
          .timeout(_timeout);

      _ensureSuccessStatus(response, 'Failed to delete task');
    });
  }

  /// Releases resources held by the underlying HTTP client.
  void dispose() {
    _client.close();
  }

  Future<T> _executeRequest<T>(
    String action,
    Future<T> Function() request,
  ) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Request timed out while $action.');
    } on FormatException catch (e) {
      throw ApiException('Invalid response format while $action: ${e.message}');
    } on http.ClientException catch (e) {
      throw ApiException('Network error while $action: ${e.message}');
    } catch (e) {
      throw ApiException('Unexpected error while $action: $e');
    }
  }

  void _ensureSuccessStatus(http.Response response, String contextMessage) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        '$contextMessage (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
  }

  dynamic _decodeJson(String body) {
    if (body.trim().isEmpty) {
      throw const FormatException('Empty response body.');
    }
    return jsonDecode(body);
  }

  Map<String, dynamic> _decodeJsonMap(String body) {
    final decoded = _decodeJson(body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Expected a JSON object in response.');
    }
    return decoded;
  }
}
