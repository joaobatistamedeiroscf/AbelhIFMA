import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/widgets.dart';

/// "Registrar atividade" dos detalhes do criatório: escolhe a colônia e o
/// tipo (revisão ou manejo) e abre direto o formulário certo.
Future<void> abrirRegistrarAtividade(
  BuildContext context, {
  required List<Colonia> colonias,
}) async {
  final escolha = await AppBottomSheet.abrir<(String, TipoAtividade)>(
    context,
    titulo: 'Registrar atividade',
    builder: (_) => _EscolhaAtividade(colonias: colonias),
  );
  if (escolha == null || !context.mounted) return;
  final (coloniaId, tipo) = escolha;
  context.abrirTelaCheia(
    tipo == TipoAtividade.revisao ? AppRoutes.novaRevisao : AppRoutes.registrarManejo,
    argumentos: coloniaId,
  );
}

class _EscolhaAtividade extends StatefulWidget {
  const _EscolhaAtividade({required this.colonias});

  final List<Colonia> colonias;

  @override
  State<_EscolhaAtividade> createState() => _EscolhaAtividadeState();
}

class _EscolhaAtividadeState extends State<_EscolhaAtividade> {
  late String? _coloniaId = widget.colonias.firstOrNull?.id;
  TipoAtividade _tipo = TipoAtividade.revisao;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CampoSelecao<String>(
            rotulo: 'Colônia',
            opcoes: [for (final c in widget.colonias) c.id],
            rotuloDe: (id) {
              final c = widget.colonias.where((c) => c.id == id).firstOrNull;
              return c == null ? '' : '${c.identificacao} • ${c.especie}';
            },
            valor: _coloniaId,
            onChanged: (id) => setState(() => _coloniaId = id),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('TIPO', style: AppTextStyles.label.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.sm),
          ChipsSelecao<TipoAtividade>(
            opcoes: TipoAtividade.values,
            selecionado: _tipo,
            rotuloDe: (t) => t == TipoAtividade.revisao ? 'Revisão' : 'Manejo',
            onChanged: (t) => setState(() => _tipo = t),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            rotulo: 'Continuar',
            onPressed: _coloniaId == null
                ? null
                : () => Navigator.of(context).pop((_coloniaId!, _tipo)),
          ),
        ],
      );
}
