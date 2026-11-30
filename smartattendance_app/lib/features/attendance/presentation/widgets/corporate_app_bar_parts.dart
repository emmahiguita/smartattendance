// ============================================================================
// ARCHIVO: corporate_app_bar_parts.dart
// QUÉ HACE: Define los subcomponentes visuales reutilizables de la barra
//           superior corporativa (`BuenTiempoBrandPill`, `WhiteCircleButton` y
//           `BrownGreenClockPainter`).
// PARA QUÉ SIRVE: Desacopla la pintura y píldoras 3D de `corporate_app_bar.dart`
//                 manteniendo responsabilidad única y código legible.
// CÓMO FUNCIONA: Renderiza la insignia corporativa y botones circulares con
//                gradiente suave, sombra ambiental y trazado vectorial nítido.
// POR QUÉ: Cumple SRP y mantiene ambos archivos muy por debajo de 199 líneas.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../shared/widgets/buen_tiempo_emblem_painter.dart';

/// Píldora corporativa blanca con el emblema y marca "BuenTiempo".
class BuenTiempoBrandPill extends StatelessWidget {
  /// Crea la píldora de marca para la barra superior.
  const BuenTiempoBrandPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF001233).withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 3.5),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CustomPaint(
            size: Size(22, 22),
            painter: BuenTiempoEmblemPainter(
              clockColor: Color(0xFF0F172A),
              checkColor: Color(0xFF16A34A),
            ),
          ),
          const SizedBox(width: 6),
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.35,
                height: 1.05,
              ),
              children: [
                TextSpan(
                  text: 'Buen',
                  style: TextStyle(color: Color(0xFF0F172A)),
                ),
                TextSpan(
                  text: 'Tiempo',
                  style: TextStyle(color: Color(0xFF16A34A)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón circular blanco con sombra ambiental para acciones de la AppBar.
class WhiteCircleActionButton extends StatelessWidget {
  /// Crea un botón circular accesible de 34x34 con área táctil limpia.
  const WhiteCircleActionButton({
    super.key,
    required this.onTap,
    required this.child,
    this.tooltip,
  });

  final VoidCallback onTap;
  final Widget child;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF001233).withValues(alpha: 0.28),
              blurRadius: 9,
              offset: const Offset(0, 3.5),
            ),
          ],
        ),
        child: child,
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Pintor vectorial del ícono de reloj de historial (aro café y manecilla verde).
class BrownGreenClockPainter extends CustomPainter {
  /// Crea el pintor vectorial de reloj para el botón de historial.
  const BrownGreenClockPainter({
    required this.clockColor,
    required this.handColor,
  });

  final Color clockColor, handColor;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = clockColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.85
        ..isAntiAlias = true,
    );
    final hp = Paint()
      ..color = handColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawLine(c, Offset(c.dx, c.dy - r * 0.56), hp);
    canvas.drawLine(c, Offset(c.dx + r * 0.44, c.dy + r * 0.22), hp);
  }

  @override
  bool shouldRepaint(covariant BrownGreenClockPainter oldDelegate) => false;
}
