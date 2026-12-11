import 'package:flutter/widgets.dart';

import '../../data/services/servico_autenticacao.dart';

/// Estado das telas de conta que chamam o Firebase Auth (editar perfil,
/// alterar senha, excluir conta): botão carregando e erro traduzido.
///
/// ```dart
/// if (!await executar(() => store.alterarSenha(...))) return;
/// if (!mounted) return;
/// AppFeedback.sucesso(context, 'Senha alterada.');
/// ```
/// Na tela: `AppButton(carregando: carregando, ...)` e, se `falha != null`,
/// `AlertaErro(falha!.mensagem)`.
mixin AcaoDeConta<T extends StatefulWidget> on State<T> {
  bool carregando = false;
  FalhaAutenticacao? falha;

  /// Executa [acao] mostrando o carregamento. Devolve true se deu certo; em
  /// caso de [FalhaAutenticacao], guarda o erro em [falha] e devolve false.
  Future<bool> executar(Future<void> Function() acao) async {
    if (carregando) return false;
    FocusScope.of(context).unfocus();
    setState(() {
      carregando = true;
      falha = null;
    });
    try {
      await acao();
      if (mounted) setState(() => carregando = false);
      return true;
    } on FalhaAutenticacao catch (erro) {
      if (mounted) {
        setState(() {
          carregando = false;
          falha = erro;
        });
      }
      return false;
    }
  }

  /// Some com o erro assim que o usuário volta a digitar.
  void limparFalha([String? _]) {
    if (falha != null) setState(() => falha = null);
  }

  /// Texto de erro do campo indicado pela falha (ou null).
  String? erroDoCampo(CampoAuth campo, String texto) => falha?.campo == campo ? texto : null;
}
