import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class AddEditTaskScreen extends StatefulWidget {
  final User user;
  final Task? task;

  const AddEditTaskScreen({super.key, required this.user, this.task});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _databaseService = DatabaseService();
  DateTime? _selectedDueDate;
  DateTime? _selectedNotificationTime;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _titleController.text = widget.task!.title;
      _descriptionController.text = widget.task!.description ?? '';
      _selectedDueDate = widget.task!.dueDate;
      _selectedNotificationTime = widget.task!.notificationTime;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDueDate = picked);
    }
  }

  Future<void> _saveTask() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('El título es requerido')));
      return;
    }

    // Validar que la fecha de notificación sea futura
    if (_selectedNotificationTime != null &&
        _selectedNotificationTime!.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La fecha y hora de notificación debe ser futura'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (widget.task == null) {
        // Crear nueva tarea
        final newTask = Task(
          userId: widget.user.id!,
          title: _titleController.text,
          description: _descriptionController.text.isEmpty
              ? null
              : _descriptionController.text,
          createdAt: DateTime.now(),
          dueDate: _selectedDueDate,
          notificationTime: _selectedNotificationTime,
        );
        final createdTask = await _databaseService.createTask(newTask);

        if (_selectedNotificationTime != null &&
            createdTask != null &&
            createdTask.id != null) {
          await NotificationService().scheduleNotification(
            createdTask.id!,
            createdTask.title,
            'Es hora de tu tarea!',
            _selectedNotificationTime!,
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tarea creada exitosamente')),
          );
        }
      } else {
        // Actualizar tarea existente
        final updatedTask = widget.task!.copyWith(
          title: _titleController.text,
          description: _descriptionController.text.isEmpty
              ? null
              : _descriptionController.text,
          dueDate: _selectedDueDate,
          notificationTime: _selectedNotificationTime,
        );
        await _databaseService.updateTask(updatedTask);

        if (_selectedNotificationTime != null) {
          await NotificationService().scheduleNotification(
            updatedTask.id!,
            updatedTask.title,
            'Es hora de tu tarea!',
            _selectedNotificationTime!,
          );
        } else {
          await NotificationService().cancelNotification(updatedTask.id!);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tarea actualizada exitosamente')),
          );
        }
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al guardar: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.task != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isEditing ? 'Editar Tarea' : 'Nueva Tarea',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Título',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Nombre de la tarea',
              ),
              maxLines: 1,
            ),
            const SizedBox(height: 28),
            Text(
              'Descripción',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Detalles (opcional)',
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 28),
            Text(
              'Fecha de Vencimiento',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _selectDate,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: Colors.grey,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _selectedDueDate != null
                          ? DateFormat('dd/MM/yyyy').format(_selectedDueDate!)
                          : 'Seleccionar fecha',
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedDueDate != null
                            ? Colors.black
                            : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedDueDate != null)
                      IconButton(
                        icon: const Icon(
                          Icons.clear,
                          color: Colors.grey,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _selectedDueDate = null);
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Notificación',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),

            // Selector de fecha de notificación
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final initialDate = _selectedNotificationTime ?? now;

                final pickedDate = await showDatePicker(
                  context: context,
                  initialDate: initialDate.isAfter(now) ? initialDate : now,
                  firstDate: now,
                  lastDate: DateTime(2100),
                );

                if (pickedDate != null && mounted) {
                  setState(() {
                    if (_selectedNotificationTime != null) {
                      // Mantener la hora existente
                      _selectedNotificationTime = DateTime(
                        pickedDate.year,
                        pickedDate.month,
                        pickedDate.day,
                        _selectedNotificationTime!.hour,
                        _selectedNotificationTime!.minute,
                      );
                    } else {
                      // Usar hora actual + 1 hora por defecto
                      final defaultTime = now.add(const Duration(hours: 1));
                      _selectedNotificationTime = DateTime(
                        pickedDate.year,
                        pickedDate.month,
                        pickedDate.day,
                        defaultTime.hour,
                        defaultTime.minute,
                      );
                    }

                    // Validar que la fecha/hora combinada sea futura
                    if (_selectedNotificationTime!.isBefore(now)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'La fecha y hora debe ser futura. Ajusta la hora.',
                          ),
                          backgroundColor: Colors.orange,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: Colors.grey,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _selectedNotificationTime != null
                          ? DateFormat(
                              'dd/MM/yyyy',
                            ).format(_selectedNotificationTime!)
                          : 'Seleccionar fecha',
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedNotificationTime != null
                            ? Colors.black
                            : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Selector de hora de notificación
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final initialTime = _selectedNotificationTime != null
                    ? TimeOfDay.fromDateTime(_selectedNotificationTime!)
                    : TimeOfDay.fromDateTime(now.add(const Duration(hours: 1)));

                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: initialTime,
                );

                if (pickedTime != null && mounted) {
                  setState(() {
                    if (_selectedNotificationTime != null) {
                      // Mantener la fecha existente
                      _selectedNotificationTime = DateTime(
                        _selectedNotificationTime!.year,
                        _selectedNotificationTime!.month,
                        _selectedNotificationTime!.day,
                        pickedTime.hour,
                        pickedTime.minute,
                      );
                    } else {
                      // Usar fecha de hoy
                      _selectedNotificationTime = DateTime(
                        now.year,
                        now.month,
                        now.day,
                        pickedTime.hour,
                        pickedTime.minute,
                      );
                    }

                    // Validar que la fecha/hora combinada sea futura
                    if (_selectedNotificationTime!.isBefore(now)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'La hora seleccionada ya pasó. Selecciona una hora futura.',
                          ),
                          backgroundColor: Colors.orange,
                          duration: Duration(seconds: 3),
                        ),
                      );
                      // Resetear a null si está en el pasado
                      _selectedNotificationTime = null;
                    }
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time, color: Colors.grey, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      _selectedNotificationTime != null
                          ? DateFormat(
                              'HH:mm',
                            ).format(_selectedNotificationTime!)
                          : 'Seleccionar hora',
                      style: TextStyle(
                        fontSize: 15,
                        color: _selectedNotificationTime != null
                            ? Colors.black
                            : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedNotificationTime != null)
                      IconButton(
                        icon: const Icon(
                          Icons.clear,
                          color: Colors.grey,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _selectedNotificationTime = null);
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveTask,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text(isEditing ? 'Actualizar' : 'Crear Tarea'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
