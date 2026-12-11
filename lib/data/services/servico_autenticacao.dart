import '../models/usuario.dart';

/// Contrato de autenticação usado pelo [AppStore].
///
/// - `FirebaseAuthService`: Firebase Authentication (app real).
/// - `AuthEmMemoria`: contas em memória (testes e modo demonstração).
///
/// Todos os métodos que falham lançam [FalhaAutenticacao] com a mensagem
/// já traduzida para português.
abstract interface class ServicoAutenticacao {
  /// Usuário atual ao assinar, e depois a cada login/logout ou alteração.
  Stream<Usuario?> get alteracoes;

  /// Lança [FalhaAutenticacao] quando não for possível entrar.
  Future<Usuario> entrar(String email, String senha);

  /// Cria a conta e envia o e-mail de verificação.
  /// Lança [FalhaAutenticacao] (ex.: e-mail já cadastrado).
  Future<Usuario> cadastrar({required String nome, required String email, required String senha});

  /// Lança [FalhaAutenticacao] (ex.: e-mail inválido).
  Future<void> recuperarSenha(String email);

  Future<void> sair();

  /// Altera o nome exibido da conta (displayName).
  Future<Usuario> atualizarNome(String nome);

  /// Confirma a senha atual do usuário logado (exigido antes de operações
  /// sensíveis). Lança [FalhaAutenticacao] com `campo: senha` se estiver errada.
  Future<void> reautenticar(String senhaAtual);

  /// Reautentica com [senhaAtual] e troca a senha.
  Future<void> alterarSenha({required String senhaAtual, required String novaSenha});

  /// (Re)envia o e-mail de verificação para o usuário logado.
  Future<void> enviarVerificacaoEmail();

  /// Recarrega o usuário do servidor e devolve o estado atualizado
  /// (ex.: depois de clicar no link de verificação).
  Future<Usuario?> recarregar();

  /// Exclui a conta do usuário logado. Chame [reautenticar] antes.
  Future<void> excluirConta();
}

/// Campo do formulário ao qual o erro se refere.
enum CampoAuth { email, senha, novaSenha, geral }

/// Erro de autenticação já traduzido para exibir ao usuário.
class FalhaAutenticacao implements Exception {
  const FalhaAutenticacao(this.mensagem, {this.campo = CampoAuth.geral, this.codigo});

  /// Texto em português para exibir na tela.
  final String mensagem;
  final CampoAuth campo;

  /// Código original do Firebase (ex.: `wrong-password`), útil para depuração.
  final String? codigo;

  @override
  String toString() => 'FalhaAutenticacao($codigo): $mensagem';
}
