import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:taskflow/models/task_model.dart';
import 'package:taskflow/services/api_service.dart';

void main() {
  group('ApiService', () {
    test('getTasks returns parsed list on HTTP 200', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), '${ApiService.baseUrl}/todos?_limit=20');
        return http.Response(
          jsonEncode([
            {'id': 1, 'userId': 1, 'title': 'Task 1', 'completed': false},
            {'id': 2, 'userId': 1, 'title': 'Task 2', 'completed': true},
          ]),
          200,
        );
      });

      final service = ApiService(client: client);
      final tasks = await service.getTasks();

      expect(tasks, hasLength(2));
      expect(tasks.first.title, 'Task 1');
      expect(tasks.last.completed, isTrue);
    });

    test('createTask posts JSON and returns created TaskModel', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), '${ApiService.baseUrl}/todos');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['title'], 'New Task');
        return http.Response(
          jsonEncode({
            'id': 201,
            'userId': 1,
            'title': 'New Task',
            'completed': false,
          }),
          201,
        );
      });

      final service = ApiService(client: client);
      final created = await service.createTask(
        const TaskModel(userId: 1, title: 'New Task'),
      );

      expect(created.id, 201);
      expect(created.title, 'New Task');
    });

    test(
      'updateTask sends PUT to /todos/{id} and returns updated TaskModel',
      () async {
        final client = MockClient((request) async {
          expect(request.method, 'PUT');
          expect(request.url.toString(), '${ApiService.baseUrl}/todos/7');
          return http.Response(
            jsonEncode({
              'id': 7,
              'userId': 1,
              'title': 'Updated Task',
              'completed': true,
            }),
            200,
          );
        });

        final service = ApiService(client: client);
        final updated = await service.updateTask(
          const TaskModel(
            id: 7,
            userId: 1,
            title: 'Updated Task',
            completed: true,
          ),
        );

        expect(updated.id, 7);
        expect(updated.completed, isTrue);
      },
    );

    test('updateTask throws ApiException when task id is null', () async {
      final service = ApiService(
        client: MockClient((_) async => http.Response('', 200)),
      );

      await expectLater(
        () => service.updateTask(const TaskModel(userId: 1, title: 'No ID')),
        throwsA(isA<ApiException>()),
      );
    });

    test('deleteTask sends DELETE to /todos/{id}', () async {
      final client = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.toString(), '${ApiService.baseUrl}/todos/3');
        return http.Response('{}', 200);
      });

      final service = ApiService(client: client);
      await service.deleteTask(3);
    });

    test('throws ApiException on non-2xx HTTP status', () async {
      final client = MockClient(
        (_) async => http.Response('Server Error', 500),
      );
      final service = ApiService(client: client);

      await expectLater(
        service.getTasks,
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });

    test('throws ApiException on timeout', () async {
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        return http.Response('[]', 200);
      });
      final service = ApiService(
        client: client,
        timeout: const Duration(milliseconds: 10),
      );

      await expectLater(service.getTasks, throwsA(isA<ApiException>()));
    });
  });
}
