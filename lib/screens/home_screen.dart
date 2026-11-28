import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/task_card.dart';
import '../widgets/task_summary_card.dart';
import 'add_edit_task_screen.dart';

/// Filter options for the dashboard task list.
enum TaskFilter { all, pending, completed }

/// Main TaskFlow dashboard displaying summary metrics, search/filter controls,
/// and the task list.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  TaskFilter _selectedFilter = TaskFilter.all;
  bool _hasInitializedFetch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasInitializedFetch) return;
      _hasInitializedFetch = true;
      context.read<TaskProvider>().fetchTasks();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TaskModel> _applyFilters(List<TaskModel> tasks) {
    final query = _searchQuery.trim().toLowerCase();

    return tasks.where((task) {
      final matchesFilter = switch (_selectedFilter) {
        TaskFilter.all => true,
        TaskFilter.pending => !task.completed,
        TaskFilter.completed => task.completed,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      return task.title.toLowerCase().contains(query);
    }).toList();
  }

  void _clearSearchAndFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedFilter = TaskFilter.all;
    });
  }

  Future<void> _handleToggleCompletion(TaskModel task) async {
    final provider = context.read<TaskProvider>();
    final success = await provider.toggleTaskCompletion(task);
    if (!mounted) return;
    if (!success && provider.errorMessage != null) {
      _showFeedbackSnackBar(provider.errorMessage!, isError: true);
    }
  }

  Future<void> _handleEditTask(TaskModel task) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AddEditTaskScreen(task: task),
      ),
    );
    if (saved == true && mounted) {
      _showFeedbackSnackBar('Task updated successfully');
    }
  }

  Future<void> _handleDeleteWithConfirmation(TaskModel task) async {
    final taskId = task.id;
    if (taskId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Delete task?'),
          content: Text(
            'Are you sure you want to delete "${task.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<TaskProvider>();
    final success = await provider.deleteTask(taskId);
    if (!mounted) return;

    if (success) {
      _showFeedbackSnackBar('Task deleted');
    } else if (provider.errorMessage != null) {
      _showFeedbackSnackBar(provider.errorMessage!, isError: true);
    }
  }

  Future<void> _onAddTaskPressed() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const AddEditTaskScreen(),
      ),
    );
    if (saved == true && mounted) {
      _showFeedbackSnackBar('Task added successfully');
    }
  }

  void _showFeedbackSnackBar(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onAddTaskPressed,
        tooltip: 'Add Task',
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Task'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isTabletOrDesktop = width >= 600;
            final horizontalPadding = isTabletOrDesktop ? 24.0 : 16.0;

            return Consumer<TaskProvider>(
              builder: (context, provider, _) {
                final allTasks = provider.tasks;
                final totalCount = allTasks.length;
                final completedCount =
                    allTasks.where((task) => task.completed).length;
                final pendingCount = totalCount - completedCount;
                final filteredTasks = _applyFilters(allTasks);

                return RefreshIndicator(
                  onRefresh: provider.fetchTasks,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 920),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              20,
                              horizontalPadding,
                              12,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const _DashboardHeader(),
                                  const SizedBox(height: 20),
                                  TaskSummarySection(
                                    totalCount: totalCount,
                                    completedCount: completedCount,
                                    pendingCount: pendingCount,
                                  ),
                                  const SizedBox(height: 20),
                                  _SearchField(
                                    controller: _searchController,
                                    query: _searchQuery,
                                    onChanged: (value) {
                                      setState(() => _searchQuery = value);
                                    },
                                    onClear: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  _FilterChipsBar(
                                    selectedFilter: _selectedFilter,
                                    onSelected: (filter) {
                                      setState(() => _selectedFilter = filter);
                                    },
                                  ),
                                  if (provider.errorMessage != null &&
                                      allTasks.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    _InlineErrorBanner(
                                      message: provider.errorMessage!,
                                      onRetry: provider.fetchTasks,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          _buildTaskListSliver(
                            provider: provider,
                            filteredTasks: filteredTasks,
                            horizontalPadding: horizontalPadding,
                            isTabletOrDesktop: isTabletOrDesktop,
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 88),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildTaskListSliver({
    required TaskProvider provider,
    required List<TaskModel> filteredTasks,
    required double horizontalPadding,
    required bool isTabletOrDesktop,
  }) {
    if (provider.isLoading && provider.tasks.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Loading your tasks...'),
              ],
            ),
          ),
        ),
      );
    }

    if (provider.errorMessage != null && provider.tasks.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: Theme.of(context).colorScheme.error,
          title: 'Unable to load tasks',
          message: provider.errorMessage!,
          actionLabel: 'Retry',
          onAction: provider.fetchTasks,
        ),
      );
    }

    if (filteredTasks.isEmpty) {
      final hasActiveFilter =
          _searchQuery.trim().isNotEmpty || _selectedFilter != TaskFilter.all;

      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: hasActiveFilter
              ? Icons.search_off_rounded
              : Icons.task_alt_rounded,
          title: hasActiveFilter ? 'No matching tasks' : 'No tasks yet',
          message: hasActiveFilter
              ? 'Try adjusting your search query or filter.'
              : 'Tap "+ Add Task" to create your first task.',
          actionLabel: hasActiveFilter ? 'Clear filters' : null,
          onAction: hasActiveFilter ? _clearSearchAndFilters : null,
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 4,
      ),
      sliver: SliverList.separated(
        itemCount: filteredTasks.length,
        separatorBuilder: (_, _) =>
            SizedBox(height: isTabletOrDesktop ? 14 : 10),
        itemBuilder: (context, index) {
          final task = filteredTasks[index];
          return TaskCard(
            key: ValueKey(task.id ?? '${task.title}_$index'),
            task: task,
            isBusy: provider.isSubmitting,
            onToggleComplete: () => _handleToggleCompletion(task),
            onEdit: () => _handleEditTask(task),
            onDelete: () => _handleDeleteWithConfirmation(task),
          );
        },
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.check_rounded,
            color: theme.colorScheme.onPrimary,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TaskFlow',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                'Manage your day',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Semantics(
          label: 'User profile',
          child: CircleAvatar(
            radius: 22,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.person_outline_rounded,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: 'Search tasks by title',
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search tasks by title...',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear search',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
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
    );
  }
}

class _FilterChipsBar extends StatelessWidget {
  const _FilterChipsBar({
    required this.selectedFilter,
    required this.onSelected,
  });

  final TaskFilter selectedFilter;
  final ValueChanged<TaskFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildChip('All', TaskFilter.all),
        _buildChip('Pending', TaskFilter.pending),
        _buildChip('Completed', TaskFilter.completed),
      ],
    );
  }

  Widget _buildChip(String label, TaskFilter filter) {
    return ChoiceChip(
      label: Text(label),
      selected: selectedFilter == filter,
      onSelected: (_) => onSelected(filter),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(16),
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
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
