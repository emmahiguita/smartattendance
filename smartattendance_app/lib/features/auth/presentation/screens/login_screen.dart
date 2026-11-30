// ============================================================================
// ARCHIVO: login_screen.dart
// QUÉ HACE: Pantalla de inicio de sesión de BuenTiempo con fondo Liquid Glass
//           iOS, acceso por cédula/clave y botón federado Google OAuth.
// PARA QUÉ SIRVE: Autentica colaboradores y administradores sin distorsión
//                 vertical ni doble desplazamiento al abrir el teclado.
// CÓMO FUNCIONA: Enlaza `LoginFormCard` con `LoginViewModel` y
//                `SessionController`, usando `LayoutBuilder` para centrar
//                fluidamente en móvil vertical, horizontal y escritorio.
// POR QUÉ: Cumple Clean Architecture, SOLID y límite < 199 líneas físicas.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/session_controller.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/localstore/secure_storage_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_buttons.dart';
import '../viewmodels/login_viewmodel.dart';
import '../widgets/admin_password_modals.dart';
import '../widgets/login_form_card.dart';
import '../widgets/login_glass_backdrop.dart';
import '../widgets/login_header_logo.dart';
import '../widgets/login_role_toggle.dart';

/// Pantalla principal de autenticación corporativa BuenTiempo.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _cedulaController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _rememberSession = true;
  LoginRole _selectedRole = LoginRole.user;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  /// Recupera la última cédula guardada de forma segura sin bloquear la UI.
  Future<void> _loadSavedCredentials() async {
    try {
      final saved = await ref
          .read(secureStorageProvider)
          .read(key: AppConfig.keySavedCedula)
          .timeout(const Duration(seconds: 3));
      if (mounted && saved != null && saved.isNotEmpty) {
        setState(() => _cedulaController.text = saved);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _cedulaController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Valida el formulario y delega la autenticación al `LoginViewModel` (DIP).
  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final pwd = _passwordController.text;
    ref
        .read(loginViewModelProvider.notifier)
        .login(_cedulaController.text, password: pwd.isEmpty ? null : pwd);
  }

  /// Abre la pantalla de recuperación offline con Clave de Reinicio Maestra.
  Future<void> _openAdminRecovery() async {
    final reset = await AdminPasswordRecoveryModal.show(
      context,
      initialCedula: _cedulaController.text.trim(),
    );
    if (reset == true && mounted) {
      _passwordController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Contraseña restablecida. Ya puedes iniciar sesión.'),
          backgroundColor: AppColors.systemGreen,
          behavior: SnackBarBehavior.floating,
        ));
    }
  }

  /// Persiste sesión en `SessionController` y navega a la pantalla principal.
  Future<void> _completeLogin(LoginSuccess next) async {
    await ref
        .read(sessionControllerProvider.notifier)
        .authenticate(next.user, remember: _rememberSession);
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginViewModelProvider);

    ref.listen(loginViewModelProvider, (_, next) {
      if (next is LoginSuccess) _completeLogin(next);
      if (next is LoginError) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(next.message),
              backgroundColor: AppColors.systemRed,
              behavior: SnackBarBehavior.floating,
            ),
          );
        ref.read(loginViewModelProvider.notifier).reset();
      }
    });

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: context.cBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: LoginGlassBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LoginHeaderLogo(),
                          const SizedBox(height: 18),
                          LoginFormCard(
                            formKey: _formKey,
                            cedulaController: _cedulaController,
                            passwordController: _passwordController,
                            selectedRole: _selectedRole,
                            onRoleChanged: (role) => setState(() => _selectedRole = role),
                            obscurePassword: _obscurePassword,
                            onToggleObscure: () =>
                                setState(() => _obscurePassword = !_obscurePassword),
                            rememberSession: _rememberSession,
                            onRememberChanged: (v) =>
                                setState(() => _rememberSession = v ?? true),
                            isLoading: loginState is LoginLoading,
                            onSubmit: _submit,
                            onForgotAdminPassword: _openAdminRecovery,
                          ),
                          const SizedBox(height: 14),
                          AppButtons.googleAuth(
                            context: context,
                            onPressed: loginState is LoginLoading
                                ? null
                                : () => ref.read(loginViewModelProvider.notifier).loginWithGoogle(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
