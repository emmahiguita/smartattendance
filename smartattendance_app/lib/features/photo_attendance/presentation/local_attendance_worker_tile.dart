// ============================================================================
// ARCHIVO: local_attendance_worker_tile.dart
// QUÉ HACE: Tarjeta individual de colaborador en el directorio local con
//           badge de próxima marcación y acceso a asignación administrativa.
// PARA QUÉ SIRVE: Desacopla la fila del `ListView.builder` para evitar
//                 `BackdropFilter` por cada elemento (120 FPS fluidos).
// CÓMO FUNCIONA: Usa `IosGlassCard(enableBlur: false)` para conservar la
//                estética translúcida iOS sin sobrecargar la GPU en scroll.
// POR QUÉ: Optimiza rendimiento en listas y mantiene < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../core/design_system/ios_glass_card.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../domain/mark_sequence.dart';
import '../domain/photo_record.dart';

/// Tarjeta de colaborador dentro del directorio de marcación local.
class LocalAttendanceWorkerTile extends StatelessWidget {
  const LocalAttendanceWorkerTile({
    super.key,
    required this.worker,
    required this.isAdmin,
    required this.onTap,
    required this.onEditAssignment,
  });

  final LocalWorker worker;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onEditAssignment;

  @override
  Widget build(BuildContext context) {
    final next = MarkSequence.next(worker.lastMark);
    final badgeLabel = next.isEmpty ? 'Completado' : next;
    final initial = worker.name.trim().isEmpty
        ? '?'
        : worker.name.trim().substring(0, 1).toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IosGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        borderRadius: 14,
        enableBlur: false,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  width: 0.8,
                ),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    worker.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: context.cTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'C.C. ${worker.document}${worker.job.isEmpty ? '' : ' · ${worker.job}'}',
                    style: TextStyle(fontSize: 11.5, color: context.cTextSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: AppColors.systemGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.systemGreen.withValues(alpha: 0.3),
                  width: 0.5,
                ),
              ),
              child: Text(
                badgeLabel,
                style: const TextStyle(
                  color: AppColors.systemGreen,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isAdmin) ...[
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(
                  CupertinoIcons.slider_horizontal_3,
                  size: 16,
                  color: context.cTextSecondary,
                ),
                tooltip: 'Editar asignación',
                onPressed: onEditAssignment,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
