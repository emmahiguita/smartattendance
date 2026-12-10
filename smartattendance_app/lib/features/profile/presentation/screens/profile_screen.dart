// ============================================================================
// ARCHIVO: profile_screen.dart
// QUÉ HACE: Muestra identidad, expediente y opciones de la cuenta estilo iOS.
// CÓMO FUNCIONA: Organiza el contenido en secciones planas con divisores finos
//                de 0.5px y márgenes compactos sin tarjetas decorativas.
// POR QUÉ: Aprovecha la pantalla sin separaciones exageradas (< 105 líneas).
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/confirm_logout.dart';
import '../../../../core/utils/employee_avatar_service.dart';
import '../../../attendance/presentation/widgets/home_navigation_bar.dart';
import '../../../photo_attendance/domain/work_schedule.dart';
import '../../../photo_attendance/presentation/local_providers.dart';
import '../../../photo_attendance/presentation/worker_dialog.dart';
import '../widgets/app_info_modal.dart';
import '../widgets/profile_widgets.dart';

/// QUÉ HACE: Consulta sede y turno reales del colaborador desde SQLite.
final _profileSiteShiftProvider =
    FutureProvider.autoDispose.family<String, String>((ref, cedula) async {
  final db = await ref.read(localPhotoDatabaseProvider).database;
  WorkSchedule? schedule;
  Map<String, Object?>? zone;
  if (cedula.trim().isNotEmpty) {
    final workers = await db.query('workers',
        columns: ['schedule_json'],
        where: 'document = ?',
        whereArgs: [cedula.trim()],
        limit: 1);
    schedule = workers.isEmpty
        ? null
        : WorkSchedule.decode(workers.first['schedule_json'] as String?);
    final zones = await db.rawQuery(
        'SELECT z.name FROM workers w JOIN crews c ON c.id = w.crew_id JOIN work_zones z ON z.id = c.zone_id WHERE w.document = ? LIMIT 1',
        [cedula.trim()]);
    zone = zones.firstOrNull;
  }
  zone ??= (await db.query('work_zones', columns: ['name'], orderBy: 'id ASC', limit: 1)).firstOrNull;
  final zoneName = (zone?['name'] as String?)?.trim();
  String fmtMin(int m) =>
      '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  final shift = (schedule?.startMinute != null && schedule?.endMinute != null)
      ? '${fmtMin(schedule!.startMinute!)}-${fmtMin(schedule.endMinute!)}'
      : null;
  if (zoneName != null && zoneName.isNotEmpty && shift != null) {
    return '$zoneName · $shift';
  }
  return zoneName?.isNotEmpty == true ? zoneName! : (shift ?? 'Sin asignar');
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _cleanCargo(String? raw) {
    final value = (raw ?? '').trim();
    if (value == 'super_admin') return 'Administrador general';
    return value.isEmpty ? 'Sin cargo registrado' : value;
  }

  String _orEmpty(String? raw) {
    final value = (raw ?? '').trim();
    return value.isEmpty ? 'Sin registrar' : value;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    final isAdmin = ref.watch(localActorProvider).isAdmin;
    final avatarFile =
        EmployeeAvatarService.resolveFile(user?.fotoUrl, user?.cedula);
    final initial =
        (user?.nombre ?? '').isEmpty ? '?' : user!.nombre[0].toUpperCase();
    final siteShift = ref
            .watch(_profileSiteShiftProvider(user?.cedula ?? ''))
            .valueOrNull ??
        'Cargando...';

    final bottomClearance = HomeNavigationBar.dockClearance(context);

    return ColoredBox(
      color: context.cBackground,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 18, 16, bottomClearance),
            children: [
          Column(
            children: [
              Semantics(
                button: true,
                label: 'Actualizar foto de perfil',
                child: InkWell(
                  borderRadius: BorderRadius.circular(40),
                  onTap: () =>
                      EmployeeAvatarService.pickAndSavePhoto(context, ref, user),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: context.cBorder, width: 1.5),
                        ),
                        child: CircleAvatar(
                          radius: 38,
                          backgroundColor: context.cSurface,
                          foregroundColor: context.cTextPrimary,
                          backgroundImage:
                              avatarFile != null ? FileImage(avatarFile) : null,
                          child: avatarFile == null
                              ? Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D64C2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.cBackground,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            CupertinoIcons.camera_fill,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                user?.fullName ?? 'Cuenta',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: context.cTextPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _cleanCargo(user?.cargo),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: context.cTextSecondary,
                ),
              ),
              const SizedBox(height: 8),
              ProfileRoleBadge(isAdmin: isAdmin),
            ],
          ),
          const SizedBox(height: 6),
          ProfileSection(
            header: 'EXPEDIENTE',
            children: [
              ProfileInfoRow(
                CupertinoIcons.person_crop_rectangle,
                'Documento',
                _orEmpty(user?.cedula),
              ),
              ProfileInfoRow(
                CupertinoIcons.briefcase,
                'Cargo',
                _cleanCargo(user?.cargo),
              ),
              ProfileInfoRow(
                CupertinoIcons.mail,
                'Correo',
                _orEmpty(user?.correo),
              ),
              ProfileInfoRow(
                CupertinoIcons.phone,
                'Teléfono',
                _orEmpty(user?.telefono),
              ),
              ProfileInfoRow(
                CupertinoIcons.location,
                'Dirección',
                _orEmpty(user?.direccion),
              ),
              ProfileInfoRow(
                CupertinoIcons.clock,
                'Sede y Turno',
                siteShift,
              ),
            ],
          ),
          ProfileSection(
            header: 'CUENTA',
            children: [
              ProfileActionRow(
                icon: CupertinoIcons.pencil,
                label: 'Editar perfil',
                onTap: () => context.push(AppRoutes.profileEdit),
              ),
              if (isAdmin)
                ProfileActionRow(
                  icon: CupertinoIcons.person_badge_plus,
                  label: 'Registrar nuevo colaborador',
                  onTap: () => WorkerDialog.open(context),
                ),
              ProfileActionRow(
                icon: CupertinoIcons.slider_horizontal_3,
                label: 'Configuración',
                onTap: () => context.push(AppRoutes.settings),
              ),
              ProfileActionRow(
                icon: CupertinoIcons.info_circle,
                label: 'Información de la app',
                onTap: () => showAppInfoModal(context),
              ),
              ProfileActionRow(
                icon: CupertinoIcons.square_arrow_right,
                label: 'Cerrar sesión',
                destructive: true,
                onTap: () => confirmLogout(context, ref),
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
