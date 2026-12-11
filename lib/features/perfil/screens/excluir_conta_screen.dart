import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/services/servico_autenticacao.dart';
import '../../../shared/mixins/acao_de_conta.dart';
import '../../../shared/widgets/widgets.dart';

/// Excluir conta: confirmação, reautenticação com a senha, exclusão de
/// todos os dados do usuário no Firestore (em lote, incluindo
/// `usuarios/{uid}`), exclusão da conta no Firebase Auth e volta ao login.
class ExcluirContaScreen extends StatefulWidget {
  const ExcluirContaScreen({super.key});

  @override
  State<ExcluirContaScreen> createState() => _ExcluirContaScreenState();
}

class _ExcluirContaScreenState extends State<ExcluirContaScreen>
    with AcaoDeConta<ExcluirContaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _senha = TextEditingController();

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  Future<void> _excluir() async {
    if (carregando || !_formKey.currentState!.validate()) return;
    final confirmado = await AppFeedback.confirmar(
      context,
      titulo: 'Excluir sua conta?',
      mensagem: 'Todos os criatórios, colônias, históricos, tarefas e produções serão '
          'apagados definitivamente. Esta ação não poderá ser desfeita.',
      rotuloConfirmar: 'Excluir conta',
      perigo: true,
    );
    if (!confirmado || !mounted) return;
    final store = AppScope.read(context);
    if (!await executar(() => store.excluirConta(_senha.text))) return;
    if (!mounted) return;
    AppFeedback.sucesso(context, 'Sua conta e seus dados foram excluídos.');
    context.reiniciarEm(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) => TelaFormulario(
        titulo: 'Excluir conta',
        subtitulo: AppScope.of(context).usuario.email,
        formKey: _formKey,
        children: [
          const InfoBanner(
            icone: Icons.warning_amber_rounded,
            tom: TomVisual.vermelho,
            titulo: 'Esta ação é permanente',
            texto: 'Serão apagados seu perfil, criatórios, colônias, revisões, manejos, '
                'tarefas, produções e os lembretes agendados neste aparelho.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Para confirmar que é você, informe sua senha.',
            style: AppTextStyles.body.copyWith(color: AppColors.textoSecundario),
          ),
          const SizedBox(height: AppSpacing.md),
          CampoSenha(
            key: const ValueKey('senha-exclusao'),
            rotulo: 'Senha',
            controller: _senha,
            enabled: !carregando,
            textInputAction: TextInputAction.done,
            validator: (v) => Validators.obrigatorio(v, 'Informe sua senha.'),
            errorText: erroDoCampo(CampoAuth.senha, 'Confira a senha.'),
            onChanged: limparFalha,
            onFieldSubmitted: (_) => _excluir(),
          ),
          if (falha != null) ...[
            const SizedBox(height: AppSpacing.md),
            AlertaErro(falha!.mensagem),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            rotulo: 'Excluir minha conta',
            rotuloCarregando: 'Excluindo…',
            icone: Icons.delete_forever_outlined,
            variante: VarianteBotao.perigo,
            carregando: carregando,
            onPressed: _excluir,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            rotulo: 'Cancelar',
            variante: VarianteBotao.secundario,
            onPressed: carregando ? null : () => Navigator.of(context).maybePop(),
          ),
        ],
      );
}
