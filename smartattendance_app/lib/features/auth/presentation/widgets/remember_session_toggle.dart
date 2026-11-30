// ============================================================================
// ARCHIVO: remember_session_toggle.dart
// QUÉ HACE: Renderiza el control accesible para conservar la sesión local.
// PARA QUÉ SIRVE: Permite al usuario decidir si su JWT y cédula se persisten
//                 en almacenamiento seguro entre reinicios de la aplicación.
// CÓMO FUNCIONA: Sincroniza toda la fila y el `Checkbox` con altura mínima
//                táctil de 48dp para cumplir accesibilidad sin desbordes.
// POR QUÉ: Aísla una responsabilidad visual y cumple SRP (< 199 líneas).
// ============================================================================

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Interruptor accesible de persistencia local de sesión.
class RememberSessionToggle extends StatelessWidget {
  const RememberSessionToggle({
    super.key,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  final bool value;
  final Color activeColor;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        label: 'Recordar sesión en este dispositivo',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onChanged(!value),
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: value,
                        activeColor: activeColor,
                        onChanged: (next) => onChanged(next ?? false),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Recordar sesión en este dispositivo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: context.cTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
