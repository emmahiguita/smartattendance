// ============================================================================
// ARCHIVO: admin_password_modals.dart
// QUÉ HACE: Pantalla completa para recuperar/restablecer la contraseña del
//           Administrador Superior desde el Login usando su Clave de Reinicio
//           Maestra (`BT-XXXX-XXXX-XXXX`) 100% offline.
// PARA QUÉ SIRVE: Evita bloqueos permanentes si el Administrador olvida su clave.
// CÓMO FUNCIONA: Valida con `adminRecoveryServiceProvider` (PBKDF2 + anti-fuerza
//                bruta) y reexporta `AdminPasswordChangeModal` (SRP).
// POR QUÉ: Mantiene cada archivo bajo 199 líneas físicas con diseño completo.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design_system/ios_modal_scaffold.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/admin_recovery_service.dart';
import 'admin_password_change_modal.dart';

export 'admin_password_change_modal.dart';

/// Pantalla completa para recuperar acceso de Administrador con Clave de Reinicio.
class AdminPasswordRecoveryModal extends ConsumerStatefulWidget {
  const AdminPasswordRecoveryModal({super.key, this.initialCedula = ''});
  final String initialCedula;

  static Future<bool?> show(BuildContext context, {String initialCedula = ''}) =>
      showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AdminPasswordRecoveryModal(initialCedula: initialCedula),
      );

  @override
  ConsumerState<AdminPasswordRecoveryModal> createState() =>
      _AdminPasswordRecoveryModalState();
}

class _AdminPasswordRecoveryModalState
    extends ConsumerState<AdminPasswordRecoveryModal> {
  late final _cedula = TextEditingController(text: widget.initialCedula);
  final _recoveryKey = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _cedula.dispose();
    _recoveryKey.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    setState(() => (_saving = true, _error = null));
    try {
      await ref.read(adminRecoveryServiceProvider).resetWithRecoveryKey(
            cedula: _cedula.text,
            recoveryKey: _recoveryKey.text,
            newPassword: _next.text,
            confirmPassword: _confirm.text,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is FormatException ? e.message : '$e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => IosFloatingModal(
        title: 'Recuperar Acceso Admin',
        saveLabel: 'Restablecer',
        isSaving: _saving,
        errorMessage: _error,
        onSave: _reset,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ingresa tu cédula y la Clave de Reinicio Maestra (BT-XXXX-XXXX-XXXX) '
              'para definir una nueva contraseña 100% offline.',
              style: TextStyle(fontSize: 13, color: context.cTextSecondary),
            ),
            const SizedBox(height: 12),
            IosFormGroup(
              header: 'Verificación de Identidad',
              children: [
                IosFormFieldRow(
                  label: 'Cédula Administrador',
                  placeholder: 'Ej. 1007331963',
                  controller: _cedula,
                  keyboardType: TextInputType.number,
                  prefixIcon: CupertinoIcons.shield,
                ),
                IosFormFieldRow(
                  label: 'Clave de Reinicio Maestra',
                  placeholder: 'BT-XXXX-XXXX-XXXX',
                  controller: _recoveryKey,
                  textCapitalization: TextCapitalization.characters,
                  prefixIcon: CupertinoIcons.lock_rotation,
                ),
              ],
            ),
            const SizedBox(height: 12),
            IosFormGroup(
              header: 'Nueva Contraseña',
              children: [
                AdminSecureField(
                  controller: _next,
                  label: 'Nueva contraseña (mín. 8 car.)',
                ),
                AdminSecureField(
                  controller: _confirm,
                  label: 'Confirmar nueva contraseña',
                ),
              ],
            ),
          ],
        ),
      );
}
