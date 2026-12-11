import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../data/app_scope.dart';
import '../../../data/models/models.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/widgets/widgets.dart';

/// 07 — Escolher tipo (Apiário ou Meliponário selecionado).
///
/// Mostra só os tipos do "tipo de criação" escolhido nas Preferências.
class EscolherTipoScreen extends StatefulWidget {
  const EscolherTipoScreen({super.key});

  @override
  State<EscolherTipoScreen> createState() => _EscolherTipoScreenState();
}

class _EscolherTipoScreenState extends State<EscolherTipoScreen> {
  TipoCriatorio? _tipo;

  @override
  Widget build(BuildContext context) {
    final tipos = AppScope.of(context).tiposVisiveis;
    final selecionado = tipos.contains(_tipo) ? _tipo! : tipos.first;
    return Scaffold(
        appBar: const AppHeader.voltar(titulo: 'Novo criatório'),
        body: PageBody(
          maxWidth: AppSpacing.maxFormWidth + 80,
          children: [
            Text(
              tipos.length == 1
                  ? 'Seu tipo de criação é ${tipos.first == TipoCriatorio.apiario ? 'apicultura' : 'meliponicultura'}. '
                      'Você pode mudar isso em Perfil → Preferências.'
                  : 'Selecione o tipo de criatório.',
              style: AppTextStyles.body.copyWith(color: AppColors.textoSecundario),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final tipo in tipos) ...[
              TipoSelecaoCard(
                titulo: tipo.nomeMaiusculo,
                descricao: tipo.descricao,
                icone: tipo.icone,
                tom: tipo.tom,
                selecionado: selecionado == tipo,
                onTap: () => setState(() => _tipo = tipo),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppButton(
              rotulo: 'Continuar',
              // Substitui esta tela para que "voltar" no formulário retorne à origem.
              onPressed: () => Navigator.of(context)
                  .pushReplacementNamed(AppRoutes.novoCriatorio, arguments: selecionado),
            ),
          ],
        ),
      );
  }
}
