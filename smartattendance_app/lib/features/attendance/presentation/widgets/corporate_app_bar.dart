// ============================================================================
// ARCHIVO: corporate_app_bar.dart
// QUÉ HACE: Barra superior corporativa transparente sobre la ola azul en Inicio
//           (y azul real sólido en las demás pestañas) con marca BuenTiempo,
//           acceso a historial, notificaciones y avatar del usuario.
// PARA QUÉ SIRVE: Centraliza acciones globales en la cabecera sin invadir la
//                 zona de lectura del contenido principal.
// CÓMO FUNCIONA: Observa sesión y recordatorios vía Riverpod y delega los
//                elementos visuales 3D a `corporate_app_bar_parts.dart`.
// POR QUÉ: Cumple SRP (< 160 líneas físicas) y mantiene consistencia iOS/Android.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/notifications/journey_reminders.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/employee_avatar_service.dart';
import '../../../photo_attendance/presentation/local_day_history.dart';
import '../../../photo_attendance/presentation/photo_history_screen.dart';
import '../../domain/entities/attendance_entity.dart';
import 'corporate_app_bar_parts.dart';
import 'notifications_sheet.dart';

/// Barra superior corporativa con marca, historial, notificaciones y avatar.
class CorporateAppBar extends ConsumerWidget implements PreferredSizeWidget {
  /// Crea la barra superior sincronizada con la pestaña activa.
  const CorporateAppBar({
    super.key,
    required this.user,
    required this.currentNavIndex,
    required this.onProfileTap,
  });

  final dynamic user;
  final int currentNavIndex;
  final VoidCallback onProfileTap;

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isHome = currentNavIndex == 0;
    final isDark = context.isDark;
    final session = ref.watch(sessionControllerProvider);
    final authUser = session is SessionAuthenticated ? session.user : null;
    final records = ref.watch(localDayHistoryProvider).valueOrNull ??
        const <AttendanceEntity>[];
    final hasPending = computeJourneyReminders(records).isNotEmpty;
    final avatarFile = EmployeeAvatarService.resolveFile(
      authUser?.fotoUrl,
      authUser?.cedula,
    );
    final initial = (authUser?.nombre ?? '').trim().isNotEmpty
        ? authUser!.nombre.trim()[0].toUpperCase()
        : 'E';
    final screenW = MediaQuery.sizeOf(context).width;
    final sidePad = screenW >= 820
        ? ((screenW - 1060) / 2).clamp(24.0, 320.0)
        : 14.0;

    return AppBar(
      toolbarHeight: 48,
      centerTitle: false,
      titleSpacing: sidePad,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      backgroundColor: isHome
          ? Colors.transparent
          : (isDark ? const Color(0xFF041E42) : const Color(0xFF003882)),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      title: const BuenTiempoBrandPill(),
      actions: [
        WhiteCircleActionButton(
          tooltip: 'Historial de marcaciones',
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const PhotoHistoryScreen()),
            );
          },
          child: const CustomPaint(
            size: Size(17.5, 17.5),
            painter: BrownGreenClockPainter(
              clockColor: Color(0xFF4E342E),
              handColor: Color(0xFF16A34A),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Stack(
          clipBehavior: Clip.none,
          children: [
            WhiteCircleActionButton(
              tooltip: 'Notificaciones',
              onTap: () {
                HapticFeedback.selectionClick();
                showJourneyNotificationsSheet(context, ref);
              },
              child: const Icon(
                CupertinoIcons.bell_fill,
                size: 17.5,
                color: Color(0xFFF59E0B),
              ),
            ),
            if (hasPending)
              Positioned(
                top: -0.5,
                right: -0.5,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.4),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        Padding(
          padding: EdgeInsets.only(right: sidePad),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              if (currentNavIndex == 0 || currentNavIndex == 3) {
                EmployeeAvatarService.pickAndSavePhoto(context, ref, authUser);
              } else {
                onProfileTap();
              }
            },
            onLongPress: () =>
                EmployeeAvatarService.pickAndSavePhoto(context, ref, authUser),
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.7),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF001233).withValues(alpha: 0.30),
                    blurRadius: 9,
                    offset: const Offset(0, 3.5),
                  ),
                ],
              ),
              child: ClipOval(
                child: avatarFile != null
                    ? Image.file(avatarFile, width: 31, height: 31, fit: BoxFit.cover)
                    : Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
