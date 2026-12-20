import 'package:flutter/material.dart';

import 'models.dart';
import 'store.dart';
import 'task.dart';
import 'theme.dart';
import 'widgets.dart';

/// To-do list. Shared with the group when this phone is in one.
class TasksScreen extends StatefulWidget {
  final bool showBack;
  const TasksScreen({super.key, this.showBack = false});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _add() {
    if (_c.text.trim().isEmpty) return;
    store.addTask(_c.text);
    _c.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      final open = store.tasks.where((t) => !t.done).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final finished = store.tasks.where((t) => t.done).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: 'Kaam',
                subtitle: '${open.length} baaqi',
                showBack: widget.showBack,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _c,
                        onSubmitted: (_) => _add(),
                        decoration: const InputDecoration(
                          hintText: 'Naya kaam likhein, jaise "Bijli ka bill"',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: kPrimary),
                      onPressed: _add,
                      icon: const Icon(Icons.add_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: store.tasks.isEmpty
                    ? const EmptyNote(text: 'Abhi koi kaam nahi. Upar likh kar add karein.')
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        children: [
                          for (final t in open) _TaskRow(task: t),
                          if (finished.isNotEmpty) const SectionTitle(title: 'Ho gaye'),
                          for (final t in finished) _TaskRow(task: t),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _TaskRow extends StatelessWidget {
  final Task task;
  const _TaskRow({required this.task});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: Checkbox(
          value: task.done,
          activeColor: kPrimary,
          onChanged: (_) => store.toggleTask(task),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: task.done ? kMuted : kInk,
            decoration: task.done ? TextDecoration.lineThrough : null,
          ),
        ),
        trailing: IconButton(
          tooltip: 'Delete',
          icon: const Icon(Icons.delete_outline_rounded, color: kMuted),
          onPressed: () => store.removeTask(task.id),
        ),
        onTap: () => store.toggleTask(task),
      ),
    );
  }
}
