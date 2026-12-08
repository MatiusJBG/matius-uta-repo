import 'package:flutter/material.dart';
import '../models/tarea.dart';
import '../services/tareas_service.dart';
import 'tareas_form_page.dart';

class TareasPage extends StatefulWidget {
  const TareasPage({super.key});

  @override
  State<TareasPage> createState() => _TareasPageState();
}

class _TareasPageState extends State<TareasPage> {
  final ApiService apiService = ApiService();
  List<Tarea> tareas = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTareas();
  }

  Future<void> loadTareas() async {
    setState(() => isLoading = true);
    try {
      final data = await apiService.getTareas();
      setState(() {
        tareas = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  void _navigateToForm([Tarea? tarea]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TareasFormPage(tarea: tarea),
      ),
    );

    if (result == true) {
      loadTareas();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Tareas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadTareas,
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: tareas.length,
              itemBuilder: (context, index) {
                final t = tareas[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                t.titulo,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text('Prioridad: ${t.prioridad}'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.descripcion,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _navigateToForm(t),
                              icon: const Icon(Icons.edit, size: 18),
                              label: const Text('Editar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
