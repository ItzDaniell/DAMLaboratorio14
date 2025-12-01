import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import 'login_screen.dart';
import 'add_edit_task_screen.dart';
import 'profile_screen.dart';

class TasksScreen extends StatefulWidget {
  final User user;

  const TasksScreen({super.key, required this.user});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final DatabaseService _databaseService;
  late final TextEditingController _searchController;
  List<Task> _tasks = [];
  List<Task> _filteredTasks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _databaseService = DatabaseService();
    _searchController = TextEditingController();
    _searchController.addListener(_filterTasks);
    _loadTasks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final tasks = await _databaseService.getTasks(widget.user.id!);
      if (mounted) {
        setState(() {
          _tasks = tasks;
          _filteredTasks = tasks;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar tareas: $e')),
        );
      }
    }
  }

  void _filterTasks() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredTasks = _tasks;
      } else {
        _filteredTasks = _tasks
            .where((task) =>
                task.title.toLowerCase().contains(query) ||
                (task.description?.toLowerCase().contains(query) ?? false))
            .toList();
      }
    });
  }

  Future<void> _toggleTaskCompletion(Task task) async {
    try {
      await _databaseService.toggleTaskCompletion(task.id!, !task.isCompleted);
      await _loadTasks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar: $e')),
        );
      }
    }
  }

  Future<void> _deleteTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Tarea'),
        content: const Text('¿Estás seguro de que deseas eliminar esta tarea?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      try {
        await _databaseService.deleteTask(task.id!);
        await _loadTasks();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tarea eliminada')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al eliminar: $e')),
          );
        }
      }
    }
  }

  void _logout() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  void _goToAddTask() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => AddEditTaskScreen(user: widget.user),
          ),
        )
        .then((_) => _loadTasks());
  }

  void _goToEditTask(Task task) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) =>
                AddEditTaskScreen(user: widget.user, task: task),
          ),
        )
        .then((_) => _loadTasks());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'TaskFlow',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          PopupMenuButton(
            itemBuilder: (context) => <PopupMenuEntry<dynamic>>[
              PopupMenuItem(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProfileScreen(user: widget.user),
                    ),
                  );
                },
                child: const Text('Mi Perfil'),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                onTap: _logout,
                child: const Text(
                  'Cerrar Sesión',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar tareas...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterTasks();
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _filteredTasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox,
                              size: 56,
                              color: const Color(0xFFD0D0D0),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isEmpty
                                  ? 'No hay tareas'
                                  : 'Sin resultados',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _searchController.text.isEmpty
                                  ? 'Crea tu primera tarea'
                                  : 'Intenta otra búsqueda',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredTasks.length,
                        padding: const EdgeInsets.all(12.0),
                        itemBuilder: (context, index) {
                          final task = _filteredTasks[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10.0),
                            child: Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(12),
                                leading: SizedBox(
                                  width: 40,
                                  child: Checkbox(
                                    value: task.isCompleted,
                                    onChanged: (_) =>
                                        _toggleTaskCompletion(task),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                    color: task.isCompleted
                                        ? Colors.grey
                                        : Colors.black,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (task.description != null &&
                                        task.description!.isNotEmpty)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(top: 6.0),
                                        child: Text(
                                          task.description!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF707070),
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    if (task.dueDate != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(top: 6.0),
                                        child: Text(
                                          DateFormat('dd/MM/yyyy', 'es_ES')
                                              .format(task.dueDate!),
                                          style: TextStyle(
                                            color: task.dueDate!
                                                    .isBefore(DateTime.now()) &&
                                                !task.isCompleted
                                                ? const Color(0xFFE74C3C)
                                                : const Color(0xFF707070),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    if (task.notificationTime != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(top: 4.0),
                                        child: Text(
                                          'Notificación: ${DateFormat("dd/MM/yyyy HH:mm", "es_ES").format(task.notificationTime!)}',
                                          style: const TextStyle(
                                            color: Color(0xFF707070),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: PopupMenuButton(
                                  itemBuilder: (context) => <PopupMenuEntry<dynamic>>[
                                    PopupMenuItem(
                                      onTap: () => _goToEditTask(task),
                                      child: const Text('Editar'),
                                    ),
                                    const PopupMenuDivider(),
                                    PopupMenuItem(
                                      onTap: () => _deleteTask(task),
                                      child: const Text(
                                        'Eliminar',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _goToAddTask,
        child: const Icon(Icons.add),
      ),
    );
  }
}
