// ============================================================================
// ARCHIVO: settings_server_section.dart
// QUÉ HACE: Panel exclusivo del Administrador para configurar y probar la URL
//           del servidor backend corporativo.
// CÓMO FUNCIONA: Valida formato URI y ejecuta prueba de conectividad real.
// POR QUÉ: Evita que colaboradores normales apunten la app a servidores falsos
//          y mantiene el archivo bajo < 145 líneas.
// ============================================================================

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/environment_config.dart';
import '../../../../core/config/server_config_provider.dart';
import '../../../../core/theme/app_colors.dart';
import 'settings_widgets.dart';

/// QUÉ HACE: Controla la edición y verificación de la URL del backend (solo Admin).
class SettingsServerUrlRow extends ConsumerStatefulWidget {
  const SettingsServerUrlRow({super.key});
  @override
  ConsumerState<SettingsServerUrlRow> createState() =>
      _SettingsServerUrlRowState();
}

class _SettingsServerUrlRowState extends ConsumerState<SettingsServerUrlRow> {
  bool _testing = false;
  bool? _lastTestResult;

  Future<void> _showServerDialog() async {
    final notifier = ref.read(serverConfigNotifierProvider.notifier);
    final controller = TextEditingController(text: notifier.currentUrl);
    final formKey = GlobalKey<FormState>();

    final url = await () async {
      try {
        return await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Servidor Backend (Solo Admin)'),
            content: Form(
              key: formKey,
              child: TextFormField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'URL del servidor',
                  hintText: 'https://servidor.empresa.co/api/v1',
                  helperText:
                      'Incluye el puerto. /api/v1 se agrega automáticamente.',
                  helperMaxLines: 2,
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.url,
                autocorrect: false,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Ingresa una URL';
                  try {
                    EnvironmentConfig.validateBaseUrl(v, requireHttps: EnvironmentConfig.enforcedHttps);
                    return null;
                  } on FormatException catch (error) {
                    return error.message;
                  }
                },
              ),
            ),
            actions: [
              if (notifier.isCustom)
                TextButton(
                  onPressed: () {
                    notifier.resetToDefault();
                    Navigator.pop(ctx, 'DEFAULT');
                  },
                  child: const Text('Restaurar default',
                      style: TextStyle(color: AppColors.systemRed)),
                ),
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar')),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(ctx, controller.text.trim());
                  }
                },
                child: const Text('Guardar'),
              ),
            ],
          ),
        );
      } finally {
        controller.dispose();
      }
    }();

    if (url == 'DEFAULT') {
      _showSnack('URL restaurada al default', ok: true);
    } else if (url != null && url.isNotEmpty) {
      try {
        await notifier.setUrl(url);
        _showSnack('Servidor actualizado. Inicia sesión para usar el nuevo servidor.', ok: true);
      } catch (_) {
        _showSnack('No se pudo guardar la dirección del servidor.', ok: false);
      }
    }
  }

  Future<void> _testConnection() async {
    setState(() => (_testing = true, _lastTestResult = null));
    final ok =
        await ref.read(serverConfigNotifierProvider.notifier).testConnection();
    if (!mounted) return;
    setState(() => (_testing = false, _lastTestResult = ok));
    _showSnack(
      ok ? 'Conexión exitosa al servidor' : 'No se pudo conectar al servidor.',
      ok: ok,
    );
  }

  void _showSnack(String message, {required bool ok}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: ok ? AppColors.systemGreen : AppColors.systemRed,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final serverUrl = ref.watch(serverConfigNotifierProvider);
    final isCustom = ref.watch(serverConfigNotifierProvider.notifier).isCustom;
    final display = serverUrl.replaceAll('/api/v1', '');

    return Column(
      children: [
        SettingItemRow(
          icon: CupertinoIcons.antenna_radiowaves_left_right,
          accentColor: const Color(0xFF5856D6),
          title: 'Dirección del servidor',
          subtitle: isCustom ? 'Personalizado: $display' : 'Default: $display',
          trailing: IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(CupertinoIcons.pencil, size: 20),
              onPressed: _showServerDialog,
              tooltip: 'Cambiar servidor'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _testing ? null : _testConnection,
              icon: _testing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(
                      _lastTestResult == true
                          ? CupertinoIcons.checkmark_circle_fill
                          : (_lastTestResult == false
                              ? CupertinoIcons.exclamationmark_circle_fill
                              : CupertinoIcons.wifi),
                      size: 18),
              label: Text(_testing ? 'Probando...' : 'Probar conexión'),
            ),
          ),
        ),
      ],
    );
  }
}
