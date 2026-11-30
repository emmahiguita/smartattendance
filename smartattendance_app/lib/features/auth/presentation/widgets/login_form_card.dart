// ============================================================================
// ARCHIVO: login_form_card.dart
// QUÉ HACE: Tarjeta de formulario de acceso Liquid Glass de BuenTiempo para
//           colaboradores y administradores, sin autoregistro público.
// PARA QUÉ SIRVE: Captura cédula (CC) y contraseña, conmuta rol RBAC,
//                 permite recordar sesión y dispara la validación del acceso.
// CÓMO FUNCIONA: Envuelve campos en `AutofillGroup` dentro de `IosGlassCard`
//                con acciones de teclado encadenadas (`next` -> `done`).
// POR QUÉ: Cumple políticas de seguridad corporativa, accesibilidad (>= 48dp)
//          y límite estricto < 199 líneas físicas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/design_system/ios_glass_card.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/input_validators.dart';
import '../../../../shared/widgets/primary_button.dart';
import 'login_role_toggle.dart';
import 'remember_session_toggle.dart';

/// Tarjeta Liquid Glass con campos de identificación, clave y selector de rol.
class LoginFormCard extends StatelessWidget {
  const LoginFormCard({
    super.key,
    required this.formKey,
    required this.cedulaController,
    required this.passwordController,
    required this.selectedRole,
    required this.onRoleChanged,
    required this.obscurePassword,
    required this.onToggleObscure,
    required this.rememberSession,
    required this.onRememberChanged,
    required this.isLoading,
    required this.onSubmit,
    this.onForgotAdminPassword,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController cedulaController;
  final TextEditingController passwordController;
  final LoginRole selectedRole;
  final ValueChanged<LoginRole> onRoleChanged;
  final bool obscurePassword;
  final VoidCallback onToggleObscure;
  final bool rememberSession;
  final ValueChanged<bool?> onRememberChanged;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback? onForgotAdminPassword;

  @override
  Widget build(BuildContext context) {
    final primaryColor = context.cPrimary;
    final isAdminMode = selectedRole == LoginRole.admin;

    return IosGlassCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 24,
      child: AutofillGroup(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LoginRoleToggle(
                selectedRole: selectedRole,
                onRoleChanged: onRoleChanged,
              ),
              const SizedBox(height: 16),
              Text(
                isAdminMode
                    ? 'Cédula de Administrador (CC)'
                    : 'Cédula de Identidad (CC)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.cTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: cedulaController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: InputValidators.validateCedula,
                decoration: InputDecoration(
                  hintText: 'Número de cédula',
                  prefixIcon: Icon(
                    isAdminMode ? CupertinoIcons.shield : CupertinoIcons.person,
                    size: 20,
                    color: context.cGray,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Contraseña',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: context.cTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: passwordController,
                obscureText: obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => onSubmit(),
                decoration: InputDecoration(
                  hintText: isAdminMode
                      ? 'Clave de Administrador'
                      : 'Tu contraseña',
                  prefixIcon:
                      Icon(CupertinoIcons.lock, size: 20, color: context.cGray),
                  suffixIcon: IconButton(
                    tooltip: obscurePassword
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      obscurePassword
                          ? CupertinoIcons.eye_slash
                          : CupertinoIcons.eye,
                      size: 19,
                      color: context.cGray,
                    ),
                    onPressed: onToggleObscure,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              RememberSessionToggle(
                value: rememberSession,
                activeColor: primaryColor,
                onChanged: onRememberChanged,
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: isAdminMode
                    ? 'Ingresar como Administrador'
                    : 'Iniciar sesión',
                expanded: true,
                isLoading: isLoading,
                onPressed: onSubmit,
              ),
              if (isAdminMode && onForgotAdminPassword != null) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: isLoading ? null : onForgotAdminPassword,
                  child: Text(
                    '¿Olvidaste tu clave de Administrador?',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Afiliaciones y accesos gestionados por Administración RRHH',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: context.cTextSecondary.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
