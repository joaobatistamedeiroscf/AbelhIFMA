import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_router.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/app_scope.dart';
import '../../../data/models/models.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/widgets/widgets.dart';
import '../widgets/registrar_atividade_sheet.dart';

/// 10 — Detalhes do criatório.
class CriatorioDetalhesScreen extends StatelessWidget {
  const CriatorioDetalhesScreen({super.key, required this.criatorioId});

  final String criatorioId;

  void _excluir(BuildContext context, Criatorio criatorio) {
    final store = AppScope.read(context);
    final colonias = store.coloniasDo(criatorio.id).length;
    AppFeedback.confirmarExclusao(
      context,
      titulo: 'Excluir ${criatorio.tipo.nome.toLowerCase()}?',
      detalhe: 'Serão apagados também '
          '${colonias == 1 ? '1 colônia' : '$colonias colônias'}, o histórico delas, '
          'as produções e as tarefas ligadas a "${criatorio.nome}".',
      sucesso: '${criatorio.nome} excluído.',
      excluir: () => store.excluirCriatorio(criatorio.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final criatorio = store.criatorio(criatorioId);
    if (criatorio == null) return const TelaNaoEncontrada(titulo: 'Criatório não encontrado');

    final colonias = store.coloniasDo(criatorio.id);
    final atividades = store.atividadesDoCriatorio(criatorio.id).take(4).toList();
    final variacao = store.variacaoMensal(criatorioId: criatorio.id);
    final totais = store.totaisPorUnidade(criatorioId: criatorio.id);
    final totaisMes = store.totaisPorUnidade(criatorioId: criatorio.id, mes: store.agora);

    void novaColonia() => context.abrirTelaCheia(AppRoutes.novaColonia, argumentos: criatorio.id);

    return Scaffold(
      appBar: AppHeader.voltar(
        titulo: criatorio.nome,
        subtitulo: '${criatorio.tipo.nome} • ${criatorio.cidadeUf}',
        acao: PopupMenuButton<String>(
          tooltip: 'Mais opções',
          icon: const Icon(Icons.more_vert),
          onSelected: (opcao) {
            switch (opcao) {
              case 'editar':
                context.abrirTelaCheia(AppRoutes.editarCriatorio, argumentos: criatorio.id);
              case 'colonias':
                context.abrirNaAba(AppRoutes.colonias, argumentos: criatorio.id);
              case 'producao':
                context.abrirTelaCheia(
                  AppRoutes.novaProducao,
                  argumentos: NovaProducaoArgs(criatorioId: criatorio.id),
                );
              case 'excluir':
                _excluir(context, criatorio);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'editar', child: Text('Editar')),
            PopupMenuItem(value: 'colonias', child: Text('Ver colônias')),
            PopupMenuItem(value: 'producao', child: Text('Registrar produção')),
            PopupMenuItem(
              value: 'excluir',
              child: Text('Excluir', style: TextStyle(color: AppColors.erro)),
            ),
          ],
        ),
      ),
      body: PageBody(
        children: [
          LinhaIndicadores(
            indicadores: [
              StatCard(valor: '${colonias.length}', rotulo: 'Colônias', tom: TomVisual.amarelo),
              StatCard(
                valor: '${store.revisoesDoCriatorio(criatorio.id)}',
                rotulo: 'Revisões',
                tom: TomVisual.verde,
              ),
              StatCard(
                valor: Formatters.totais(totais),
                rotulo: 'Produção',
                tom: TomVisual.cinza,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LinhaFormulario(
            larguraMinima: 280,
            children: [
              AppButton(rotulo: '+ Nova colônia', onPressed: novaColonia),
              AppButton(
                rotulo: 'Registrar atividade',
                variante: VarianteBotao.secundario,
                onPressed: colonias.isEmpty
                    ? novaColonia
                    : () => abrirRegistrarAtividade(context, colonias: colonias),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TituloSecao(
            'Colônias',
            rotuloAcao: 'Ver todas',
            onAcao: () => context.abrirNaAba(AppRoutes.colonias, argumentos: criatorio.id),
          ),
          CardListaPontuada(
            vazio: 'Nenhuma colônia cadastrada.',
            itens: [
              for (final c in colonias.take(3))
                ItemPontuado(
                  corPonto: c.status.tom.destaque,
                  titulo: '${c.identificacao} • ${c.especie}',
                  subtitulo: c.ultimaRevisao == null
                      ? 'Ainda não revisada'
                      : 'Revisada em ${Formatters.data(c.ultimaRevisao!)}',
                  trailing: StatusChip(texto: c.status.rotulo, tom: c.status.tom),
                  onTap: () => context.abrirNaAba(AppRoutes.coloniaDetalhes, argumentos: c.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const TituloSecao('Atividades recentes'),
          CardListaPontuada(
            vazio: 'Nenhuma atividade registrada.',
            itens: [
              for (final a in atividades)
                ItemPontuado(
                  corPonto: a.tom.destaque,
                  titulo: a.titulo == 'Revisão' ? 'Revisão concluída' : a.titulo,
                  subtitulo: '${store.colonia(a.coloniaId)?.identificacao ?? ''} • ${a.descricao}',
                  trailing: StatusChip(
                    texto: Formatters.diaMesAbreviado(a.data),
                    tom: TomVisual.amarelo,
                  ),
                  onTap: () => context.abrirNaAba(AppRoutes.historico, argumentos: a.coloniaId),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          InfoBanner(
            icone: Icons.balance_outlined,
            tom: TomVisual.verde,
            titulo: 'Produção em ${Formatters.mesExtenso(store.agora)}',
            texto: '${Formatters.totais(totaisMes)}'
                '${variacao == null ? '' : ' • ${variacao >= 0 ? '+' : ''}${variacao.round()}% no mês'}',
            onTap: () => context.abrirTelaCheia(
              AppRoutes.novaProducao,
              argumentos: NovaProducaoArgs(criatorioId: criatorio.id),
            ),
          ),
        ],
      ),
    );
  }
}
