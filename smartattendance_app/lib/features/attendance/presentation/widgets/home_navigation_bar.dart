// ============================================================================
// ARCHIVO: home_navigation_bar.dart
// QUÉ HACE: Coordina el estado elástico del dock inferior flotante Liquid Glass
//           sin borde, sincroniza pestañas y expone `dockClearance(context)`.
// PARA QUÉ SIRVE: Navegación principal ("Inicio", "Equipos", "Mapa", "Perfil")
//                 con despeje inferior unificado para evitar filas tapadas.
// CÓMO FUNCIONA: Gestiona `AnimationController` y gestos horizontales, delegando
//                el renderizado cristalino a `home_navigation_bar_glass.dart`.
// POR QUÉ: Cumple SRP (< 199 líneas físicas) y libera recursos en `dispose()`.
// ============================================================================

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import 'home_navigation_bar_glass.dart';

/// Barra de navegación inferior flotante estilo iOS Liquid Glass sin borde.
class HomeNavigationBar extends StatefulWidget {
  const HomeNavigationBar({
    super.key,
    required this.currentNav,
    required this.isAdmin,
    required this.onNavChanged,
  });

  /// Altura de despeje inferior para que ninguna fila quede oculta bajo el dock.
  static double dockClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + 120.0;

  final int currentNav;
  final bool isAdmin;
  final ValueChanged<int> onNavChanged;

  @override
  State<HomeNavigationBar> createState() => _HomeNavigationBarState();
}

class _HomeNavigationBarState extends State<HomeNavigationBar>
    with SingleTickerProviderStateMixin {
  static const Cubic _iosSpring = Cubic(0.22, 1.0, 0.36, 1.0);
  late final AnimationController _slotCtrl;
  double _animFromSlot = 0.0, _animToSlot = 0.0;
  double? _dragSlot;
  int _lastHapticSlot = 0;

  List<NavSpec> _specs() => buildDockNavSpecs(isAdmin: widget.isAdmin);

  int _slotForNav(List<NavSpec> items, int nav) =>
      items.indexWhere((e) => e.index == nav).clamp(0, items.length - 1);

  double get _currentSlot {
    if (_dragSlot != null) return _dragSlot!;
    final t = _iosSpring.transform(_slotCtrl.value.clamp(0.0, 1.0));
    return lerpDouble(_animFromSlot, _animToSlot, t) ?? _animToSlot;
  }

  @override
  void initState() {
    super.initState();
    _slotCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1.0);
    final initial = _slotForNav(_specs(), widget.currentNav).toDouble();
    _animFromSlot = _animToSlot = initial;
    _lastHapticSlot = initial.round();
  }

  @override
  void didUpdateWidget(covariant HomeNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _slotForNav(_specs(), widget.currentNav).toDouble();
    if (_dragSlot == null && (target - _animToSlot).abs() > 0.01) _animateToSlot(target);
  }

  void _animateToSlot(double target) {
    _animFromSlot = _currentSlot;
    _animToSlot = target;
    _lastHapticSlot = target.round();
    _slotCtrl.forward(from: 0.0);
  }

  void _updateDrag(double localDx, double width, List<NavSpec> items) {
    if (width <= 0 || items.isEmpty) return;
    final raw = ((localDx / width) * items.length - 0.5)
        .clamp(0.0, (items.length - 1).toDouble());
    final nearest = raw.round().clamp(0, items.length - 1);
    if (nearest != _lastHapticSlot) {
      _lastHapticSlot = nearest;
      HapticFeedback.selectionClick();
      widget.onNavChanged(items[nearest].index);
    }
    setState(() => _dragSlot = raw);
  }

  void _endDrag(List<NavSpec> items) {
    final current = _dragSlot;
    if (current == null) return;
    final targetSlot = current.round().clamp(0, items.length - 1);
    final targetSpec = items[targetSlot];
    _dragSlot = null;
    _animFromSlot = current;
    _animToSlot = targetSlot.toDouble();
    _slotCtrl.forward(from: 0.0);
    if (targetSpec.index != widget.currentNav) HapticFeedback.selectionClick();
    widget.onNavChanged(targetSpec.index);
  }

  @override
  void dispose() {
    _slotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final items = _specs();

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.05,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: RepaintBoundary(
                child: LiquidGlassDockCapsule(
                  isDark: isDark,
                  child: SizedBox(
                    height: 54,
                    child: Padding(
                      padding: const EdgeInsets.all(3.5),
                      child: LayoutBuilder(
                        builder: (_, c) => AnimatedBuilder(
                          animation: _slotCtrl,
                          builder: (_, __) {
                            final slot = _currentSlot.clamp(0.0, (items.length - 1).toDouble());
                            final alignX = items.length <= 1 ? 0.0 : -1.0 + (2.0 * slot / (items.length - 1));
                            final inFlight = _slotCtrl.isAnimating ? math.sin(_slotCtrl.value * math.pi) : 0.0;
                            final lensScale = _dragSlot != null ? 1.03 : (1.0 + inFlight * 0.02);
                            return _buildTrack(c.maxWidth, items, slot, alignX, lensScale, isDark);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrack(double width, List<NavSpec> items, double slot, double alignX, double lensScale, bool isDark) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final s = ((d.localPosition.dx / width) * items.length).floor().clamp(0, items.length - 1);
          if (items[s].index != widget.currentNav) HapticFeedback.selectionClick();
          _animateToSlot(s.toDouble());
          widget.onNavChanged(items[s].index);
        },
        onHorizontalDragStart: (d) {
          _slotCtrl.stop();
          HapticFeedback.lightImpact();
          _updateDrag(d.localPosition.dx, width, items);
        },
        onHorizontalDragUpdate: (d) => _updateDrag(d.localPosition.dx, width, items),
        onHorizontalDragEnd: (_) => _endDrag(items),
        onHorizontalDragCancel: () => _endDrag(items),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment(alignX, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / items.length,
                heightFactor: 1,
                child: Transform.scale(scale: lensScale, child: const RoyalBlueActivePill()),
              ),
            ),
            Row(children: [
              for (var i = 0; i < items.length; i++)
                LiquidGlassDockItem(spec: items[i], slotIndex: i, currentSlot: slot, isDark: isDark),
            ]),
          ],
        ),
      );
}
