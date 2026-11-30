// ============================================================================
// ARCHIVO: settings_admin_security_section.dart
// QUÉ HACE: Sección de Seguridad del Administrador Superior en Configuración
//           (Cambio de contraseña y generación/copia de Clave de Reinicio).
// PARA QUÉ SIRVE: Permite al Administrador Superior rotar su clave y respaldar
//                 su Clave de Reinicio Maestra (`BT-XXXX-XXXX-XXXX`).
// CÓMO FUNCIONA: Consulta estado en `adminRecoveryServiceProvider`, abre
//                `AdminPasswordChangeModal` o genera una clave aleatoria segura.
// POR QUÉ: Cumple SRP, alto contraste Claro/Oscuro y límite <= 199 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/data/admin_recovery_service.dart';
import '../../../auth/presentation/widgets/admin_password_modals.dart';
import 'settings_widgets.dart';

/// Grupo de controles de seguridad exclusivos del Administrador Superior.
class SettingsAdminSecuritySection extends ConsumerStatefulWidget {
  const SettingsAdminSecuritySection({super.key});

  @override
  ConsumerState<SettingsAdminSecuritySection> createState() =>
      _SettingsAdminSecuritySectionState();
}

class _SettingsAdminSecuritySectionState
    extends ConsumerState<SettingsAdminSecuritySection> {
  bool _hasKey = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final has = await ref.read(adminRecoveryServiceProvider).hasRecoveryKey();
    if (mounted) setState(() => _hasKey = has);
  }

  Future<void> _openChangePassword() async {
    final session = ref.read(sessionControllerProvider);
    final cedula = session is SessionAuthenticated ? session.user.cedula : '';
    if (cedula.isEmpty) return;
    final changed = await AdminPasswordChangeModal.show(context, cedula: cedula);
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Contraseña de Administrador actualizada con éxito.'),
          backgroundColor: AppColors.systemGreen,
          behavior: SnackBarBehavior.floating,
        ));
    }
  }

  Future<void> _generateRecoveryKey() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final key = await ref
          .read(adminRecoveryServiceProvider)
          .generateAndStoreRecoveryKey();
      if (!mounted) return;
      setState(() => _hasKey = true);
      await _showGeneratedKeyDialog(key);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showGeneratedKeyDialog(String key) => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: context.cSurface,
          title: Text(
            'Clave de Reinicio Maestra',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.cTextPrimary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Guarda esta clave en un lugar seguro. Te permitirá restablecer '
                'tu contraseña de Administrador incluso sin internet:',
                style: TextStyle(fontSize: 13, color: context.cTextSecondary),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: context.cBackgroundSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.cBorder),
                ),
                child: SelectableText(
                  key,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: context.cPrimary,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: key));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(
                    content: Text('Clave de Reinicio copiada al portapapeles.'),
                    behavior: SnackBarBehavior.floating,
                  ));
              },
              icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 16),
              label: const Text('Copiar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Ya la guardé'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => SettingsGroupCard(
        children: [
          SettingItemRow(
            icon: CupertinoIcons.lock_shield_fill,
            accentColor: const Color(0xFF0A66C2),
            title: 'Cambiar contraseña',
            subtitle: 'Actualiza tu clave de acceso de Administrador',
            trailing: const SettingsChevron(),
            onTap: _openChangePassword,
          ),
          SettingItemRow(
            icon: CupertinoIcons.arrow_counterclockwise_circle_fill,
            accentColor: const Color(0xFF16A34A),
            title: 'Clave de Reinicio Maestra',
            subtitle: _hasKey
                ? 'Configurada · Toca para generar una nueva'
                : 'Sin configurar · Genera tu clave de rescate',
            trailing: _busy
                ? const CupertinoActivityIndicator()
                : const SettingsChevron(),
            onTap: _busy ? null : _generateRecoveryKey,
          ),
        ],
      );
}
