// ============================================================================
// ARCHIVO: home_mark_launcher.dart
// QUÉ HACE: Abre directamente la captura biométrica (`PhotoCaptureScreen`)
//           desde Inicio para el usuario autenticado, sin redirigir al
//           Directorio de Personal (el alta de personal vive en Equipos).
// CÓMO FUNCIONA: Busca al usuario actual en `workers` por su cédula; si es
//                Administrador o Supervisor sin ficha previa en `workers`,
//                crea únicamente su propia ficha operativa y abre la cámara.
// POR QUÉ: Evita redundancia con la pestaña Equipos y garantiza que desde
//          Inicio cualquier rol marque su asistencia en un solo paso (< 75 líneas).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../photo_attendance/domain/mark_sequence.dart';
import '../../../photo_attendance/domain/photo_record.dart';
import '../../../photo_attendance/domain/work_schedule.dart';
import '../../../photo_attendance/presentation/local_providers.dart';
import '../../../photo_attendance/presentation/photo_capture_screen.dart';

/// QUÉ HACE: Lanza la pantalla de captura fotográfica para la identidad activa.
/// CÓMO: Resuelve el `LocalWorker` propio y navega a `PhotoCaptureScreen`.
/// POR QUÉ: Desde Inicio solo se marca asistencia; la gestión de personal está en Equipos.
Future<void> launchHomeMark(
  BuildContext context,
  WidgetRef ref,
  String? type,
) async {
  try {
    final session = ref.read(sessionControllerProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    if (user == null) return;

    final actor = ref.read(localActorProvider);
    final doc = user.cedula.trim();
    var workers = await ref.read(localWorkersProvider.future);
    LocalWorker? target =
        workers.where((w) => w.document.trim() == doc).firstOrNull;

    // QUÉ HACE: Garantiza ficha operativa propia para cuentas administrativas.
    // CÓMO: Inserta en `workers` con `ConflictAlgorithm.ignore` solo si falta.
    // POR QUÉ: El Administrador Superior nace en `usuarios_locales` y necesita
    //          un `worker_id` válido para registrar sus propias marcaciones.
    if (target == null && actor.isAdmin && doc.isNotEmpty) {
      final db = await ref.read(localPhotoDatabaseProvider).database;
      await db.insert(
        'workers',
        {
          'name': user.fullName.trim().isEmpty ? 'Administrador' : user.fullName.trim(),
          'document': doc,
          'job': user.cargo.trim().isNotEmpty
              ? user.cargo.trim()
              : 'Administrador',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      ref.invalidate(localWorkersProvider);
      workers = await ref.read(localWorkersProvider.future);
      target = workers.where((w) => w.document.trim() == doc).firstOrNull;
    }

    if (!context.mounted) return;
    if (target != null) {
      final desired = type ?? 'entrada';
      final today = ColombiaClock.day(DateTime.now().toUtc());
      final lastType =
          target.lastWorkDate == today ? (target.lastMark ?? '') : '';
      MarkSequence.validate(lastType, desired);
      // Exige permiso explícito del supervisor (turno + ventana activa) antes
      // de abrir cámara cuando un operador intenta iniciar su jornada.
      if (desired == 'entrada' && !actor.isAdmin) {
        final schedule = target.schedule;
        if (schedule == null ||
            schedule.markStartMinute == null ||
            schedule.markEndMinute == null) {
          throw const FormatException(
            'Tu supervisor aún no te ha habilitado un turno con ventana horaria para marcar entrada.',
          );
        }
        if (!schedule.isTimeWithinMarkWindow(
            ColombiaClock.wall(DateTime.now().toUtc()))) {
          throw FormatException(
            'Fuera del rango horario permitido para marcar entrada (${schedule.markWindowFormatted}). Consulta con tu supervisor.',
          );
        }
      }
      if (!context.mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => PhotoCaptureScreen(
            worker: target!,
            initialType: desired,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tu cuenta no tiene un registro de personal asignado. Consulta con tu supervisor.',
          ),
        ),
      );
    }
  } catch (error) {
    if (context.mounted) {
      final msg = error is FormatException ? error.message : 'No se pudo abrir el registro: $error';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
    }
  }
}
