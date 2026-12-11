import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';

/// Filtro ativo com botão para limpar ("📅 12/12/2026  ✕").
class ChipRemovivel extends StatelessWidget {
  const ChipRemovivel({
    super.key,
    required this.rotulo,
    required this.onRemover,
    this.icone,
    this.tooltipRemover = 'Limpar filtro',
  });

  final String rotulo;
  final VoidCallback onRemover;
  final IconData? icone;
  final String tooltipRemover;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            color: AppColors.amareloClaro,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.amarelo),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icone != null) ...[
                Icon(icone, size: 16, color: AppColors.dourado),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  rotulo,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.carvao,
                  ),
                ),
              ),
              IconButton(
                tooltip: tooltipRemover,
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: const Icon(Icons.close, color: AppColors.carvao),
                onPressed: onRemover,
              ),
            ],
          ),
        ),
      );
}
