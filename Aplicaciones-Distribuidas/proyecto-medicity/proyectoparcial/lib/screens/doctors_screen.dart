import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/theme.dart';
import '../models/dto_models.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../widgets/custom_inputs.dart';

class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final AppState _appState = AppState();

  final _nombreCtrl = TextEditingController();
  int _selectedEspecialidadId = 1;
  int _selectedCiudadId = 1;

  bool _isSaving = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onStateChange);
    if (_appState.doctors.isEmpty && !_appState.isLoading) {
      _appState.refreshAll();
    }
  }

  @override
  void dispose() {
    _appState.removeListener(_onStateChange);
    _nombreCtrl.dispose();
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  List<DoctorItem> get _filteredDoctors {
    final list = _appState.doctors;
    if (_searchQuery.isEmpty) return list;
    final q = _searchQuery.toLowerCase();
    return list.where((d) {
      return d.nombre.toLowerCase().contains(q) ||
          d.especialidad.toLowerCase().contains(q) ||
          d.ciudad.toLowerCase().contains(q) ||
          (d.pacienteAsignado != null && d.pacienteAsignado!.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> _submitDoctor() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final doctorName = _nombreCtrl.text.trim();

    final dto = DoctorCrearDto(
      nombre: doctorName,
      idEspecialidad: _selectedEspecialidadId,
      idCiudad: _selectedCiudadId,
    );

    final res = await _apiService.insertarDoctor(dto);

    if (mounted) {
      setState(() => _isSaving = false);

      if (res.success) {
        _appState.registerDoctorCreated(
          nombre: doctorName,
          idEspecialidad: _selectedEspecialidadId,
          idCiudad: _selectedCiudadId,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message),
            backgroundColor: AppTheme.emeraldSuccess,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _nombreCtrl.clear();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${res.message}'),
            backgroundColor: AppTheme.roseDanger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorsList = _filteredDoctors;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Registro y Directorio de Especialistas',
            subtitle: 'Directorio clínico de médicos y registro de nuevos especialistas',
            trailing: ElevatedButton.icon(
              onPressed: _appState.isLoading ? null : () => _appState.refreshAll(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualizar'),
            ),
          ),
          const SizedBox(height: 20),

          // Formulario de Registro
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.emeraldBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.emeraldSuccess, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Registrar Nuevo Médico Especialista',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slateDark,
                                ),
                              ),
                              Text(
                                'Ingreso de nuevos profesionales al sistema médico',
                                style: GoogleFonts.inter(fontSize: 12, color: AppTheme.slateMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Campo Nombre
                    TextFormField(
                      controller: _nombreCtrl,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Nombre Completo del Doctor',
                        hintText: 'Ej. Carlos Mendoza',
                        prefixIcon: Icon(Icons.badge_rounded, color: AppTheme.slateMuted),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'El nombre del doctor es obligatorio';
                        if (val.trim().length < 3) return 'El nombre debe tener al menos 3 caracteres';
                        if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$').hasMatch(val.trim())) {
                          return 'Solo se permiten letras y espacios (sin números, emojis o caracteres especiales)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Especialidad y Ciudad
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _selectedEspecialidadId,
                            decoration: const InputDecoration(
                              labelText: 'Especialidad Médica',
                              prefixIcon: Icon(Icons.health_and_safety_rounded, color: AppTheme.slateMuted),
                            ),
                            items: AppState.especialidadesCatalogo
                                .map((e) => DropdownMenuItem(
                                      value: e.id,
                                      child: Text(e.nombre),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedEspecialidadId = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _selectedCiudadId,
                            decoration: const InputDecoration(
                              labelText: 'Ciudad',
                              prefixIcon: Icon(Icons.location_city_rounded, color: AppTheme.slateMuted),
                            ),
                            items: AppState.ciudadesCatalogo
                                .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.nombre),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedCiudadId = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isSaving ? null : _submitDoctor,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.save_rounded, size: 18),
                          label: Text(_isSaving ? 'Registrando...' : 'Registrar Doctor en Sistema'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Buscador
          TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar médico por nombre, especialidad o ciudad...',
              prefixIcon: Icon(Icons.search_rounded, color: AppTheme.slateMuted),
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
          const SizedBox(height: 16),

          // Tabla de Doctores
          if (_appState.isLoading && _appState.doctors.isEmpty) ...[
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: AppTheme.primaryTeal),
              ),
            ),
          ] else if (doctorsList.isEmpty) ...[
            const EmptyStateWidget(
              title: 'No hay especialistas encontrados',
              message: 'Registra un nuevo médico usando el formulario superior.',
              icon: Icons.person_search_rounded,
            ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tabla de Especialistas Médicos',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slateDark,
                          ),
                        ),
                        BadgeTag(
                          text: '${doctorsList.length} Especialistas',
                          bgColor: AppTheme.emeraldBg,
                          textColor: AppTheme.emeraldSuccess,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                          horizontalMargin: 16,
                          columnSpacing: 28,
                          columns: [
                            DataColumn(label: Text('Médico Especialista', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Especialidad', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Ciudad', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Última Cita', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Paciente Asignado', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Estado', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                          ],
                          rows: doctorsList.map((d) {
                            return DataRow(
                              cells: [
                                DataCell(
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor: AppTheme.emeraldBg,
                                        child: const Icon(Icons.medical_services_rounded, size: 14, color: AppTheme.emeraldSuccess),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('Dr. ${d.nombre}', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppTheme.slateDark)),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  BadgeTag(
                                    text: d.especialidad,
                                    textColor: AppTheme.primaryDarkTeal,
                                    bgColor: AppTheme.primaryLightTeal,
                                  ),
                                ),
                                DataCell(Text(d.ciudad, style: GoogleFonts.inter(color: AppTheme.slateDark, fontSize: 13))),
                                DataCell(Text(d.ultimaFechaCita != null && d.ultimaFechaCita!.isNotEmpty ? d.ultimaFechaCita! : 'Sin citas previas', style: GoogleFonts.inter(color: AppTheme.slateMuted, fontSize: 12))),
                                DataCell(Text(d.pacienteAsignado != null && d.pacienteAsignado!.isNotEmpty ? d.pacienteAsignado! : 'Disponible', style: GoogleFonts.inter(color: AppTheme.slateDark, fontSize: 13))),
                                DataCell(
                                  d.isLocalRecentlyCreated
                                      ? const BadgeTag(
                                          text: 'Registrado',
                                          textColor: AppTheme.blueAccent,
                                          bgColor: AppTheme.blueBg,
                                        )
                                      : const BadgeTag(
                                          text: 'Activo',
                                          textColor: AppTheme.emeraldSuccess,
                                          bgColor: AppTheme.emeraldBg,
                                        ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
