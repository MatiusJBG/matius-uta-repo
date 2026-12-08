import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 0, 0, 0),
        ),
      ),
      home: const MyHomePage(title: 'Carátula de Presentación'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ENCABEZADO: INSTITUCIÓN
              const Text(
                'Universidad Técnica de Ambato',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // 1. IMAGEN DE PERFIL (LOCAL)
              const CircleAvatar(
                radius: 70,
                backgroundImage: AssetImage('assets/foto_perfil.jpeg'),
              ),
              const SizedBox(height: 16),

              // 2. TU NOMBRE
              const Text(
                'Matias Benjamin Morales Aigaje',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Breve descripción de mi persona
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text(
                  'Estudiante de Ingeniería de Software con enfoque en el desarrollo full stack y sistemas. Apasionado por la música y los sonidos que esta puede ofrecer al mundo, me gusta la naturaleza y cuidar de mis animales, no me apuro por lo que suceda, siempre confío en Dios.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),

              // 3. TARJETA ACADÉMICA
              const Card(
                elevation: 4,
                margin: EdgeInsets.symmetric(vertical: 16.0),
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        leading: Icon(Icons.menu_book),
                        title: Text('Materia'),
                        subtitle: Text('Aplicaciones Distribuidas'),
                      ),
                      ListTile(
                        leading: Icon(Icons.school),
                        title: Text('Docente'),
                        subtitle: Text('Magíster MAIGUA QUINTEROS ALEX JAVIER'),
                      ),
                      ListTile(
                        leading: Icon(Icons.code),
                        title: Text('Carrera'),
                        subtitle: Text('Ingeniería de Software'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 4. IMÁGENES DE REPRESENTACIONES
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Fotos Que Me Representan:',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),

              Wrap(
                spacing: 16,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  _buildImagenRepresentacion('assets/panas.jpeg'),
                  _buildImagenRepresentacion('assets/jpe.jpeg'),
                  _buildImagenRepresentacion('assets/paisaje.jpeg'),
                  _buildImagenRepresentacion('assets/jatary.jpeg'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagenRepresentacion(String imagePath) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(imagePath, width: 150, height: 100, fit: BoxFit.cover),
    );
  }
}
