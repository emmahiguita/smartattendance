// ============================================================================
// ARCHIVO: ios_modal_scaffold.dart
// QUÉ HACE: Pantalla modal completa (`IosFloatingModal`) con cabecera Royal
//           Blue, fondo adaptativo (`#07101E` / `#F7F9FC`) y `SafeArea`.
// PARA QUÉ SIRVE: Unifica todos los diálogos de gestión en pantalla completa
//                 organizada en móvil y panel centrado de 760px en escritorio.
// CÓMO FUNCIONA: Usa `Dialog.fullscreen` + `Scaffold` con transición suave
//                de 220ms y reexporta `ios_form_widgets.dart`.
// POR QUÉ: Cumple <= 199 líneas físicas y elimina modales flotantes estrechos.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'aqua_gloss_button.dart';
export 'ios_form_widgets.dart';

/// Modal de pantalla completa con cabecera corporativa Royal Blue y guardado.
class IosFloatingModal extends StatelessWidget {
  const IosFloatingModal({
    super.key,
    required this.title,
    required this.onSave,
    required this.child,
    this.saveLabel = 'Guardar',
    this.isSaving = false,
    this.errorMessage,
  });

  final String title, saveLabel;
  final bool isSaving;
  final String? errorMessage;
  final VoidCallback onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isDark = context.isDark;
    final isDesktop = MediaQuery.sizeOf(context).width >= 760;
    final bgColor = context.cBackground;

    final body = Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor:
            isDark ? const Color(0xFF041E42) : const Color(0xFF003882),
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 52,
        leading: IconButton(
          tooltip: 'Cerrar',
          onPressed: isSaving
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(context);
                },
          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
            color: Colors.white,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: AquaGlossButton(
                label: saveLabel,
                compact: true,
                isLoading: isSaving,
                topColor: const Color(0xFF1A8CFF),
                bottomColor: const Color(0xFF005ECB),
                onPressed: isSaving ? null : onSave,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                BoxConstraints(maxWidth: isDesktop ? 760 : double.infinity),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSize(
                  duration: disableAnim
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: errorMessage == null
                      ? const SizedBox.shrink()
                      : Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          color:
                              const Color(0xFFDC2626).withValues(alpha: 0.14),
                          child: Text(
                            errorMessage!,
                            semanticsLabel: 'Error: $errorMessage',
                            style: TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C),
                            ),
                          ),
                        ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final dialog = Dialog.fullscreen(backgroundColor: bgColor, child: body);
    if (disableAnim) return dialog;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (_, value, content) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1.0 - value) * 16.0),
          child: content,
        ),
      ),
      child: dialog,
    );
  }
}
