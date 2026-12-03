import '../models/usuario.dart';

/// Contrato de autenticação usado pelo [AppStore].
///
/// - `FirebaseAuthService`: Firebase Authentication (app real).
/// - `AuthEmMemoria`: contas em memória (testes e modo demonstração).
abstract interface class ServicoAutenticacao {
  /// Usuário atual ao assinar, e depois a cada login/logout.
  Stream<Usuario?> get alteracoes;

  /// Lança [FalhaAutenticacao] quando não for possível entrar.
  Future<Usuario> entrar(String email, String senha);

  /// Lança [FalhaAutenticacao] (ex.: e-mail já cadastrado).
  Future<Usuario> cadastrar({required String nome, required String email, required String senha});

  /// Lança [FalhaAutenticacao] (ex.: e-mail inválido).
  Future<void> recuperarSenha(String email);

  Future<void> sair();
}

/// Campo do formulário ao qual o erro se refere.
enum CampoAuth { email, senha, geral }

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
