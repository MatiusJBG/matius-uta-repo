import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/tarea.dart';

class ApiService {
  static const String baseUrl = 'http://10.79.4.89:5000/api/Tareas';

  Future<List<Tarea>> getTareas() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      Iterable list = json.decode(response.body);
      return list.map((model) => Tarea.fromJson(model)).toList();
    } else {
      throw Exception('Error al cargar tareas');
    }
  }

  Future<void> createTarea(Tarea tarea) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(tarea.toJson()),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Error al crear tarea');
    }
  }

  Future<void> updateTarea(int id, Tarea tarea) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(tarea.toJson()),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Error al actualizar tarea');
    }
  }
}
