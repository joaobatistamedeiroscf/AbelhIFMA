import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../inputs/icone_svg.dart';

/// Faixa vermelha com uma mensagem de erro (ex.: retornada pelo Firebase:
/// "Senha incorreta.", "Este e-mail já está cadastrado."...).
class AlertaErro extends StatelessWidget {
  const AlertaErro(this.mensagem, {super.key});

  final String mensagem;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.erroClaro,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              const IconeSvg(AppAssets.iconeAlerta, tamanho: 16),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  mensagem,
                  style: AppTextStyles.caption.copyWith(color: AppColors.erro),
                ),
              ),
            ],
          ),
        ),
      );
}
