import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../../../core/theme.dart';
import 'providers.dart';

final _selectedCourseIdProvider = StateProvider<int?>((ref) => null);

class CareerScreen extends ConsumerWidget {
  const CareerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(careerProvider);
    final selectedId = ref.watch(_selectedCourseIdProvider);
    
    // Default to first course if none selected
    final course = selectedId == null 
        ? (courses.isEmpty ? null : courses.first)
        : courses.firstWhere((c) => c.id == selectedId, orElse: () => courses.first);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Career Catalyst'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Add New Skill',
            onPressed: () => _showAddCourseDialog(context, ref),
          ),
          IconButton(
            icon: Icon(Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode
                : Icons.dark_mode),
            onPressed: () {
              final current = ref.read(themeModeProvider);
              ref.read(themeModeProvider.notifier).state =
                  current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (courses.length > 1)
              SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final c = courses[index];
                    final isSelected = c.id == course?.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c.title),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) ref.read(_selectedCourseIdProvider.notifier).state = c.id;
                        },
                      ),
                    );
                  },
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: course == null
                    ? const Center(child: Text('No active course'))
                    : Column(
                        children: [
                          _GlassCourseHeader(course: course),
                          const SizedBox(height: 14),
                          Expanded(
                            child: _TaskTimeline(
                              course: course,
                              onToggle: (taskId) => ref
                                  .read(careerProvider.notifier)
                                  .toggleTask(courseId: course.id, taskId: taskId),
                              onAddTask: () => _showAddTaskDialog(context, ref, course.id),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCourseDialog(BuildContext context, WidgetRef ref) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Skill Path'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Skill Title (e.g. Python)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty) {
                ref.read(careerProvider.notifier).addCourse(
                      titleController.text,
                      descController.text,
                    );
                Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context, WidgetRef ref, int courseId) {
    final titleController = TextEditingController();
    final minController = TextEditingController(text: '30');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Task Title'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minController,
              decoration: const InputDecoration(labelText: 'Est. Minutes'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty) {
                ref.read(careerProvider.notifier).addTask(
                      courseId: courseId,
                      title: titleController.text,
                      minutes: int.tryParse(minController.text) ?? 30,
                    );
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _GlassCourseHeader extends StatelessWidget {
  const _GlassCourseHeader({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progressLabel = '${(course.progress * 100).round()}%';

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Theme.of(context).colorScheme.onSurface.withAlpha(15),
            border: Border.all(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(26),
                width: 1),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      course.title,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    progressLabel,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                course.description,
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(184),
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: course.progress,
                  minHeight: 10,
                  backgroundColor: Theme.of(context).colorScheme.onSurface.withAlpha(20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskTimeline extends StatelessWidget {
  const _TaskTimeline({
    required this.course,
    required this.onToggle,
    required this.onAddTask,
  });

  final Course course;
  final void Function(int taskId) onToggle;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Theme.of(context).colorScheme.onSurface.withAlpha(10),
            border: Border.all(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(26),
                width: 1),
          ),
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: course.tasks.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == course.tasks.length) {
                return _AddTaskButton(onTap: onAddTask);
              }
              final task = course.tasks[index];
              final isLast = index == course.tasks.length - 1;

              return _TimelineRow(
                index: index,
                task: task,
                showConnector: !isLast,
                onToggle: () => onToggle(task.id),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.index,
    required this.task,
    required this.showConnector,
    required this.onToggle,
  });

  final int index;
  final CourseTask task;
  final bool showConnector;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: task.isCompleted
                    ? accent.withAlpha(242)
                    : Theme.of(context).colorScheme.onSurface.withAlpha(26),
                  border: Border.all(
                    color: task.isCompleted
                        ? accent.withAlpha(255)
                        : Theme.of(context).colorScheme.onSurface.withAlpha(51),
                    width: 1,
                  ),
                ),
              ),
              if (showConnector)
                Container(
                  width: 2,
                  height: 44,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Theme.of(context).colorScheme.onSurface.withAlpha(26),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Theme.of(context).colorScheme.onSurface.withAlpha(13),
              border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(20),
                  width: 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: task.isCompleted
                              ? Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withAlpha(153)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${task.estimatedMinutes} min',
                        style: textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withAlpha(179),
                        ),
                      ),
                    ],
                  ),
                ),
                Checkbox(
                  value: task.isCompleted,
                  onChanged: (_) => onToggle(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AddTaskButton extends StatelessWidget {
  const _AddTaskButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_task,
                color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Add New Task',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
