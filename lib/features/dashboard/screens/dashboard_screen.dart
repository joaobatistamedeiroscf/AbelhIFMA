import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/app_scope.dart';
import '../../../data/models/models.dart';
import '../../../data/services/servico_autenticacao.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/widgets/widgets.dart';
import '../../home/home_shell.dart';

/// 05 — Dashboard / Início.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _reenviarVerificacao(BuildContext context) async {
    final store = AppScope.read(context);
    try {
      await store.reenviarVerificacao();
      if (!context.mounted) return;
      AppFeedback.sucesso(context, 'Enviamos um novo link para ${store.usuario.email}.');
    } on FalhaAutenticacao catch (falha) {
      if (!context.mounted) return;
      AppFeedback.informar(context, 'Não foi possível reenviar', falha.mensagem);
    }
  }

  Future<void> _conferirVerificacao(BuildContext context) async {
    final store = AppScope.read(context);
    try {
      final verificado = await store.atualizarVerificacao();
      if (!context.mounted) return;
      if (verificado) {
        AppFeedback.sucesso(context, 'E-mail confirmado. Obrigado!');
      } else {
        AppFeedback.informar(
          context,
          'Ainda não confirmado',
          'Abra o link que enviamos para ${store.usuario.email} e toque aqui de novo.',
        );
      }
    } on FalhaAutenticacao catch (falha) {
      if (!context.mounted) return;
      AppFeedback.informar(context, 'Não foi possível conferir', falha.mensagem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final criatorios = store.criatorios;
    final proximas = store.tarefasPendentes.take(3).toList();
    final coloniasEmAtencao = criatorios
        .expand((c) => store.coloniasDo(c.id))
        .where((c) => c.status == StatusColonia.atencao || c.status == StatusColonia.problema)
        .length;
    final alertas = store.alertas.length;
    final tipos = store.tiposVisiveis;
    final usuario = store.usuario;

    return Scaffold(
      appBar: AppHeader.logo(
        titulo: 'AbelhIFMA',
        subtitulo: 'Gestão rural inteligente',
        acao: HeaderIconButton(
          icone: alertas == 0 ? Icons.notifications_none : Icons.notifications_active_outlined,
          tooltip: 'Notificações',
          contador: alertas,
          onPressed: () => context.abrirNaAba(AppRoutes.notificacoes),
        ),
      ),
      body: PageBody(
        children: [
          Text('Olá, ${usuario.primeiroNome}! 👋', style: AppTextStyles.display),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Vamos cuidar das suas abelhas.',
            style: AppTextStyles.body.copyWith(
              fontSize: 15,
              color: AppColors.textoSecundario,
            ),
          ),
          if (store.autenticado && !usuario.emailVerificado) ...[
            const SizedBox(height: AppSpacing.lg),
            InfoBanner(
              icone: Icons.mark_email_unread_outlined,
              titulo: 'Confirme seu e-mail',
              texto: 'Enviamos um link de verificação para ${usuario.email}. '
                  'Toque aqui para reenviar.',
              onTap: () => _reenviarVerificacao(context),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _conferirVerificacao(context),
                child: const Text('Já confirmei'),
              ),
            ),
          ],
          if (store.contaVazia) ...[
            const SizedBox(height: AppSpacing.lg),
            InfoBanner(
              icone: Icons.auto_awesome_outlined,
              tom: TomVisual.verde,
              titulo: 'Sua conta ainda está vazia',
              texto: 'Toque aqui para carregar os dados de exemplo e explorar o app. '
                  'Você pode removê-los depois pelo Perfil.',
              onTap: () {
                store.carregarDadosDeExemplo();
                AppFeedback.sucesso(context, 'Dados de exemplo adicionados à sua conta.');
              },
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          LinhaIndicadores(
            indicadores: [
              if (tipos.contains(TipoCriatorio.apiario))
                StatCard(
                  valor: '${store.criatoriosDoTipo(TipoCriatorio.apiario).length}',
                  rotulo: 'Apiários',
                  tom: TomVisual.amarelo,
                ),
              if (tipos.contains(TipoCriatorio.meliponario))
                StatCard(
                  valor: '${store.criatoriosDoTipo(TipoCriatorio.meliponario).length}',
                  rotulo: 'Meliponários',
                  tom: TomVisual.verde,
                ),
              StatCard(
                valor: '${store.totalColonias}',
                rotulo: 'Colônias',
                tom: TomVisual.cinza,
              ),
              StatCard(
                valor: '${store.tarefasPendentes.length}',
                rotulo: 'Pendentes',
                tom: TomVisual.amarelo,
              ),
            ],
          ),
          if (coloniasEmAtencao > 0) ...[
            const SizedBox(height: AppSpacing.md),
            InfoBanner(
              icone: Icons.warning_amber_rounded,
              texto: coloniasEmAtencao == 1
                  ? '1 colônia precisa de atenção.'
                  : '$coloniasEmAtencao colônias precisam de atenção.',
              onTap: () => context.abrirNaAba(AppRoutes.notificacoes),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TituloSecao(
            'Meus criatórios',
            rotuloAcao: 'Ver todos',
            onAcao: () => HomeShell.irPara(context, AbaHome.criatorios),
          ),
          if (criatorios.isEmpty)
            const CardListaPontuada(itens: [], vazio: 'Nenhum criatório cadastrado.')
          else
            GradeResponsiva(
              larguraMinimaItem: 150,
              maxColunas: 4,
              children: [
                for (final c in criatorios)
                  CriatorioResumoCard(
                    criatorio: c,
                    totalColonias: store.coloniasDo(c.id).length,
                    onTap: () => context.abrirNaAba(AppRoutes.criatorioDetalhes, argumentos: c.id),
                  ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          TituloSecao(
            'Próximas tarefas',
            rotuloAcao: 'Ver agenda',
            onAcao: () => HomeShell.irPara(context, AbaHome.tarefas),
          ),
          CardListaPontuada(
            vazio: 'Nenhuma tarefa pendente. 🎉',
            itens: [
              for (final t in proximas)
                ItemPontuado(
                  corPonto: t.prioridade.tom.destaque,
                  titulo: t.titulo,
                  subtitulo: store.criatorio(t.criatorioId)?.nome,
                  trailing: StatusChip(
                    texto: Formatters.dataRelativa(t.data, agora: store.agora),
                    tom: Formatters.dataRelativa(t.data, agora: store.agora) == 'Hoje'
                        ? TomVisual.vermelho
                        : TomVisual.amarelo,
                  ),
                  onTap: () => context.abrirTelaCheia(AppRoutes.editarTarefa, argumentos: t.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            rotulo: '+ Novo criatório',
            onPressed: () => context.abrirTelaCheia(AppRoutes.escolherTipo),
          ),
        ],
      ),
    );
  }
}
