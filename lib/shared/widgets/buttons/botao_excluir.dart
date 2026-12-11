import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import 'app_button.dart';

/// Botão vermelho "Excluir …" do fim das telas de edição, já com o
/// espaçamento acima dele.
class BotaoExcluir extends StatelessWidget {
  const BotaoExcluir({super.key, required this.rotulo, required this.onPressed});

  final String rotulo;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: AppButton(
          rotulo: rotulo,
          icone: Icons.delete_outline,
          variante: VarianteBotao.perigo,
          onPressed: onPressed,
        ),
      );
}
