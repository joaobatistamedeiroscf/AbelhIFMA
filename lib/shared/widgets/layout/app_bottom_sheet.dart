import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Folha que sobe da parte de baixo da tela, no padrão do app: alça, título,
/// subtítulo opcional, rolagem e largura máxima no tablet/desktop.
///
/// ```dart
/// final dia = await AppBottomSheet.abrir<DateTime>(
///   context,
///   titulo: 'Agenda',
///   builder: (contexto) => CalendarioMensal(...),
/// );
/// ```
abstract final class AppBottomSheet {
  /// Abre a folha acima da barra de abas. [builder] recebe o contexto da
  /// folha: use `Navigator.of(contexto).pop(valor)` para devolver um valor.
  static Future<T?> abrir<T>(
    BuildContext context, {
    required String titulo,
    String? subtitulo,
    double larguraMaxima = AppSpacing.maxFormWidth,
    required WidgetBuilder builder,
  }) =>
      showModalBottomSheet<T>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: AppColors.branco,
        builder: (contexto) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg + MediaQuery.viewInsetsOf(contexto).bottom,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: larguraMaxima),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      titulo,
                      style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (subtitulo != null) Text(subtitulo, style: AppTextStyles.caption),
                    const SizedBox(height: AppSpacing.md),
                    builder(contexto),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
