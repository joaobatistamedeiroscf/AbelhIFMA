import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../data/app_scope.dart';
import '../../../shared/widgets/widgets.dart';

/// 22 — Perfil.
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  Future<void> _sair(BuildContext context) async {
    final confirmado = await AppFeedback.confirmar(
      context,
      titulo: 'Sair da conta?',
      mensagem: 'Você precisará entrar novamente para acessar seus criatórios.',
      rotuloConfirmar: 'Sair',
      perigo: true,
    );
    if (!confirmado || !context.mounted) return;
    // A estrutura principal (HomeShell) volta ao login ao perceber o logout.
    await AppScope.read(context).sair();
  }

  Future<void> _dadosDeExemplo(BuildContext context) async {
    final store = AppScope.read(context);
    if (!store.possuiDadosDeExemplo) {
      store.carregarDadosDeExemplo();
      AppFeedback.sucesso(context, 'Dados de exemplo adicionados à sua conta.');
      return;
    }
    final confirmado = await AppFeedback.confirmar(
      context,
      titulo: 'Remover dados de exemplo?',
      mensagem: 'Os criatórios, colônias, tarefas e produções de exemplo serão '
          'apagados. Os registros que você criou continuam na conta.',
      rotuloConfirmar: 'Remover',
      perigo: true,
    );
    if (!confirmado || !context.mounted) return;
    store.removerDadosDeExemplo();
    AppFeedback.sucesso(context, 'Dados de exemplo removidos.');
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final usuario = store.usuario;
    return Scaffold(
      appBar: AppHeader.logo(
        titulo: 'Perfil',
        acao: HeaderIconButton(
          icone: Icons.settings_outlined,
          tooltip: 'Configurações',
          onPressed: () => context.abrirTelaCheia(AppRoutes.preferencias),
        ),
      ),
      body: PageBody(
        espacamento: AppSpacing.md,
        children: [
          AppCard(
            sombra: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.amarelo, width: 3),
                      ),
                      child: const AppLogo(),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            usuario.nome.isEmpty ? usuario.primeiroNome : usuario.nome,
                            style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            usuario.email,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body.copyWith(
                              fontSize: 13,
                              color: AppColors.textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                // Etiquetas na largura toda do card: cabem mesmo em 320 px.
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusChip(texto: usuario.papel, tom: TomVisual.verde),
                    StatusChip(
                      texto: store.preferencias.tipoCriacao.rotulo,
                      tom: TomVisual.amarelo,
                    ),
                    if (store.autenticado && !usuario.emailVerificado)
                      const StatusChip(texto: 'E-mail não confirmado', tom: TomVisual.vermelho),
                  ],
                ),
              ],
            ),
          ),
          MenuGrupo(
            opcoes: [
              MenuOpcao(
                icone: Icons.manage_accounts_outlined,
                rotulo: 'Editar perfil',
                onTap: () => context.abrirTelaCheia(AppRoutes.editarPerfil),
              ),
              MenuOpcao(
                icone: Icons.key_outlined,
                rotulo: 'Alterar senha',
                onTap: () => context.abrirTelaCheia(AppRoutes.alterarSenha),
              ),
              MenuOpcao(
                icone: Icons.tune,
                rotulo: 'Preferências',
                onTap: () => context.abrirTelaCheia(AppRoutes.preferencias),
              ),
              MenuOpcao(
                icone: store.possuiDadosDeExemplo
                    ? Icons.delete_sweep_outlined
                    : Icons.auto_awesome_outlined,
                rotulo: store.possuiDadosDeExemplo
                    ? 'Remover dados de exemplo'
                    : 'Carregar dados de exemplo',
                onTap: () => _dadosDeExemplo(context),
              ),
            ],
          ),
          MenuGrupo(
            opcoes: [
              MenuOpcao(
                icone: Icons.info_outline,
                rotulo: 'Sobre o AbelhIFMA',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'AbelhIFMA',
                  applicationVersion: 'v1.0',
                  applicationIcon: const AppLogo(tamanho: 48),
                  applicationLegalese: 'IFMA • Tecnologia no campo',
                ),
              ),
              MenuOpcao(
                icone: Icons.description_outlined,
                rotulo: 'Termos de uso',
                onTap: () => context.abrirTelaCheia(AppRoutes.termos),
              ),
              MenuOpcao(
                icone: Icons.verified_user_outlined,
                rotulo: 'Política de privacidade',
                onTap: () => context.abrirTelaCheia(AppRoutes.privacidade),
              ),
              MenuOpcao(
                icone: Icons.person_remove_outlined,
                rotulo: 'Excluir conta',
                destrutiva: true,
                onTap: () => context.abrirTelaCheia(AppRoutes.excluirConta),
              ),
              MenuOpcao(
                icone: Icons.logout,
                rotulo: 'Sair',
                destrutiva: true,
                onTap: () => _sair(context),
              ),
            ],
          ),
          Text(
            'AbelhIFMA v1.0 • IFMA ${DateTime.now().year}',
            textAlign: TextAlign.center,
            style: AppTextStyles.label,
          ),
        ],
      ),
    );
  }
}
