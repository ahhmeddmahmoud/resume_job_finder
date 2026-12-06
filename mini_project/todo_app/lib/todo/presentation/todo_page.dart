import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../logic/todo_cubit.dart';
import '../logic/todo_settings_cubit.dart';
import '../logic/todo_state.dart';
import '../models/todo_task.dart';
import '../settings/todo_settings.dart';

class TodoPage extends StatelessWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodoSettingsCubit, TodoSettings>(
      builder: (context, _) => BlocConsumer<TodoCubit, TodoState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_errorText(context, state.errorMessage!))),
          );
        },
        builder: (context, state) {
          if (state.status == TodoStatus.initial ||
              state.status == TodoStatus.loading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (state.status == TodoStatus.failure) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 44),
                    const SizedBox(height: 12),
                    Text(_errorText(context, state.errorMessage ?? 'load')),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: context.read<TodoCubit>().loadTodos,
                      child: Text(_tr(context, 'إعادة المحاولة', 'Try again')),
                    ),
                  ],
                ),
              ),
            );
          }

          return Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _openEditor(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(_tr(context, 'مهمة جديدة', 'New task')),
            ),
            body: SafeArea(
              bottom: false,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _WelcomeHeader(
                      total: state.todos.length,
                      active: state.activeCount,
                      completed: state.completedCount,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _SummarySection(
                      total: state.todos.length,
                      active: state.activeCount,
                      completed: state.completedCount,
                      onClearCompleted: state.completedCount == 0
                          ? null
                          : () => context.read<TodoCubit>().clearCompleted(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _FilterBar(
                      selected: state.filter,
                      searchVisible: state.isSearchVisible,
                      searchQuery: state.searchQuery,
                      onSelected: context.read<TodoCubit>().setFilter,
                      onSearchToggle: context.read<TodoCubit>().toggleSearch,
                      onSearchChanged: context.read<TodoCubit>().setSearchQuery,
                    ),
                  ),
                  if (state.visibleTodos.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        filter: state.filter,
                        searching: state.searchQuery.isNotEmpty,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 112),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          if (index.isOdd) return const SizedBox(height: 10);
                          final todo = state.visibleTodos[index ~/ 2];
                          return _TodoTile(
                            todo: todo,
                            onToggle: () =>
                                context.read<TodoCubit>().toggleTodo(todo.id),
                            onEdit: () => _openEditor(context, todo: todo),
                            onDelete: () => _deleteTodo(context, todo),
                          );
                        }, childCount: state.visibleTodos.length * 2 - 1),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, {TodoTask? todo}) async {
    final result = await showModalBottomSheet<_TodoFormResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TodoEditorSheet(todo: todo),
    );
    if (result == null || !context.mounted) return;

    final cubit = context.read<TodoCubit>();
    if (todo == null) {
      await cubit.addTodo(title: result.title, description: result.description);
    } else {
      await cubit.updateTodo(
        id: todo.id,
        title: result.title,
        description: result.description,
      );
    }
  }

  Future<void> _deleteTodo(BuildContext context, TodoTask todo) async {
    final removed = await context.read<TodoCubit>().removeTodo(todo.id);
    if (removed == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(_tr(context, 'تم حذف المهمة', 'Task deleted')),
          action: SnackBarAction(
            label: _tr(context, 'تراجع', 'Undo'),
            onPressed: () => context.read<TodoCubit>().restoreTodo(removed),
          ),
        ),
      );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.total,
    required this.active,
    required this.completed,
  });

  final int total;
  final int active;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : completed / total;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF3446A8), Color(0xFF6378E8)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF455AC4).withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.checklist_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tr(context, 'مساحة إنجازك', 'Your productivity'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    _tr(
                      context,
                      'رتّب يومك خطوة بخطوة',
                      'Plan your day, one step at a time',
                    ),
                    style: const TextStyle(
                      color: Color(0xFFDDE2FF),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                tooltip: _tr(context, 'تغيير اللغة', 'Change language'),
                onPressed: context.read<TodoSettingsCubit>().toggleLanguage,
                style: IconButton.styleFrom(foregroundColor: Colors.white),
                icon: Text(
                  settingsLabel(context),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: _tr(context, 'تغيير المظهر', 'Change appearance'),
                onPressed: context.read<TodoSettingsCubit>().toggleTheme,
                style: IconButton.styleFrom(foregroundColor: Colors.white),
                icon: Icon(
                  Theme.of(context).brightness == Brightness.dark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            active == 0 && total > 0
                ? _tr(
                    context,
                    'أحسنت! أنهيت كل مهامك 🎉',
                    'Great work! All tasks are done 🎉',
                  )
                : _tr(
                    context,
                    'كل مهمة صغيرة\nتقربك لهدفك.',
                    'Every small task\nbrings you closer.',
                  ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              height: 1.25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.24),
                    color: const Color(0xFFFFD987),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _tr(context, '$completed من $total', '$completed of $total'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.total,
    required this.active,
    required this.completed,
    required this.onClearCompleted,
  });

  final int total;
  final int active;
  final int completed;
  final VoidCallback? onClearCompleted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  value: '$active',
                  label: _tr(context, 'قيد التنفيذ', 'Active'),
                  icon: Icons.pending_actions_rounded,
                  color: const Color(0xFF4B63D3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  value: '$completed',
                  label: _tr(context, 'مكتملة', 'Completed'),
                  icon: Icons.task_alt_rounded,
                  color: const Color(0xFF1A9B77),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  value: '$total',
                  label: _tr(context, 'الإجمالي', 'Total'),
                  icon: Icons.format_list_bulleted_rounded,
                  color: const Color(0xFFEC9B3B),
                ),
              ),
            ],
          ),
          if (onClearCompleted != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onClearCompleted,
                icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                label: Text(
                  _tr(context, 'مسح المهام المكتملة', 'Clear completed tasks'),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.selected,
    required this.onSelected,
    required this.searchVisible,
    required this.searchQuery,
    required this.onSearchToggle,
    required this.onSearchChanged,
  });

  final TodoFilter selected;
  final ValueChanged<TodoFilter> onSelected;
  final bool searchVisible;
  final String searchQuery;
  final VoidCallback onSearchToggle;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _tr(context, 'قائمة المهام', 'Tasks'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: _tr(context, 'بحث', 'Search'),
                onPressed: onSearchToggle,
                icon: Icon(
                  searchVisible ? Icons.close_rounded : Icons.search_rounded,
                ),
              ),
            ],
          ),
          if (searchVisible)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                autofocus: true,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: _tr(
                    context,
                    'ابحث في المهام...',
                    'Search tasks...',
                  ),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: searchQuery.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => onSearchChanged(''),
                        ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: _tr(context, 'الكل', 'All'),
                  selected: selected == TodoFilter.all,
                  onTap: () => onSelected(TodoFilter.all),
                ),
                const SizedBox(width: 7),
                _FilterChip(
                  label: _tr(context, 'قيد التنفيذ', 'Active'),
                  selected: selected == TodoFilter.active,
                  onTap: () => onSelected(TodoFilter.active),
                ),
                const SizedBox(width: 7),
                _FilterChip(
                  label: _tr(context, 'مكتملة', 'Completed'),
                  selected: selected == TodoFilter.completed,
                  onTap: () => onSelected(TodoFilter.completed),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF4B63D3)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected
                ? const Color(0xFF4B63D3)
                : Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  const _TodoTile({
    required this.todo,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final TodoTask todo;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      color: todo.isCompleted
          ? Theme.of(context).colorScheme.onSurfaceVariant
          : Theme.of(context).colorScheme.onSurface,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      decoration: todo.isCompleted ? TextDecoration.lineThrough : null,
    );

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Checkbox.adaptive(
            value: todo.isCompleted,
            onChanged: (_) => onToggle(),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            activeColor: const Color(0xFF4B63D3),
          ),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(todo.title, style: titleStyle),
                    if (todo.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        todo.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: _tr(context, 'خيارات المهمة', 'Task options'),
            icon: Icon(
              Icons.more_horiz_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text(_tr(context, 'تعديل', 'Edit')),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFD95555),
                  ),
                  title: Text(
                    _tr(context, 'حذف', 'Delete'),
                    style: TextStyle(color: Color(0xFFD95555)),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter, required this.searching});

  final TodoFilter filter;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final (icon, titleAr, subtitleAr, titleEn, subtitleEn) = searching
        ? (
            Icons.search_off_rounded,
            'لا توجد نتائج',
            'جرّب كلمة بحث مختلفة.',
            'No results found',
            'Try another search term.',
          )
        : switch (filter) {
            TodoFilter.all => (
              Icons.wb_sunny_outlined,
              'ابدأ بقائمة يومك',
              'أضف أول مهمة، وخلي إنجازك يكبر واحدة واحدة.',
              'Start your day',
              'Add your first task and build momentum, one step at a time.',
            ),
            TodoFilter.active => (
              Icons.task_alt_rounded,
              'مافيش مهام نشطة',
              'كل المهام الحالية مكتملة. أحسنت!',
              'No active tasks',
              'All current tasks are complete. Great work!',
            ),
            TodoFilter.completed => (
              Icons.check_circle_outline_rounded,
              'لسه مفيش مهام مكتملة',
              'علّم على أي مهمة بعد ما تخلصها.',
              'No completed tasks yet',
              'Mark a task complete when you finish it.',
            ),
          };
    final title = _tr(context, titleAr, titleEn);
    final subtitle = _tr(context, subtitleAr, subtitleEn);

    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 10, 32, 100),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Icon(icon, color: const Color(0xFF4B63D3), size: 38),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoFormResult {
  const _TodoFormResult(this.title, this.description);

  final String title;
  final String description;
}

class _TodoEditorSheet extends StatefulWidget {
  const _TodoEditorSheet({this.todo});

  final TodoTask? todo;

  @override
  State<_TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends State<_TodoEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.todo?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.todo?.description ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _TodoFormResult(
        _titleController.text.trim(),
        _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.todo != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6D9E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _tr(
                    context,
                    isEditing ? 'تعديل المهمة' : 'إضافة مهمة جديدة',
                    isEditing ? 'Edit task' : 'Add a new task',
                  ),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: _tr(context, 'عنوان المهمة', 'Task title'),
                    hintText: _tr(
                      context,
                      'مثال: مراجعة محاضرة Flutter',
                      'Example: Review Flutter notes',
                    ),
                    prefixIcon: Icon(Icons.edit_note_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? _tr(
                          context,
                          'اكتب عنوان المهمة أولاً',
                          'Enter a task title',
                        )
                      : null,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 240,
                  decoration: InputDecoration(
                    labelText: _tr(
                      context,
                      'تفاصيل (اختياري)',
                      'Notes (optional)',
                    ),
                    hintText: _tr(
                      context,
                      'أضف أي ملاحظة تساعدك على إنجازها',
                      'Add a note to help you complete it',
                    ),
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _save,
                  icon: Icon(
                    isEditing ? Icons.check_rounded : Icons.add_rounded,
                  ),
                  label: Text(
                    _tr(
                      context,
                      isEditing ? 'حفظ التعديلات' : 'إضافة إلى القائمة',
                      isEditing ? 'Save changes' : 'Add task',
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _tr(BuildContext context, String arabic, String english) =>
    context.read<TodoSettingsCubit>().state.isArabic ? arabic : english;

String settingsLabel(BuildContext context) =>
    context.read<TodoSettingsCubit>().state.isArabic ? 'EN' : 'عربي';

String _errorText(BuildContext context, String key) => key == 'load'
    ? _tr(context, 'تعذر تحميل المهام المحفوظة.', 'Could not load saved tasks.')
    : key == 'save'
    ? _tr(
        context,
        'تعذر حفظ التغييرات. حاول مرة أخرى.',
        'Could not save changes. Please try again.',
      )
    : key;
