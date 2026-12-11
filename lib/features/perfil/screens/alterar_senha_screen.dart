import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/services/servico_autenticacao.dart';
import '../../../shared/mixins/acao_de_conta.dart';
import '../../../shared/widgets/widgets.dart';

/// Alterar senha dentro do app: confirma a senha atual (reautenticação)
/// e grava a nova. Os erros do Firebase chegam traduzidos.
class AlterarSenhaScreen extends StatefulWidget {
  const AlterarSenhaScreen({super.key});

  @override
  State<AlterarSenhaScreen> createState() => _AlterarSenhaScreenState();
}

class _AlterarSenhaScreenState extends State<AlterarSenhaScreen>
    with AcaoDeConta<AlterarSenhaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirmacao = TextEditingController();

  @override
  void dispose() {
    for (final c in [_atual, _nova, _confirmacao]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    final store = AppScope.read(context);
    final ok = await executar(
      () => store.alterarSenha(senhaAtual: _atual.text, novaSenha: _nova.text),
    );
    if (!ok) return;
    if (!mounted) return;
    AppFeedback.sucesso(context, 'Senha alterada com sucesso.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => TelaFormulario(
        titulo: 'Alterar senha',
        formKey: _formKey,
        children: [
          CampoSenha(
            key: const ValueKey('senha-atual'),
            rotulo: 'Senha atual',
            controller: _atual,
            enabled: !carregando,
            validator: (v) => Validators.obrigatorio(v, 'Informe a senha atual.'),
            errorText: erroDoCampo(CampoAuth.senha, 'Confira a senha atual.'),
            onChanged: limparFalha,
          ),
          const SizedBox(height: AppSpacing.md),
          CampoSenha(
            key: const ValueKey('senha-nova'),
            rotulo: 'Nova senha',
            hint: 'Mínimo de 8 caracteres',
            controller: _nova,
            enabled: !carregando,
            autofillHints: const [AutofillHints.newPassword],
            validator: (v) => Validators.senha(v) ??
                (v == _atual.text ? 'A nova senha deve ser diferente da atual.' : null),
            errorText: erroDoCampo(CampoAuth.novaSenha, 'Escolha outra senha.'),
            onChanged: limparFalha,
          ),
          const SizedBox(height: AppSpacing.md),
          CampoSenha(
            key: const ValueKey('senha-confirmacao'),
            rotulo: 'Confirmar nova senha',
            hint: 'Repita a nova senha',
            controller: _confirmacao,
            enabled: !carregando,
            textInputAction: TextInputAction.done,
            autofillHints: null,
            validator: (v) => v != _nova.text ? 'As senhas não conferem.' : null,
            onFieldSubmitted: (_) => _salvar(),
          ),
          if (falha != null) ...[
            const SizedBox(height: AppSpacing.md),
            AlertaErro(falha!.mensagem),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            rotulo: 'Alterar senha',
            rotuloCarregando: 'Alterando…',
            carregando: carregando,
            onPressed: _salvar,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: carregando ? null : () => context.abrirTelaCheia(AppRoutes.recuperarSenha),
            child: const Text('Esqueci minha senha atual'),
          ),
        ],
      );
}
