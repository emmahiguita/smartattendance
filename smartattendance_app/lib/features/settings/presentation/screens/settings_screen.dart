// ============================================================================
// ARCHIVO: settings_screen.dart
// QUÉ HACE: Pantalla de Configuración depurada estilo iOS Liquid Glass +
//           Material Expressive (Apariencia, Notificaciones, Servidor Admin,
//           Permisos, Almacenamiento e Información Legal).
// PARA QUÉ SIRVE: Centraliza únicamente ajustes reales sin duplicar "Cerrar sesión"
//                 (ya presente en Perfil) ni repetir estados en subtítulos.
// CÓMO FUNCIONA: Centra el contenido en `maxWidth: 720`, aplica despeje inferior
//                limpio de `Scaffold` sin dock y delega tarjetas a submódulos.
// POR QUÉ: Diseño simple, profesional, accesible y < 199 líneas físicas.
// ============================================================================

import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/localstore/secure_storage_provider.dart';
import '../../../../core/notifications/journey_reminders.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../shared/widgets/app_appbar.dart';
import '../../../photo_attendance/presentation/local_providers.dart';
import 'settings_admin_security_section.dart';
import 'settings_legal_info_card.dart';
import 'settings_permissions_card.dart';
import 'settings_server_section.dart';
import 'settings_widgets.dart';

/// Pantalla principal de Configuración depurada y modular.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _clearingCache = false;

  /// Persiste la preferencia de recordatorios de jornada en almacenamiento seguro.
  Future<void> _toggleNotifications(bool value) async {
    await ref
        .read(secureStorageProvider)
        .write(key: AppConfig.keyNotificationsEnabled, value: value.toString());
    ref.invalidate(notificationsEnabledProvider);
  }

  /// Limpia archivos temporales locales sin bloquear la interfaz ni fallar en Web.
  Future<void> _clearCache() async {
    if (kIsWeb || _clearingCache) return;
    setState(() => _clearingCache = true);
    try {
      final dir = await getTemporaryDirectory();
      await for (final entity in dir.list()) {
        try {
          if (entity is File) await entity.delete();
          if (entity is Directory) await entity.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _clearingCache = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Caché temporal liberado correctamente'),
        backgroundColor: Color(0xFF34C759),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Widget _themeLabel(String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeControllerProvider);
    final notificationsEnabled =
        ref.watch(notificationsEnabledProvider).valueOrNull ?? true;
    final isAdmin = ref.watch(localActorProvider).isStrictAdmin;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24.0;

    return Scaffold(
      backgroundColor: context.cBackground,
      appBar: AppAppBar(
        title: 'Configuración',
        centerTitle: true,
        leadingWidget: IconButton(
          tooltip: 'Volver',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(CupertinoIcons.chevron_back, size: 22, color: context.cPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPadding),
            children: [
              const SettingsSectionTitle('Apariencia'),
              SettingsGroupCard(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<ThemeMode>(
                        groupValue: themeMode,
                        padding: const EdgeInsets.all(2),
                        children: {
                          ThemeMode.system: _themeLabel('Auto'),
                          ThemeMode.light: _themeLabel('Claro'),
                          ThemeMode.dark: _themeLabel('Oscuro'),
                        },
                        onValueChanged: (val) {
                          if (val != null) {
                            ref.read(themeControllerProvider.notifier).setMode(val);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const SettingsSectionTitle('Notificaciones'),
              SettingsGroupCard(
                children: [
                  SettingItemRow(
                    icon: CupertinoIcons.bell_fill,
                    accentColor: const Color(0xFFFF9500),
                    title: 'Recordatorios de jornada',
                    subtitle: 'Alertas de entrada y salida',
                    trailing: CupertinoSwitch(
                      value: notificationsEnabled,
                      activeTrackColor: const Color(0xFF34C759),
                      onChanged: _toggleNotifications,
                    ),
                  ),
                ],
              ),
              if (isAdmin) ...[
                const SizedBox(height: 8),
                const SettingsSectionTitle('Seguridad del Administrador'),
                const SettingsAdminSecuritySection(),
                const SizedBox(height: 8),
                const SettingsSectionTitle('Servidor (Administrador)'),
                const SettingsGroupCard(children: [SettingsServerUrlRow()]),
              ],
              const SizedBox(height: 8),
              const SettingsSectionTitle('Permisos'),
              const SettingsPermissionsCard(),
              const SizedBox(height: 8),
              const SettingsSectionTitle('Almacenamiento'),
              SettingsGroupCard(
                children: [
                  SettingItemRow(
                    icon: CupertinoIcons.trash_fill,
                    accentColor: const Color(0xFFFF9500),
                    title: 'Limpiar caché temporal',
                    subtitle: 'Libera archivos temporales locales',
                    trailing: _clearingCache
                        ? const CupertinoActivityIndicator()
                        : const SettingsChevron(),
                    onTap: _clearingCache ? null : _clearCache,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const SettingsSectionTitle('Información y Legal'),
              const SettingsLegalInfoCard(appVersion: AppConfig.appVersion),
            ],
          ),
        ),
      ),
    );
  }
}
