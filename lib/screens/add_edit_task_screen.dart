import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task_model.dart';
import '../providers/task_provider.dart';

/// Screen for creating a new task or editing an existing [TaskModel].
class AddEditTaskScreen extends StatefulWidget {
  const AddEditTaskScreen({super.key, this.task});

  /// Task to edit. When `null`, the screen operates in Add Task mode.
  final TaskModel? task;

  bool get isEditing => task != null;

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final FocusNode _titleFocusNode;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _titleFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Task title is required.';
    }
    if (trimmed.length < 3) {
      return 'Task title must be at least 3 characters.';
    }
    if (trimmed.length > 100) {
      return 'Task title cannot exceed 100 characters.';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    final provider = context.read<TaskProvider>();
    if (provider.isSubmitting) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _submitError = null);

    final trimmedTitle = _titleController.text.trim();
    final bool success;

    if (widget.isEditing) {
      final updatedTask = widget.task!.copyWith(title: trimmedTitle);
      success = await provider.editTask(updatedTask);
    } else {
      final newTask = TaskModel(
        userId: 1,
        title: trimmedTitle,
        completed: false,
      );
      success = await provider.addTask(newTask);
    }

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitError =
            provider.errorMessage ?? 'Unable to save task. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSubmitting = context.select<TaskProvider, bool>(
      (provider) => provider.isSubmitting,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(widget.isEditing ? 'Edit Task' : 'Add Task'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTabletOrDesktop = constraints.maxWidth >= 600;
            final horizontalPadding = isTabletOrDesktop ? 32.0 : 20.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 24,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.isEditing
                              ? 'Update task details'
                              : 'Create a new task',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.isEditing
                              ? 'Modify the task title below. Completion status will be preserved.'
                              : 'Enter a clear, concise title for your task.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Semantics(
                          label: 'Task Title',
                          textField: true,
                          child: TextFormField(
                            controller: _titleController,
                            focusNode: _titleFocusNode,
                            enabled: !isSubmitting,
                            autofocus: !widget.isEditing,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _handleSubmit(),
                            validator: _validateTitle,
                            decoration: InputDecoration(
                              labelText: 'Task Title',
                              hintText: 'e.g., Prepare sprint review notes',
                              prefixIcon: const Icon(Icons.task_alt_rounded),
                              filled: true,
                              fillColor:
                                  theme.colorScheme.surfaceContainerLowest,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: theme.colorScheme.primary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (widget.isEditing) ...[
                          const SizedBox(height: 16),
                          _TaskStatusInfo(completed: widget.task!.completed),
                        ],
                        if (_submitError != null) ...[
                          const SizedBox(height: 16),
                          _SubmitErrorBanner(message: _submitError!),
                        ],
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: isSubmitting ? null : _handleSubmit,
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: isSubmitting
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: theme.colorScheme.onPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        widget.isEditing
                                            ? 'Updating...'
                                            : 'Creating...',
                                      ),
                                    ],
                                  )
                                : Text(
                                    widget.isEditing
                                        ? 'Save Changes'
                                        : 'Create Task',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TaskStatusInfo extends StatelessWidget {
  const _TaskStatusInfo({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = completed
        ? Colors.green.shade700
        : theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            completed
                ? Icons.check_circle_outline_rounded
                : Icons.pending_actions_rounded,
            size: 20,
            color: statusColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Status: ${completed ? 'Completed' : 'Pending'} (preserved)',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmitErrorBanner extends StatelessWidget {
  const _SubmitErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
