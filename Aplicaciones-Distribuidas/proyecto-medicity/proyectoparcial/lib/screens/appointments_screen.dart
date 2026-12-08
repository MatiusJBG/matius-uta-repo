import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/dto_models.dart';
import '../models/consulta_general.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../widgets/custom_inputs.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();
  final AppState _appState = AppState();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  // Formulario Crear Cita
  final _createFormKey = GlobalKey<FormState>();
  int? _createSelectedPacienteId;
  int? _createSelectedDoctorId;
  DateTime _createSelectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _createSelectedTime = const TimeOfDay(hour: 9, minute: 0);
  bool _isCreating = false;

  // Formulario Actualizar Cita
  final _updateFormKey = GlobalKey<FormState>();
  int? _selectedCitaNumToUpdate;
  int? _updateSelectedPacienteId;
  int? _updateSelectedDoctorId;
  DateTime _updateSelectedDate = DateTime.now().add(const Duration(days: 2));
  TimeOfDay _updateSelectedTime = const TimeOfDay(hour: 10, minute: 30);
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _appState.addListener(_onStateChange);
    if (_appState.consultas.isEmpty && !_appState.isLoading) {
      _appState.refreshAll();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _appState.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  Future<void> _selectDateTime({
    required BuildContext context,
    required DateTime initialDate,
    required TimeOfDay initialTime,
    required Function(DateTime date, TimeOfDay time) onSelected,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final effectiveInitialDate = initialDate.isBefore(today) ? today : initialDate;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: effectiveInitialDate,
      firstDate: today,
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryTeal,
              onPrimary: Colors.white,
              onSurface: AppTheme.slateDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null && context.mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: initialTime,
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: AppTheme.primaryTeal,
                onPrimary: Colors.white,
                onSurface: AppTheme.slateDark,
              ),
            ),
            child: child!,
          );
        },
      );

      if (pickedTime != null && context.mounted) {
        final combined = _combineDateAndTime(pickedDate, pickedTime);
        if (combined.isBefore(DateTime.now())) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se puede seleccionar una fecha u hora pasada.'),
              backgroundColor: AppTheme.roseDanger,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        onSelected(pickedDate, pickedTime);
      }
    }
  }

  DateTime _combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _submitCreateCita() async {
    if (!_createFormKey.currentState!.validate()) return;

    final pacienteId = _createSelectedPacienteId ?? (_appState.pacientes.isNotEmpty ? _appState.pacientes.first.id : null);
    final doctorId = _createSelectedDoctorId ?? (_appState.doctors.isNotEmpty ? _appState.doctors.first.id : null);

    if (pacienteId == null || doctorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor seleccione un paciente y un médico válidos'),
          backgroundColor: AppTheme.amberWarning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final fechaFinal = _combineDateAndTime(_createSelectedDate, _createSelectedTime);
    if (fechaFinal.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La fecha y hora de la cita no pueden ser anteriores al momento actual.'),
          backgroundColor: AppTheme.roseDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    final dto = CitaCrearDto(
      idPaciente: pacienteId,
      idDoctor: doctorId,
      fechaHora: fechaFinal,
    );

    final res = await _apiService.insertarCita(dto);

    if (mounted) {
      setState(() => _isCreating = false);

      if (res.success) {
        _appState.onCitaModified();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message),
            backgroundColor: AppTheme.emeraldSuccess,
            behavior: SnackBarBehavior.floating,
          ),
        );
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

  Future<void> _submitUpdateCita() async {
    if (!_updateFormKey.currentState!.validate()) return;

    final idCita = _selectedCitaNumToUpdate ?? (_appState.consultas.isNotEmpty ? _appState.consultas.first.num : null);

    if (idCita == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor seleccione la cita a reprogramar'),
          backgroundColor: AppTheme.amberWarning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final pacienteId = _updateSelectedPacienteId ?? (_appState.pacientes.isNotEmpty ? _appState.pacientes.first.id : 1);
    final doctorId = _updateSelectedDoctorId ?? (_appState.doctors.isNotEmpty ? _appState.doctors.first.id : 1);

    final fechaFinal = _combineDateAndTime(_updateSelectedDate, _updateSelectedTime);
    if (fechaFinal.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La fecha y hora reprogramada no pueden ser anteriores al momento actual.'),
          backgroundColor: AppTheme.roseDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isUpdating = true);

    final dto = UpdateCitasDto(
      idPaciente: pacienteId,
      idDoctor: doctorId,
      fechaHora: fechaFinal,
    );

    final res = await _apiService.actualizarCita(idCita, dto);

    if (mounted) {
      setState(() => _isUpdating = false);

      if (res.success) {
        _appState.onCitaModified();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.message),
            backgroundColor: AppTheme.emeraldSuccess,
            behavior: SnackBarBehavior.floating,
          ),
        );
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

  void _prefillUpdateForm(ConsultaGeneral consulta) {
    _selectedCitaNumToUpdate = consulta.num;
    _updateSelectedDate = consulta.fechaHora;
    _updateSelectedTime = TimeOfDay.fromDateTime(consulta.fechaHora);

    final matchedPac = _appState.pacientes.where((p) => p.nombre.toLowerCase() == consulta.paciente.toLowerCase()).firstOrNull;
    if (matchedPac != null) {
      _updateSelectedPacienteId = matchedPac.id;
    }

    final matchedDoc = _appState.doctors.where((d) => d.nombre.toLowerCase() == consulta.doctor.toLowerCase()).firstOrNull;
    if (matchedDoc != null) {
      _updateSelectedDoctorId = matchedDoc.id;
    }

    _tabController.animateTo(1);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cita de ${consulta.paciente} cargada para reprogramación'),
        backgroundColor: AppTheme.blueAccent,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final citas = _appState.consultas;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Gestión y Agendamiento de Citas',
            subtitle: 'Programación de nuevas consultas médicas y reprogramación de horarios',
            trailing: ElevatedButton.icon(
              onPressed: _appState.isLoading ? null : () => _appState.refreshAll(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualizar'),
            ),
          ),
          const SizedBox(height: 20),

          // Tabs
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppTheme.primaryTeal,
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.slateMuted,
              labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
              tabs: const [
                Tab(
                  icon: Icon(Icons.add_circle_outline_rounded, size: 18),
                  text: 'Agendar Nueva Cita',
                ),
                Tab(
                  icon: Icon(Icons.edit_calendar_rounded, size: 18),
                  text: 'Reprogramar Cita',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tab views
          SizedBox(
            height: 520,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCreateCitaTab(),
                _buildUpdateCitaTab(),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Tabla de Citas Médicas
          if (_appState.isLoading && citas.isEmpty) ...[
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: AppTheme.primaryTeal),
              ),
            ),
          ] else if (citas.isEmpty) ...[
            const EmptyStateWidget(
              title: 'No hay citas registradas',
              message: 'Agende una nueva cita médica usando el formulario superior.',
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
                          'Tabla de Citas Médicas Programadas',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slateDark,
                          ),
                        ),
                        BadgeTag(
                          text: '${citas.length} Citas Registradas',
                          bgColor: AppTheme.blueBg,
                          textColor: AppTheme.blueAccent,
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
                            DataColumn(label: Text('Paciente', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Médico Responsable', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Especialidad', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Fecha y Hora Programada', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            DataColumn(label: Text('Acciones', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                          ],
                          rows: citas.map((c) {
                            return DataRow(
                              cells: [
                                DataCell(
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor: AppTheme.primaryLightTeal,
                                        child: Text(
                                          c.paciente.isNotEmpty ? c.paciente[0].toUpperCase() : 'P',
                                          style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryTeal),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(c.paciente, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppTheme.slateDark)),
                                    ],
                                  ),
                                ),
                                DataCell(Text('Dr. ${c.doctor}', style: GoogleFonts.inter(color: AppTheme.slateDark, fontWeight: FontWeight.w500))),
                                DataCell(
                                  BadgeTag(
                                    text: c.especialidad,
                                    textColor: AppTheme.primaryDarkTeal,
                                    bgColor: AppTheme.primaryLightTeal,
                                  ),
                                ),
                                DataCell(Text(_dateFormat.format(c.fechaHora), style: GoogleFonts.inter(color: AppTheme.slateDark, fontSize: 13))),
                                DataCell(
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      minimumSize: Size.zero,
                                    ),
                                    onPressed: () => _prefillUpdateForm(c),
                                    icon: const Icon(Icons.edit_calendar_rounded, size: 14),
                                    label: const Text('Reprogramar', style: TextStyle(fontSize: 12)),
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

  Widget _buildCreateCitaTab() {
    final combinedDateTime = _combineDateAndTime(_createSelectedDate, _createSelectedTime);
    final pacientesList = _appState.pacientes;
    final doctorsList = _appState.doctors;

    final initialPacId = _createSelectedPacienteId ?? (pacientesList.isNotEmpty ? pacientesList.first.id : null);
    final initialDocId = _createSelectedDoctorId ?? (doctorsList.isNotEmpty ? doctorsList.first.id : null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _createFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Datos de la Nueva Cita Médica',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.slateDark,
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: initialPacId,
                      decoration: const InputDecoration(
                        labelText: 'Seleccionar Paciente',
                        prefixIcon: Icon(Icons.person_rounded, color: AppTheme.slateMuted),
                      ),
                      items: pacientesList.isNotEmpty
                          ? pacientesList
                              .map((p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      p.nombre,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList()
                          : [
                              const DropdownMenuItem(value: 1, child: Text('Paciente Predeterminado')),
                            ],
                      onChanged: (val) {
                        if (val != null) setState(() => _createSelectedPacienteId = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: initialDocId,
                      decoration: const InputDecoration(
                        labelText: 'Seleccionar Médico Especialista',
                        prefixIcon: Icon(Icons.medical_services_rounded, color: AppTheme.slateMuted),
                      ),
                      items: doctorsList.isNotEmpty
                          ? doctorsList
                              .map((d) => DropdownMenuItem(
                                    value: d.id,
                                    child: Text(
                                      'Dr. ${d.nombre} (${d.especialidad})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList()
                          : [
                              const DropdownMenuItem(value: 1, child: Text('Doctor Predeterminado')),
                            ],
                      onChanged: (val) {
                        if (val != null) setState(() => _createSelectedDoctorId = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Selector de Fecha y Hora
              InkWell(
                onTap: () => _selectDateTime(
                  context: context,
                  initialDate: _createSelectedDate,
                  initialTime: _createSelectedTime,
                  onSelected: (d, t) => setState(() {
                    _createSelectedDate = d;
                    _createSelectedTime = t;
                  }),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLightTeal,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.calendar_month_rounded, color: AppTheme.primaryTeal, size: 22),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fecha y Hora Seleccionada',
                              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.slateMuted),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _dateFormat.format(combinedDateTime),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.slateDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.edit_calendar_rounded, color: AppTheme.primaryTeal),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    onPressed: _isCreating ? null : _submitCreateCita,
                    icon: _isCreating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.add_task_rounded, size: 18),
                    label: Text(_isCreating ? 'Guardando Cita...' : 'Confirmar y Guardar Cita'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpdateCitaTab() {
    final combinedDateTime = _combineDateAndTime(_updateSelectedDate, _updateSelectedTime);
    final citas = _appState.consultas;
    final pacientesList = _appState.pacientes;
    final doctorsList = _appState.doctors;

    final currentCitaNum = _selectedCitaNumToUpdate ?? (citas.isNotEmpty ? citas.first.num : null);
    final initialPacId = _updateSelectedPacienteId ?? (pacientesList.isNotEmpty ? pacientesList.first.id : null);
    final initialDocId = _updateSelectedDoctorId ?? (doctorsList.isNotEmpty ? doctorsList.first.id : null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _updateFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reprogramar / Modificar Cita Existente',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.slateDark,
                ),
              ),
              const SizedBox(height: 16),

              if (citas.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: currentCitaNum,
                  decoration: const InputDecoration(
                    labelText: 'Seleccionar Cita Médica a Reprogramar',
                    prefixIcon: Icon(Icons.event_available_rounded, color: AppTheme.slateMuted),
                  ),
                  items: citas.map((c) => DropdownMenuItem(
                    value: c.num,
                    child: Text(
                      '${c.paciente} — Dr. ${c.doctor} (${_dateFormat.format(c.fechaHora)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  )).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      final selectedC = citas.where((c) => c.num == val).firstOrNull;
                      if (selectedC != null) {
                        _prefillUpdateForm(selectedC);
                      } else {
                        setState(() => _selectedCitaNumToUpdate = val);
                      }
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: initialPacId,
                      decoration: const InputDecoration(
                        labelText: 'Paciente',
                        prefixIcon: Icon(Icons.person_rounded, color: AppTheme.slateMuted),
                      ),
                      items: pacientesList.isNotEmpty
                          ? pacientesList
                              .map((p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      p.nombre,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList()
                          : [
                              const DropdownMenuItem(value: 1, child: Text('Paciente Predeterminado')),
                            ],
                      onChanged: (val) {
                        if (val != null) setState(() => _updateSelectedPacienteId = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: initialDocId,
                      decoration: const InputDecoration(
                        labelText: 'Médico Responsable',
                        prefixIcon: Icon(Icons.medical_services_rounded, color: AppTheme.slateMuted),
                      ),
                      items: doctorsList.isNotEmpty
                          ? doctorsList
                              .map((d) => DropdownMenuItem(
                                    value: d.id,
                                    child: Text(
                                      'Dr. ${d.nombre} (${d.especialidad})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList()
                          : [
                              const DropdownMenuItem(value: 1, child: Text('Doctor Predeterminado')),
                            ],
                      onChanged: (val) {
                        if (val != null) setState(() => _updateSelectedDoctorId = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Selector de Fecha y Hora
              InkWell(
                onTap: () => _selectDateTime(
                  context: context,
                  initialDate: _updateSelectedDate,
                  initialTime: _updateSelectedTime,
                  onSelected: (d, t) => setState(() {
                    _updateSelectedDate = d;
                    _updateSelectedTime = t;
                  }),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.blueBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.update_rounded, color: AppTheme.blueAccent, size: 22),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nueva Fecha y Hora',
                              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.slateMuted),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _dateFormat.format(combinedDateTime),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.slateDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.edit_calendar_rounded, color: AppTheme.blueAccent),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.blueAccent),
                    onPressed: _isUpdating ? null : _submitUpdateCita,
                    icon: _isUpdating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.save_as_rounded, size: 18),
                    label: Text(_isUpdating ? 'Actualizando...' : 'Actualizar Cita Médica'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
