// ============================================================================
// ARCHIVO: admin_password_change_modal.dart
// QUÉ HACE: Pantalla completa para que el Administrador Superior cambie su
//           contraseña actual validando fortaleza y credencial vigente.
// PARA QUÉ SIRVE: Desacopla el cambio de clave de la recuperación offline
//                 cumpliendo SRP y límite estricto <= 199 líneas físicas.
// CÓMO FUNCIONA: Usa `IosFloatingModal`, valida con `adminRecoveryServiceProvider`
//                y libera todos los `TextEditingController` en `dispose()`.
// POR QUÉ: Evita archivos monolíticos y protege la cuenta del Administrador.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/design_system/ios_modal_scaffold.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/admin_recovery_service.dart';

/// Pantalla completa para que el Administrador cambie su contraseña actual.
class AdminPasswordChangeModal extends ConsumerStatefulWidget {
  const AdminPasswordChangeModal({super.key, required this.cedula});
  final String cedula;

  static Future<bool?> show(BuildContext context, {required String cedula}) =>
      showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AdminPasswordChangeModal(cedula: cedula),
      );

  @override
  ConsumerState<AdminPasswordChangeModal> createState() =>
      _AdminPasswordChangeModalState();
}

class _AdminPasswordChangeModalState
    extends ConsumerState<AdminPasswordChangeModal> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => (_saving = true, _error = null));
    try {
      await ref.read(adminRecoveryServiceProvider).changeAdminPassword(
            cedula: widget.cedula,
            currentPassword: _current.text,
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
        title: 'Cambiar Contraseña',
        saveLabel: 'Guardar',
        isSaving: _saving,
        errorMessage: _error,
        onSave: _save,
        child: IosFormGroup(
          header: 'Credenciales de Administrador',
          children: [
            AdminSecureField(controller: _current, label: 'Contraseña actual'),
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
      );
}

/// Campo de contraseña reutilizable con bloqueo de espacios y alto contraste.
class AdminSecureField extends StatelessWidget {
  const AdminSecureField({
    super.key,
    required this.controller,
    required this.label,
  });

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: TextField(
          controller: controller,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
          style: TextStyle(fontSize: 14, color: context.cTextPrimary),
          decoration: InputDecoration(
            isDense: true,
            labelText: label,
            prefixIcon: Icon(
              CupertinoIcons.lock,
              size: 18,
              color: context.cTextSecondary,
            ),
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      );
}
