import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../ai/ai_core.dart';
import '../ai/models/ai_response.dart';
import '../ai/permissions/execution_permission.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/honey_button.dart';

/// Premium add / edit task sheet. Presented as a rounded bottom sheet.
class AddTaskSheet extends StatefulWidget {
  final Task? task; // non-null => edit mode

  const AddTaskSheet({super.key, this.task});

  /// Shows the sheet modally and returns when dismissed.
  static Future<void> show(BuildContext context, {Task? task}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskSheet(task: task),
    );
  }

  @override
  State<AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends State<AddTaskSheet> {
  final titleController = TextEditingController();
  final descController = TextEditingController();
  final tagController = TextEditingController();
  final magicController = TextEditingController();

  late TaskPriority _priority;
  late DateTime _dueDate;
  DateTime? _reminder;
  int _estimatedMinutes = 30;
  List<String> _tags = [];
  ExecutionPermission _permission = ExecutionPermission.manual;
  bool _parsing = false;

  bool get isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    titleController.text = t?.title ?? '';
    descController.text = t?.description ?? '';
    _priority = t?.priority ?? TaskPriority.medium;
    _dueDate = t?.dateTime ?? DateTime.now().add(const Duration(hours: 1));
    _reminder = t?.reminder;
    _estimatedMinutes = t?.estimatedMinutes ?? 30;
    _tags = List.of(t?.tags ?? []);
    _permission = t?.executionPermission ?? ExecutionPermission.manual;
  }

  @override
  void dispose() {
    titleController.dispose();
    descController.dispose();
    magicController.dispose();
    tagController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = titleController.text.trim();
    final desc = descController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task title cannot be empty')),
      );
      return;
    }

    final provider = context.read<TaskProvider>();

    if (isEdit) {
      final t = widget.task!
        ..title = title
        ..description = desc
        ..priority = _priority
        ..dateTime = _dueDate
        ..reminder = _reminder
        ..estimatedMinutes = _estimatedMinutes
        ..tags = _tags
        ..executionPermission = _permission;
      await provider.updateTask(t);
    } else {
      await provider.addTask(Task(
        title: title,
        description: desc,
        priority: _priority,
        dateTime: _dueDate,
        reminder: _reminder,
        estimatedMinutes: _estimatedMinutes,
        tags: _tags,
        executionPermission: _permission,
      ));
    }

    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDueDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: _datePickerTheme,
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
      builder: _datePickerTheme,
    );
    setState(() {
      _dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _dueDate.hour,
        time?.minute ?? _dueDate.minute,
      );
    });
  }

  Widget _datePickerTheme(BuildContext context, Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.dark(
          primary: AppColors.honey,
          onPrimary: AppColors.textOnHoney,
          surface: AppColors.surfaceElevated,
          onSurface: AppColors.textPrimary,
        ),
        dialogBackgroundColor: AppColors.surface,
      ),
      child: child!,
    );
  }

  void _addTag() {
    final tag = tagController.text.trim().replaceAll('#', '');
    if (tag.isEmpty || _tags.contains(tag)) return;
    setState(() {
      _tags.add(tag);
      tagController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg,
                  AppSpacing.xl, AppSpacing.sm),
              child: Row(
                children: [
                  Text(
                    isEdit ? 'Edit task' : 'New task',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close_rounded,
                        color: AppColors.textTertiary),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isEdit) ...[
                      _magicInput(),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    HoneyTextField(
                      controller: titleController,
                      label: 'Title',
                      hint: 'What needs to get done?',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    HoneyTextField(
                      controller: descController,
                      label: 'Description',
                      hint: 'Add a few details (optional)',
                      maxLines: 3,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _label('Priority'),
                    const SizedBox(height: AppSpacing.sm),
                    _prioritySelector(),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(child: _dueDateField()),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: _estimateField()),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _reminderField(),
                    const SizedBox(height: AppSpacing.xl),
                    _label('AI execution'),
                    const SizedBox(height: AppSpacing.sm),
                    _permissionSelector(),
                    const SizedBox(height: AppSpacing.xl),
                    _label('Tags'),
                    const SizedBox(height: AppSpacing.sm),
                    _tagsField(),
                    const SizedBox(height: AppSpacing.xxl),
                    HoneyButton(
                      label: isEdit ? 'Save changes' : 'Add task',
                      icon: isEdit
                          ? Icons.check_rounded
                          : Icons.add_rounded,
                      onPressed: _save,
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

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _prioritySelector() {
    return Row(
      children: TaskPriority.values.map((p) {
        final selected = _priority == p;
        final color = AppTheme.priorityColor(p.key);
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _priority = p),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              margin: EdgeInsets.only(
                  right: p == TaskPriority.urgent ? 0 : AppSpacing.sm),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: selected ? color.withOpacity(0.16) : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? color : AppColors.border,
                  width: selected ? 1.4 : 1,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p.label,
                    style: TextStyle(
                      color: selected ? color : AppColors.textTertiary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// The "magic" natural-language input: type a sentence, and the AI fills
  /// in the structured fields below. Available in create mode only.
  Widget _magicInput() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A160C), Color(0xFF141414)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.honey.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 15, color: AppColors.honey),
              const SizedBox(width: 6),
              const Text('Create with AI',
                  style: TextStyle(
                      color: AppColors.honey,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
              if (!AiCore.instance.service.isLive)
                const Text('offline',
                    style: TextStyle(
                        color: AppColors.textTertiary, fontSize: 10.5)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: magicController,
                  onSubmitted: (_) => _runMagicParse(),
                  style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 14),
                  cursorColor: AppColors.honey,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: '"Study OS for 2h tomorrow evening"',
                    hintStyle: TextStyle(
                        color: AppColors.textTertiary, fontSize: 13.5),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              GestureDetector(
                onTap: _parsing ? null : _runMagicParse,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    gradient: _parsing ? null : AppGradients.honey,
                    color: _parsing ? AppColors.surfaceHigh : null,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: _parsing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation(AppColors.textTertiary),
                          ),
                        )
                      : const Icon(Icons.auto_fix_high_rounded,
                          size: 16, color: AppColors.textOnHoney),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _runMagicParse() async {
    final input = magicController.text.trim();
    if (input.isEmpty || _parsing) return;
    setState(() => _parsing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final response = await AiCore.instance.service.createFromText(input);
      final p = response.data;
      setState(() {
        titleController.text = p.title;
        if (p.description.isNotEmpty) descController.text = p.description;
        _priority = p.priority;
        if (p.dueDate != null) _dueDate = p.dueDate!;
        _reminder = p.reminder;
        _estimatedMinutes = p.estimatedMinutes;
        _tags = List.of(p.tags);
      });
      final note = p.isRecurring && p.recurrenceNote != null
          ? 'Recurring (${p.recurrenceNote}) — first instance filled in.'
          : (response.source == AiSource.fallback
              ? 'Filled offline — review the fields.'
              : 'Parsed by AI — review and save.');
      messenger.showSnackBar(SnackBar(content: Text(note)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not parse that. Try rephrasing.')),
      );
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  Widget _permissionSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: ExecutionPermission.values.map((p) {
            final selected = _permission == p;
            return GestureDetector(
              onTap: () => setState(() => _permission = p),
              child: AnimatedContainer(
                duration: AppMotion.fast,
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.honeySoft : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected ? AppColors.honey : AppColors.border,
                    width: selected ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _permIcon(p),
                      size: 14,
                      color: selected
                          ? AppColors.honey
                          : AppColors.textTertiary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      p.label,
                      style: TextStyle(
                        color: selected
                            ? AppColors.honey
                            : AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 6),
        Text(
          _permission.description,
          style: const TextStyle(
              color: AppColors.textTertiary, fontSize: 11.5),
        ),
      ],
    );
  }

  IconData _permIcon(ExecutionPermission p) {
    switch (p) {
      case ExecutionPermission.manual:
        return Icons.pan_tool_alt_rounded;
      case ExecutionPermission.askEveryTime:
        return Icons.front_hand_rounded;
      case ExecutionPermission.autoAllowed:
        return Icons.bolt_rounded;
      case ExecutionPermission.neverExecute:
        return Icons.block_rounded;
    }
  }

  Widget _dueDateField() {
    return _FieldTile(
      icon: Icons.event_rounded,
      label: 'Due',
      value: DateFormat('MMM d, h:mm a').format(_dueDate),
      onTap: _pickDueDate,
    );
  }

  Widget _estimateField() {
    return _FieldTile(
      icon: Icons.timer_outlined,
      label: 'Estimate',
      value: '$_estimatedMinutes min',
      onTap: () async {
        final choices = [15, 30, 45, 60, 90, 120, 180, 240];
        final picked = await _pickFromList(
          'Estimated time',
          choices.map((m) => '$m min').toList(),
        );
        if (picked != null) {
          setState(() => _estimatedMinutes = choices[picked]);
        }
      },
    );
  }

  Widget _reminderField() {
    return _FieldTile(
      icon: Icons.notifications_active_rounded,
      label: 'Reminder',
      value: _reminder == null
          ? 'None'
          : DateFormat('MMM d, h:mm a').format(_reminder!),
      trailing: _reminder != null
          ? GestureDetector(
              onTap: () => setState(() => _reminder = null),
              child: const Icon(Icons.close_rounded,
                  size: 16, color: AppColors.textTertiary),
            )
          : null,
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _reminder ?? _dueDate,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
          builder: _datePickerTheme,
        );
        if (date == null || !mounted) return;
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(_reminder ?? _dueDate),
          builder: _datePickerTheme,
        );
        setState(() {
          _reminder = DateTime(date.year, date.month, date.day,
              time?.hour ?? 9, time?.minute ?? 0);
        });
      },
    );
  }

  Widget _tagsField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: tagController,
                onSubmitted: (_) => _addTag(),
                style: const TextStyle(color: AppColors.textPrimary),
                cursorColor: AppColors.honey,
                decoration: InputDecoration(
                  hintText: 'Add a tag',
                  hintStyle: const TextStyle(color: AppColors.textTertiary),
                  filled: true,
                  fillColor: AppColors.surfaceElevated,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide:
                        const BorderSide(color: AppColors.honey, width: 1.4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: _addTag,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.honeySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.honey.withOpacity(0.3)),
                ),
                child: const Icon(Icons.add_rounded,
                    color: AppColors.honey, size: 20),
              ),
            ),
          ],
        ),
        if (_tags.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: _tags
                .map((t) => GestureDetector(
                      onTap: () => setState(() => _tags.remove(t)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh,
                          borderRadius:
                              BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('#$t',
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5)),
                            const SizedBox(width: 5),
                            const Icon(Icons.close_rounded,
                                size: 13, color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }

  Future<int?> _pickFromList(String title, List<String> options) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(title,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
            ),
            ...options.asMap().entries.map((e) => ListTile(
                  title: Text(e.value,
                      style: const TextStyle(color: AppColors.textPrimary)),
                  onTap: () => Navigator.pop(context, e.key),
                )),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// A tappable field row showing an icon, label and current value.
class _FieldTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? trailing;

  const _FieldTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.honey),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: AppColors.textTertiary, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
