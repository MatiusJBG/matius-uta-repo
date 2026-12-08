import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../models/paciente.dart';
import '../models/dto_models.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../widgets/custom_inputs.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final AppState _appState = AppState();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onStateChange);
    if (_appState.pacientes.isEmpty && !_appState.isLoading) {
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

  List<Paciente> get _filteredPatients {
    final list = _appState.pacientes;
    if (_searchQuery.isEmpty) return list;
    final query = _searchQuery.toLowerCase();
    return list.where((p) {
      return p.nombre.toLowerCase().contains(query) ||
          p.direccion.toLowerCase().contains(query);
    }).toList();
  }

  void _openEditDialog(Paciente paciente) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _EditPatientDialog(paciente: paciente),
    );
  }

  @override
  Widget build(BuildContext context) {
    final patientsList = _filteredPatients;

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
              title: 'Directorio de Pacientes',
              subtitle: 'Listado oficial y actualización de datos de pacientes',
              trailing: ElevatedButton.icon(
                onPressed: _appState.isLoading ? null : () => _appState.refreshAll(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Actualizar'),
              ),
            ),
            const SizedBox(height: 20),

            // Buscador
            TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar paciente por nombre o dirección...',
                prefixIcon: Icon(Icons.search_rounded, color: AppTheme.slateMuted),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val);
              },
            ),
            const SizedBox(height: 20),

            if (_appState.isLoading && _appState.pacientes.isEmpty) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(48),
                  child: CircularProgressIndicator(color: AppTheme.primaryTeal),
                ),
              ),
            ] else if (_appState.lastError != null && _appState.pacientes.isEmpty) ...[
              ErrorStateWidget(
                message: _appState.lastError!,
                onRetry: () => _appState.refreshAll(),
              ),
            ] else if (patientsList.isEmpty) ...[
              EmptyStateWidget(
                title: 'No se encontraron pacientes',
                message: 'No existen pacientes que coincidan con la búsqueda.',
                icon: Icons.person_off_rounded,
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
                            'Tabla de Pacientes Registrados',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.slateDark,
                            ),
                          ),
                          BadgeTag(
                            text: '${patientsList.length} Pacientes',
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
                              DataColumn(label: Text('Nombre Completo', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Fecha Nacimiento', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Edad', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Dirección Domiciliaria', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                              DataColumn(label: Text('Acciones', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: AppTheme.slateDark))),
                            ],
                            rows: patientsList.map((p) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: AppTheme.primaryLightTeal,
                                          child: Text(
                                            p.nombre.isNotEmpty ? p.nombre[0].toUpperCase() : 'P',
                                            style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryTeal),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(p.nombre, style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: AppTheme.slateDark)),
                                      ],
                                    ),
                                  ),
                                  DataCell(Text(_dateFormat.format(p.fechaNacimiento), style: GoogleFonts.inter(color: AppTheme.slateMuted, fontSize: 13))),
                                  DataCell(
                                    BadgeTag(
                                      text: '${p.edad} años',
                                      bgColor: const Color(0xFFF1F5F9),
                                      textColor: AppTheme.slateDark,
                                    ),
                                  ),
                                  DataCell(
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 240),
                                      child: Text(
                                        p.direccion.isNotEmpty ? p.direccion : 'Sin dirección registrada',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(color: AppTheme.slateDark, fontSize: 13),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        minimumSize: Size.zero,
                                      ),
                                      onPressed: () => _openEditDialog(p),
                                      icon: const Icon(Icons.edit_rounded, size: 14),
                                      label: const Text('Editar', style: TextStyle(fontSize: 12)),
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

class _EditPatientDialog extends StatefulWidget {
  final Paciente paciente;

  const _EditPatientDialog({
    required this.paciente,
  });

  @override
  State<_EditPatientDialog> createState() => _EditPatientDialogState();
}

class _EditPatientDialogState extends State<_EditPatientDialog> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final AppState _appState = AppState();

  late TextEditingController _nombreCtrl;
  late TextEditingController _direccionCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.paciente.nombre);
    _direccionCtrl = TextEditingController(text: widget.paciente.direccion);
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _direccionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final nombreNuevo = _nombreCtrl.text.trim();
    final direccionNueva = _direccionCtrl.text.trim();

    final dto = ActualizarPacienteDto(
      nombre: nombreNuevo,
      direccion: direccionNueva,
    );

    final res = await _apiService.actualizarPaciente(widget.paciente.id, dto);

    if (mounted) {
      setState(() => _isSaving = false);

      if (res.success) {
        _appState.updatePacienteLocal(widget.paciente.id, nombreNuevo, direccionNueva);

        Navigator.of(context).pop();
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

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLightTeal,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.person_outline_rounded, color: AppTheme.primaryTeal, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Actualizar Paciente',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slateDark,
                          ),
                        ),
                        Text(
                          'Registro Clínico Oficial',
                          style: GoogleFonts.inter(fontSize: 12, color: AppTheme.slateMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nombreCtrl,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Nombre Completo',
                  hintText: 'Ej. Juan Pérez',
                  prefixIcon: Icon(Icons.badge_rounded, color: AppTheme.slateMuted),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'El nombre es obligatorio';
                  if (val.trim().length < 3) return 'El nombre debe tener al menos 3 caracteres';
                  if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$').hasMatch(val.trim())) {
                    return 'Solo se permiten letras y espacios (sin números, emojis ni caracteres especiales)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _direccionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Dirección Domiciliaria',
                  hintText: 'Ej. Av. 9 de Octubre y Boyacá',
                  prefixIcon: Icon(Icons.home_rounded, color: AppTheme.slateMuted),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'La dirección es obligatoria';
                  if (val.trim().length < 4) return 'La dirección debe tener al menos 4 caracteres';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _submit,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: Text(_isSaving ? 'Guardando...' : 'Guardar Cambios'),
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
