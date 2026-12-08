import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/consulta_general.dart';
import '../services/app_state.dart';
import '../widgets/stat_card.dart';
import '../widgets/custom_inputs.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AppState _appState = AppState();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');
  final DateFormat _birthDateFormat = DateFormat('dd/MM/yyyy');

  String _searchQuery = '';
  String _selectedCity = 'Todas';
  String _selectedSpecialty = 'Todas';

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onStateChange);
    if (_appState.consultas.isEmpty && !_appState.isLoading) {
      _appState.refreshAll();
    }
  }

  @override
  void dispose() {
    _appState.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  List<ConsultaGeneral> get _filteredConsultas {
    return _appState.consultas.where((item) {
      final query = _searchQuery.toLowerCase();
      final matchesQuery = item.paciente.toLowerCase().contains(query) ||
          item.doctor.toLowerCase().contains(query) ||
          item.especialidad.toLowerCase().contains(query) ||
          item.ciudadPaciente.toLowerCase().contains(query) ||
          item.descripcion.toLowerCase().contains(query);

      final matchesCity = _selectedCity == 'Todas' ||
          item.ciudadPaciente.toLowerCase() == _selectedCity.toLowerCase();

      final matchesSpec = _selectedSpecialty == 'Todas' ||
          item.especialidad.toLowerCase() == _selectedSpecialty.toLowerCase();

      return matchesQuery && matchesCity && matchesSpec;
    }).toList();
  }

  List<String> get _uniqueCities {
    final cities = _appState.consultas.map((e) => e.ciudadPaciente).where((e) => e.isNotEmpty).toSet().toList();
    cities.sort();
    return ['Todas', ...cities];
  }

  List<String> get _uniqueSpecialties {
    final specs = _appState.consultas.map((e) => e.especialidad).where((e) => e.isNotEmpty).toSet().toList();
    specs.sort();
    return ['Todas', ...specs];
  }

  void _showDetailModal(ConsultaGeneral item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ConsultaDetailSheet(item: item, dateFormat: _dateFormat, birthFormat: _birthDateFormat),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalConsultas = _appState.consultas.length;
    final totalPacientes = _appState.pacientes.isNotEmpty
        ? _appState.pacientes.length
        : _appState.consultas.map((e) => e.paciente).toSet().length;
    final totalDoctores = _appState.doctors.length;
    final especialidadesUnicas = _appState.consultas.map((e) => e.especialidad).toSet().length;

    final filteredList = _filteredConsultas;

    return RefreshIndicator(
      onRefresh: () => _appState.refreshAll(),
      color: AppTheme.primaryTeal,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Dashboard Clínico General',
              subtitle: 'Resumen unificado de atenciones médicas, pacientes y especialistas',
              trailing: ElevatedButton.icon(
                onPressed: _appState.isLoading ? null : () => _appState.refreshAll(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Actualizar'),
              ),
            ),
            const SizedBox(height: 20),

            // Tarjetas de Métricas (KPIs)
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 800;
                return GridView.count(
                  crossAxisCount: isWide ? 4 : (constraints.maxWidth > 500 ? 2 : 1),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: isWide ? 1.8 : 2.2,
                  children: [
                    StatCard(
                      title: 'Total Consultas',
                      value: '$totalConsultas',
                      icon: Icons.assignment_rounded,
                      iconColor: AppTheme.primaryTeal,
                      bgColor: AppTheme.primaryLightTeal,
                      subtitle: 'Registros clínicos activos',
                    ),
                    StatCard(
                      title: 'Pacientes Registrados',
                      value: '$totalPacientes',
                      icon: Icons.people_alt_rounded,
                      iconColor: AppTheme.blueAccent,
                      bgColor: AppTheme.blueBg,
                      subtitle: 'Directorio de pacientes',
                    ),
                    StatCard(
                      title: 'Especialistas Médicos',
                      value: '$totalDoctores',
                      icon: Icons.medical_services_rounded,
                      iconColor: AppTheme.emeraldSuccess,
                      bgColor: AppTheme.emeraldBg,
                      subtitle: 'Cuerpo médico disponible',
                    ),
                    StatCard(
                      title: 'Especialidades',
                      value: '$especialidadesUnicas',
                      icon: Icons.local_hospital_rounded,
                      iconColor: AppTheme.amberWarning,
                      bgColor: AppTheme.amberBg,
                      subtitle: 'Áreas de atención médica',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Filtros y Búsqueda
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Buscar por paciente, médico, especialidad o diagnóstico...',
                            prefixIcon: Icon(Icons.search_rounded, color: AppTheme.slateMuted),
                          ),
                          onChanged: (val) {
                            setState(() => _searchQuery = val);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCity,
                          decoration: const InputDecoration(
                            labelText: 'Filtrar por Ciudad',
                            prefixIcon: Icon(Icons.location_on_rounded, color: AppTheme.slateMuted),
                          ),
                          items: _uniqueCities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedCity = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedSpecialty,
                          decoration: const InputDecoration(
                            labelText: 'Filtrar por Especialidad',
                            prefixIcon: Icon(Icons.category_rounded, color: AppTheme.slateMuted),
                          ),
                          items: _uniqueSpecialties.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedSpecialty = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tabla de Consultas Clínicas
            if (_appState.isLoading && _appState.consultas.isEmpty) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(color: AppTheme.primaryTeal),
                ),
              ),
            ] else if (_appState.lastError != null && _appState.consultas.isEmpty) ...[
              ErrorStateWidget(
                message: _appState.lastError!,
                onRetry: () => _appState.refreshAll(),
              ),
            ] else if (filteredList.isEmpty) ...[
              EmptyStateWidget(
                title: 'No se encontraron registros de consultas',
                message: 'Intenta ajustar tus criterios de búsqueda o recargar los datos.',
                onRetry: () => _appState.refreshAll(),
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
                            'Tabla de Consultas y Atenciones Médicas',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.slateDark,
                            ),
                          ),
                          BadgeTag(
                            text: '${filteredList.length} Registros',
                            bgColor: AppTheme.primaryLightTeal,
                            textColor: AppTheme.primaryDarkTeal,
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
                            columnSpacing: 24,
                            columns: [
                              DataColumn(label: Text('Paciente', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Médico Especialista', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Especialidad', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Ciudad', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Fecha y Hora', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Diagnóstico', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Expediente', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            ],
                            rows: filteredList.map((item) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: AppTheme.primaryLightTeal,
                                          child: Text(
                                            item.paciente.isNotEmpty ? item.paciente[0].toUpperCase() : 'P',
                                            style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryTeal),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(item.paciente, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppTheme.slateDark)),
                                      ],
                                    ),
                                  ),
                                  DataCell(Text('Dr. ${item.doctor}', style: GoogleFonts.inter(color: AppTheme.slateDark))),
                                  DataCell(
                                    BadgeTag(
                                      text: item.especialidad,
                                      textColor: AppTheme.primaryDarkTeal,
                                      bgColor: AppTheme.primaryLightTeal,
                                    ),
                                  ),
                                  DataCell(Text(item.ciudadPaciente.isNotEmpty ? item.ciudadPaciente : 'N/D', style: GoogleFonts.inter(color: AppTheme.slateMuted))),
                                  DataCell(Text(_dateFormat.format(item.fechaHora), style: GoogleFonts.inter(color: AppTheme.slateMuted, fontSize: 12))),
                                  DataCell(
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 180),
                                      child: Text(
                                        item.descripcion,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(fontSize: 12, color: AppTheme.slateDark),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        minimumSize: Size.zero,
                                      ),
                                      onPressed: () => _showDetailModal(item),
                                      icon: const Icon(Icons.visibility_rounded, size: 14),
                                      label: const Text('Ver', style: TextStyle(fontSize: 12)),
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
      ),
    );
  }
}

class _ConsultaDetailSheet extends StatelessWidget {
  final ConsultaGeneral item;
  final DateFormat dateFormat;
  final DateFormat birthFormat;

  const _ConsultaDetailSheet({
    required this.item,
    required this.dateFormat,
    required this.birthFormat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Expediente Clínico',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.slateDark,
                        ),
                      ),
                      Text(
                        'Detalle integral de la atención médica del paciente',
                        style: GoogleFonts.inter(fontSize: 13, color: AppTheme.slateMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const Divider(height: 28),

            // Datos del Paciente
            Text(
              'Información del Paciente',
              style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.slateDark),
            ),
            const SizedBox(height: 12),
            _DetailTile(icon: Icons.person_rounded, label: 'Nombre Completo', value: item.paciente),
            _DetailTile(icon: Icons.cake_rounded, label: 'Fecha de Nacimiento', value: birthFormat.format(item.fechaNacimiento)),
            _DetailTile(icon: Icons.home_rounded, label: 'Dirección', value: item.direccion),
            _DetailTile(icon: Icons.location_on_rounded, label: 'Ciudad', value: item.ciudadPaciente),

            const Divider(height: 28),

            // Datos Médicos
            Text(
              'Información de la Consulta y Especialista',
              style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.slateDark),
            ),
            const SizedBox(height: 12),
            _DetailTile(icon: Icons.medical_services_rounded, label: 'Médico Asignado', value: 'Dr. ${item.doctor}'),
            _DetailTile(icon: Icons.verified_rounded, label: 'Especialidad', value: item.especialidad),
            _DetailTile(icon: Icons.access_time_filled_rounded, label: 'Fecha y Hora Cita', value: dateFormat.format(item.fechaHora)),

            const Divider(height: 28),

            // Diagnóstico y Tratamiento
            Text(
              'Diagnóstico Clínico y Plan de Tratamiento',
              style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.slateDark),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Diagnóstico Clínico:', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.slateDark)),
                  const SizedBox(height: 4),
                  Text(item.descripcion, style: GoogleFonts.inter(fontSize: 13, color: AppTheme.slateDark)),
                  const SizedBox(height: 12),
                  Text('Tratamiento / Prescripción:', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.slateDark)),
                  const SizedBox(height: 4),
                  Text(item.tratamiento, style: GoogleFonts.inter(fontSize: 13, color: AppTheme.slateMuted)),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryTeal),
          const SizedBox(width: 10),
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: GoogleFonts.inter(fontSize: 13, color: AppTheme.slateMuted),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : 'No especificado',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.slateDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
