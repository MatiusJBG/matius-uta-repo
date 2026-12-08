import 'package:flutter/material.dart';
import '../models/tarea.dart';
import '../services/tareas_service.dart';

class TareasFormPage extends StatefulWidget {
  final Tarea? tarea;

  const TareasFormPage({super.key, this.tarea});

  @override
  State<TareasFormPage> createState() => _TareasFormPageState();
}

class _TareasFormPageState extends State<TareasFormPage> {
  final _formKey = GlobalKey<FormState>();
  final ApiService apiService = ApiService();

  late TextEditingController _tituloController;
  late TextEditingController _descController;
  late TextEditingController _prioController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tituloController = TextEditingController(text: widget.tarea?.titulo ?? '');
    _descController = TextEditingController(text: widget.tarea?.descripcion ?? '');
    _prioController = TextEditingController(text: widget.tarea?.prioridad ?? '');
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descController.dispose();
    _prioController.dispose();
    super.dispose();
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() {
      _isSaving = true;
    });

    final newTarea = Tarea(
      id: widget.tarea?.id,
      titulo: _tituloController.text,
      descripcion: _descController.text,
      prioridad: _prioController.text,
    );

    try {
      if (widget.tarea == null) {
        await apiService.createTarea(newTarea);
      } else {
        await apiService.updateTarea(widget.tarea!.id!, newTarea);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar la tarea')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.tarea != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Tarea' : 'Nueva Tarea'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _tituloController,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El título es obligatorio';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _descController,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La descripción es obligatoria';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _prioController,
                decoration: const InputDecoration(labelText: 'Prioridad'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La prioridad es obligatoria';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _isSaving
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _saveForm,
                      child: const Text('Guardar'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
