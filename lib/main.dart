import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(const TaskManagerApp());
}

class Task {
  String title;
  bool isDone;
  String priority;

  Task({required this.title, this.isDone = false, this.priority = "Medium"});

  Map<String, dynamic> toJson() =>
      {'title': title, 'isDone': isDone, 'priority': priority};

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        title: json['title'],
        isDone: json['isDone'],
        priority: json['priority'],
      );
}

class TaskManagerApp extends StatefulWidget {
  const TaskManagerApp({super.key});

  @override
  State<TaskManagerApp> createState() => _TaskManagerAppState();
}

class _TaskManagerAppState extends State<TaskManagerApp> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Manager',
      theme: ThemeData(
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
        useMaterial3: true,
      ),
      home: TaskHome(
        onThemeToggle: () {
          setState(() {
            _isDarkMode = !_isDarkMode;
          });
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TaskHome extends StatefulWidget {
  final VoidCallback onThemeToggle;
  const TaskHome({super.key, required this.onThemeToggle});

  @override
  State<TaskHome> createState() => _TaskHomeState();
}

class _TaskHomeState extends State<TaskHome> {
  final List<Task> _tasks = [];
  late SharedPreferences prefs;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  void _loadTasks() async {
    prefs = await SharedPreferences.getInstance();
    List<String>? saved = prefs.getStringList('tasks');
    if (saved != null) {
      setState(() {
        _tasks.addAll(saved.map((e) => Task.fromJson(jsonDecode(e))));
        _sortTasks(); // sort after loading
      });
    }
  }

  void _saveTasks() {
    _sortTasks(); // ensure sorted before saving
    List<String> encoded = _tasks.map((e) => jsonEncode(e.toJson())).toList();
    prefs.setStringList('tasks', encoded);
  }

  /// Sort tasks so that High > Medium > Low
  void _sortTasks() {
    _tasks.sort((a, b) {
      const order = {"High": 0, "Medium": 1, "Low": 2};
      return order[a.priority]!.compareTo(order[b.priority]!);
    });
  }

  void _addTask(String title, String priority) {
    setState(() {
      _tasks.add(Task(title: title, priority: priority));
      _sortTasks(); // sort after adding
    });
    _saveTasks();
  }

  void _toggleTask(int index) {
    setState(() {
      _tasks[index].isDone = !_tasks[index].isDone;
      _sortTasks(); // maintain order
    });
    _saveTasks();
  }

  void _deleteTask(int index) {
    setState(() {
      _tasks.removeAt(index);
    });
    _saveTasks();
  }

  void _showAddTaskSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => TaskInputSheet(onAdd: _addTask),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Task Manager"),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: widget.onThemeToggle,
          ),
        ],
      ),
      body: _tasks.isEmpty
          ? const Center(child: Text("No tasks yet! Tap + to add one."))
          : ListView.builder(
              itemCount: _tasks.length,
              itemBuilder: (context, index) {
                final task = _tasks[index];
                return TaskCard(
                  task: task,
                  onToggle: () => _toggleTask(index),
                  onDelete: () => _deleteTask(index),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTaskSheet,
        child: const Icon(Icons.add),
      ),
    );
  }
}

// ============ Task Card Widget ============
class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  Color getPriorityColor() {
    switch (task.priority) {
      case "High":
        return Colors.redAccent;
      case "Medium":
        return Colors.amber;
      case "Low":
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Checkbox(
          value: task.isDone,
          onChanged: (_) => onToggle(),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            decoration:
                task.isDone ? TextDecoration.lineThrough : TextDecoration.none,
          ),
        ),
        subtitle: Text("Priority: ${task.priority}"),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          color: Colors.redAccent,
          onPressed: onDelete,
        ),
        tileColor: getPriorityColor().withOpacity(0.1),
      ),
    );
  }
}

// ============ Bottom Sheet for Adding Tasks ============
class TaskInputSheet extends StatefulWidget {
  final Function(String, String) onAdd;
  const TaskInputSheet({super.key, required this.onAdd});

  @override
  State<TaskInputSheet> createState() => _TaskInputSheetState();
}

class _TaskInputSheetState extends State<TaskInputSheet> {
  final TextEditingController _controller = TextEditingController();
  String _selectedPriority = "Medium";

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Add New Task",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(labelText: "Task Title"),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _selectedPriority,
              decoration: const InputDecoration(labelText: "Priority"),
              items: ["High", "Medium", "Low"]
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (value) => setState(() {
                _selectedPriority = value!;
              }),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: () {
                if (_controller.text.trim().isNotEmpty) {
                  widget.onAdd(_controller.text.trim(), _selectedPriority);
                  Navigator.pop(context);
                }
              },
              child: const Text("Add Task"),
            ),
          ],
        ),
      ),
    );
  }
}
