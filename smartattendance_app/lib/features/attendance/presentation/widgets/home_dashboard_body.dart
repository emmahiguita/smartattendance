// ============================================================================
// ARCHIVO: home_dashboard_body.dart
// QUÉ HACE: Cuerpo principal adaptativo de Inicio (móvil y escritorio) con
//           olas azules vectoriales y despeje inferior seguro sobre el dock.
// PARA QUÉ SIRVE: Presenta marcación, horario, estado GPS y visor cartográfico
//                 sin solapamientos bajo el dock ni distorsión de altura.
// CÓMO FUNCIONA: En `< 820px` apila en columna única; en `>= 820px` distribuye
//                2 columnas (11:10) dentro de 1060px y usa `dockClearance`.
// POR QUÉ: Evita que la última tarjeta quede bajo el dock (< 199 líneas).
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../photo_attendance/domain/work_schedule.dart';
import '../../domain/entities/attendance_entity.dart';
import 'home_attendance_column.dart';
import 'home_header.dart';
import 'home_navigation_bar.dart';
import 'home_visual_map_card.dart';
import 'royal_blue_wave_painter.dart';

/// Cuerpo principal de la pestaña Inicio con diseño adaptativo y olas 3D.
class HomeDashboardBody extends StatelessWidget {
  final dynamic user;
  final List<AttendanceEntity> records;
  final double? latitude, longitude, accuracy, distanceMeters, zoneLat, zoneLng, zoneRadius;
  final bool isLoadingLocation;
  final bool? isInsideZone, hasFix, registering;
  final String? zoneName, address, coords, nextTipo;
  final WorkSchedule? schedule;
  final int assignedOvertimeMinutes;
  final VoidCallback onRefreshLocation;
  final ValueChanged<String?>? onSelectMark;
  final VoidCallback? onRegisterAttendance, onOpenStaff;

  const HomeDashboardBody({
    super.key,
    required this.user,
    required this.records,
    required this.isLoadingLocation,
    required this.onRefreshLocation,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.onSelectMark,
    this.isInsideZone,
    this.distanceMeters,
    this.zoneName,
    this.zoneLat,
    this.zoneLng,
    this.zoneRadius,
    this.schedule,
    this.assignedOvertimeMinutes = 0,
    this.address,
    this.coords,
    this.hasFix,
    this.nextTipo,
    this.registering,
    this.onRegisterAttendance,
    this.onOpenStaff,
  });

  /// Visor cartográfico de estado actual con altura adaptable.
  Widget _mapWidget({double mapHeight = 116.0}) => HomeVisualMapCard(
        latitude: latitude,
        longitude: longitude,
        accuracy: accuracy,
        zoneLat: zoneLat,
        zoneLng: zoneLng,
        zoneRadius: zoneRadius,
        zoneName: zoneName,
        isInsideZone: isInsideZone,
        distanceMeters: distanceMeters,
        onRefresh: onRefreshLocation,
        mapHeight: mapHeight,
      );

  /// Distribuye las tarjetas en 1 columna (móvil) o 2 columnas (escritorio).
  Widget _cardsBlock(
    BuildContext context, {
    required bool isDesktop,
    required double mobileMapHeight,
  }) {
    final isDark = context.isDark;
    final div = Divider(
      height: 1,
      thickness: 0.6,
      color: isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0),
    );
    final leftCol = HomeAttendanceColumn(
      records: records,
      divider: div,
      assignedOvertimeMinutes: assignedOvertimeMinutes,
      schedule: schedule,
      isInsideZone: isInsideZone,
      zoneName: zoneName,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      zoneLat: zoneLat,
      zoneLng: zoneLng,
      zoneRadius: zoneRadius,
      onSelectMark: onSelectMark,
    );
    if (!isDesktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [leftCol, div, _mapWidget(mapHeight: mobileMapHeight)],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 11, child: leftCol),
        const SizedBox(width: 26),
        Expanded(flex: 10, child: _mapWidget(mapHeight: 236.0)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 820;
          final pad = MediaQuery.paddingOf(context);
          final topBarOffset = pad.top + 48;
          final bottomWaveHeight = pad.bottom + 72;
          final dockClearance = HomeNavigationBar.dockClearance(context);
          final waveHeight = topBarOffset + (isDesktop ? 68 : 64);
          final mobileMapHeight =
              (constraints.maxHeight - topBarOffset - dockClearance - 315)
                  .clamp(148.0, 236.0);

          return ColoredBox(
            color: context.isDark ? const Color(0xFF060E1C) : Colors.white,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SingleChildScrollView(
                  key: PageStorageKey(isDesktop ? 'home-desktop' : 'home-clean-scroll'),
                  physics: const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0, left: 0, right: 0, height: waveHeight + 24,
                          child: RepaintBoundary(
                            child: CustomPaint(painter: RoyalBlueWavePainter(waveHeight: waveHeight)),
                          ),
                        ),
                        Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: isDesktop ? 1060 : double.infinity),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                isDesktop ? 24 : 16,
                                topBarOffset,
                                isDesktop ? 24 : 16,
                                dockClearance,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  HomeHeader(
                                    user: user,
                                    onOpenDirectory: onOpenStaff,
                                  ),
                                  SizedBox(height: isDesktop ? 28 : 22),
                                  _cardsBlock(
                                    context,
                                    isDesktop: isDesktop,
                                    mobileMapHeight: mobileMapHeight,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0, right: 0, bottom: 0, height: bottomWaveHeight,
                  child: const IgnorePointer(
                    child: RepaintBoundary(child: CustomPaint(painter: RoyalBlueBottomWavePainter())),
                  ),
                ),
              ],
            ),
          );
        },
      );
}
