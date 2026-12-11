import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../shared/mixins/acao_de_conta.dart';
import '../../../shared/mixins/preencher_formulario.dart';
import '../../../shared/widgets/widgets.dart';

/// Editar perfil: altera o nome no Firebase Auth e em `usuarios/{uid}`.
class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({super.key});

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen>
    with PreencherFormulario<EditarPerfilScreen>, AcaoDeConta<EditarPerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();

  @override
  void preencher(AppStore store) => _nome.text = store.usuario.nome;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    final store = AppScope.read(context);
    if (!await executar(() => store.atualizarNome(_nome.text))) return;
    if (!mounted) return;
    AppFeedback.sucesso(context, 'Perfil atualizado com sucesso.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = AppScope.of(context).usuario;
    return TelaFormulario(
      titulo: 'Editar perfil',
      subtitulo: usuario.email,
      formKey: _formKey,
      children: [
        CampoFormulario(
          rotulo: 'Nome',
          controller: _nome,
          hint: 'Seu nome completo',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          validator: (v) => Validators.obrigatorio(v, 'Informe seu nome.'),
        ),
        const SizedBox(height: AppSpacing.md),
        InfoBanner(
          icone: Icons.mail_outline,
          tom: TomVisual.verde,
          texto: 'E-mail da conta: ${usuario.email}',
        ),
        if (falha != null) ...[
          const SizedBox(height: AppSpacing.md),
          AlertaErro(falha!.mensagem),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          rotulo: 'Salvar alterações',
          rotuloCarregando: 'Salvando…',
          carregando: carregando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
