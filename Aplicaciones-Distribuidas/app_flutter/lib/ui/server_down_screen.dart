import 'package:flutter/material.dart';

import '../data/product_repository.dart';
import 'inventory_controller.dart';

/// Pantalla de error total del servidor (Flask y .NET ambos caídos).
///
/// Se navega hacia aquí automáticamente cuando se detecta
/// [ConnectionMode.offline] y se cierra sola —sin intervención del usuario—
/// en cuanto cualquier backend se recupera, mostrando el aviso "estamos de vuelta"
/// en la pantalla de inventario.
class ServerDownScreen extends StatefulWidget {
  const ServerDownScreen({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<ServerDownScreen> createState() => _ServerDownScreenState();
}

class _ServerDownScreenState extends State<ServerDownScreen> {
  /// Evita llamadas múltiples a pop() si notifyListeners se dispara más de una
  /// vez durante la misma transición de modo.
  bool _popping = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdate);
  }

  void _onControllerUpdate() {
    if (!mounted || _popping) return;
    if (widget.controller.connectionMode != ConnectionMode.offline) {
      _popping = true;
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 600;
    final isMedium = width < 900;

    // PopScope(canPop:false) impide que el usuario retroceda manualmente
    // a la pantalla de inventario mientras el servidor sigue caído.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7F9),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Navbar(isCompact: isCompact),
              Expanded(
                child: SingleChildScrollView(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1148),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isCompact ? 16.0 : isMedium ? 25.0 : 0.0,
                          isCompact ? 30.0 : isMedium ? 40.0 : 48.0,
                          isCompact ? 16.0 : isMedium ? 25.0 : 0.0,
                          isCompact ? 30.0 : 60.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PageHeader(
                              isCompact: isCompact,
                              isMedium: isMedium,
                            ),
                            const SizedBox(height: 34),
                            _MaintenanceCard(isCompact: isCompact),
                            const SizedBox(height: 18),
                            _Footer(isCompact: isCompact),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// NAVBAR
// ─────────────────────────────────────────────────────────────────

class _Navbar extends StatelessWidget {
  const _Navbar({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isCompact ? 68.0 : 76.0,
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 18.0 : 26.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFD9DEE7))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Marca — mismo estilo que InventoryScreen
          Text(
            'almacén',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: isCompact ? 22.0 : 28.0,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: const Color(0xFF292D3A),
            ),
          ),

          // Controles derechos
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Indicador de estado (oculto en móvil compacto)
              if (!isCompact) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD39B19),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Servidor no disponible',
                  style: TextStyle(fontSize: 14, color: Color(0xFF3F4350)),
                ),
                const SizedBox(width: 28),
              ],

              // Botón "?"
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF6B7280), width: 2),
                ),
                child: const Center(
                  child: Text(
                    '?',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5F6675),
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// ENCABEZADO DE PÁGINA
// ─────────────────────────────────────────────────────────────────

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.isCompact, required this.isMedium});

  final bool isCompact;
  final bool isMedium;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Servicio temporalmente no disponible',
          style: TextStyle(
            fontSize: isCompact ? 30.0 : isMedium ? 36.0 : 42.0,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.2,
            color: const Color(0xFF292D3A),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Estamos teniendo dificultades para conectar con el servidor.',
          style: TextStyle(
            fontSize: isCompact ? 14.0 : 16.0,
            color: const Color(0xFF626A7A),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// TARJETA DE MANTENIMIENTO
// ─────────────────────────────────────────────────────────────────

class _MaintenanceCard extends StatelessWidget {
  const _MaintenanceCard({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: isCompact ? 430.0 : 480.0),
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 22.0 : 50.0,
        vertical: isCompact ? 45.0 : 70.0,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD9DEE7)),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _ServerIcon(),
              const SizedBox(height: 28),
              const _StatusBadge(),
              const SizedBox(height: 20),

              // Título principal
              Text(
                'El servicio se encuentra temporalmente fuera de línea',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 27.0 : 34.0,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.7,
                  color: const Color(0xFF292D3A),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 18),

              // Descripción
              Text(
                'No podemos establecer conexión con el servidor en este momento. '
                'El sistema está realizando las acciones necesarias para restablecer '
                'el servicio. Gracias por tu paciencia.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompact ? 14.0 : 16.0,
                  color: const Color(0xFF626A7A),
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 35),

              // Cuadrícula de información
              _InfoGrid(isCompact: isCompact),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// ICONO DEL SERVIDOR (círculo + cuerpo del servidor + badge de alerta)
// ─────────────────────────────────────────────────────────────────

class _ServerIcon extends StatelessWidget {
  const _ServerIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
          // Círculo de fondo
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F3FA),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFDBE1EE)),
            ),
            child: const Center(child: _ServerBody()),
          ),

          // Insignia roja "!"
          Positioned(
            right: 5,
            bottom: 8,
            child: Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(
                color: const Color(0xFFDC5A5A),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF0F3FA), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFDC5A5A).withValues(alpha: 0.25),
                    blurRadius: 7,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  '!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServerBody extends StatelessWidget {
  const _ServerBody();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 52,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFF2F478D), width: 2),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2F478D).withValues(alpha: 0.12),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [_ServerLine(), _ServerLine(), _ServerLine()],
      ),
    );
  }
}

class _ServerLine extends StatelessWidget {
  const _ServerLine();

  Widget _dot() => Container(
    width: 4,
    height: 4,
    decoration: const BoxDecoration(
      color: Color(0xFF9AA4B5),
      shape: BoxShape.circle,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 10,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1F7),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _dot(),
          const SizedBox(width: 4),
          _dot(),
          const SizedBox(width: 4),
          _dot(),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// INSIGNIA DE ESTADO
// ─────────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4E8),
        border: Border.all(color: const Color(0xFFEADFBF)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 7,
            height: 7,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFD39B19),
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(width: 8),
          Text(
            'SERVIDOR NO DISPONIBLE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF866B20),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// CUADRÍCULA DE INFORMACIÓN
// ─────────────────────────────────────────────────────────────────

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return const Column(
        children: [
          _InfoCard(
            label: 'Estado del sistema',
            value: 'Servidor no disponible',
          ),
          SizedBox(height: 14),
          _InfoCard(label: 'Recuperación', value: 'Restauración automática'),
        ],
      );
    }
    return const Row(
      children: [
        Expanded(
          child: _InfoCard(
            label: 'Estado del sistema',
            value: 'Servidor no disponible',
          ),
        ),
        SizedBox(width: 14),
        Expanded(
          child: _InfoCard(
            label: 'Recuperación',
            value: 'Restauración automática',
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        border: Border.all(color: const Color(0xFFE1E5EB)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF8A92A1),
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF404756),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// PIE DE PÁGINA
// ─────────────────────────────────────────────────────────────────

class _Footer extends StatelessWidget {
  const _Footer({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, color: Color(0xFF89919F));

    if (isCompact) {
      return const Column(
        children: [
          Text(
            'Sistema de Gestión de Almacén',
            style: style,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'Plataforma de Alta Disponibilidad',
            style: style,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return const Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Sistema de Gestión de Almacén', style: style),
        Text('Plataforma de Alta Disponibilidad', style: style),
      ],
    );
  }
}
