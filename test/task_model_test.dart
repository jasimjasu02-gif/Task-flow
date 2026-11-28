import 'package:flutter_test/flutter_test.dart';

import 'package:taskflow/models/task_model.dart';

void main() {
  group('TaskModel', () {
    test('fromJson parses valid JSON', () {
      final task = TaskModel.fromJson({
        'id': 1,
        'userId': 2,
        'title': 'Write unit tests',
        'completed': true,
      });

      expect(task.id, 1);
      expect(task.userId, 2);
      expect(task.title, 'Write unit tests');
      expect(task.completed, isTrue);
    });

    test('fromJson throws FormatException on invalid userId or title', () {
      expect(
        () => TaskModel.fromJson({'id': 1, 'title': 'Missing userId'}),
        throwsFormatException,
      );
      expect(
        () => TaskModel.fromJson({'id': 1, 'userId': 1}),
        throwsFormatException,
      );
    });

    test('toJson omits null id and includes all fields when present', () {
      const unsaved = TaskModel(userId: 1, title: 'Draft task');
      expect(unsaved.toJson(), {
        'userId': 1,
        'title': 'Draft task',
        'completed': false,
      });

      const saved = TaskModel(
        id: 10,
        userId: 1,
        title: 'Saved task',
        completed: true,
      );
      expect(saved.toJson(), {
        'id': 10,
        'userId': 1,
        'title': 'Saved task',
        'completed': true,
      });
    });

    test('copyWith returns updated copy without mutating original', () {
      const original = TaskModel(
        id: 5,
        userId: 1,
        title: 'Original',
        completed: false,
      );
      final updated = original.copyWith(title: 'Updated', completed: true);

      expect(updated.id, 5);
      expect(updated.userId, 1);
      expect(updated.title, 'Updated');
      expect(updated.completed, isTrue);
      expect(original.title, 'Original');
      expect(original.completed, isFalse);
    });
  });
}
