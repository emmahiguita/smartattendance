// ============================================================================
// ARCHIVO: confirm_logout.dart
// QUÉ HACE: Confirma con el usuario mediante diálogo M3 y cierra la sesión.
// CÓMO FUNCIONA: Invoca `AppDialogs.confirm` destructivo, revoca sesión remota
//                en segundo plano y limpia el estado local inmediatamente.
// POR QUÉ: Único punto de cierre de sesión (Perfil, Ajustes y Admin) con M3.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_controller.dart';
import '../auth/token_store.dart';
import '../design_system/app_dialogs.dart';
import '../network/session_revocation.dart';

/// Confirma con el usuario y cierra la sesión.
/// Único punto de implementación del diálogo "¿Cerrar sesión?" — lo usan
/// Perfil, Configuración y el panel Admin. Retorna true si la sesión terminó.
Future<bool> confirmLogout(BuildContext context, WidgetRef ref) async {
  final confirm = await AppDialogs.confirm(
    context,
    title: 'Cerrar sesión',
    message: '¿Estás seguro de que deseas salir?',
    confirmLabel: 'Salir',
    isDestructive: true,
    icon: Icons.logout_rounded,
  );

  if (!confirm || !context.mounted) return false;

  final tokens = ref.read(tokenStoreProvider);
  final refresh = tokens.refreshToken;
  final remote = tokens.accessToken != null &&
      !TokenStore.isLocalToken(tokens.accessToken);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final baseUrl = tokens.serverUrl;
  // QUÉ HACE: El cierre local no espera a la red para invalidar la sesión.
  final revoking = remote && refresh != null && baseUrl != null
      ? revokeRemoteSession(baseUrl, refresh)
      : Future.value(!remote);
  await ref.read(sessionControllerProvider.notifier).logout();
  if (!await revoking && messenger != null && messenger.mounted) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text(
          'Sesión cerrada en este dispositivo. El servidor no confirmó la revocación.',
        ),
      ));
  }
  return true;
}
