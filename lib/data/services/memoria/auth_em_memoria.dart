import 'dart:async';

import '../../models/usuario.dart';
import '../servico_autenticacao.dart';

/// [ServicoAutenticacao] em memória: usado nos testes e no modo demonstração.
/// Simula a espera de rede e os mesmos erros do Firebase.
class AuthEmMemoria implements ServicoAutenticacao {
  AuthEmMemoria({
    Map<String, (String senha, Usuario usuario)> contas = const {},
    Usuario? usuarioInicial,
    this.atraso = const Duration(seconds: 1),
  })  : _contas = {...contas},
        _atual = usuarioInicial;

  final Map<String, (String senha, Usuario usuario)> _contas;
  final Duration atraso;
  final _controller = StreamController<Usuario?>.broadcast();
  Usuario? _atual;

  /// Quantos e-mails de verificação foram "enviados" (para os testes).
  int verificacoesEnviadas = 0;

  void _definir(Usuario? usuario) {
    _atual = usuario;
    _controller.add(usuario);
  }

  /// Atualiza a conta guardada e o usuário atual.
  void _atualizar(Usuario usuario) {
    final chave = usuario.email.toLowerCase();
    final conta = _contas[chave];
    if (conta != null) _contas[chave] = (conta.$1, usuario);
    _definir(usuario);
  }

  /// Simula o clique no link de verificação (testes).
  void confirmarEmail() {
    final atual = _atual;
    if (atual != null) _atualizar(atual.copyWith(emailVerificado: true));
  }

  Usuario _logado() {
    final atual = _atual;
    if (atual == null) {
      throw const FalhaAutenticacao(
        'Sua sessão expirou. Entre novamente.',
        codigo: 'no-current-user',
      );
    }
    return atual;
  }

  @override
  Stream<Usuario?> get alteracoes async* {
    yield _atual;
    yield* _controller.stream;
  }

  @override
  Future<Usuario> entrar(String email, String senha) async {
    await Future<void>.delayed(atraso);
    final conta = _contas[email.trim().toLowerCase()];
    if (conta == null) {
      throw const FalhaAutenticacao(
        'Não encontramos uma conta com este e-mail.',
        campo: CampoAuth.email,
        codigo: 'user-not-found',
      );
    }
    if (conta.$1 != senha) {
      throw const FalhaAutenticacao(
        'Senha incorreta.',
        campo: CampoAuth.senha,
        codigo: 'wrong-password',
      );
    }
    _definir(conta.$2);
    return conta.$2;
  }

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    await Future<void>.delayed(atraso);
    final chave = email.trim().toLowerCase();
    if (_contas.containsKey(chave)) {
      throw const FalhaAutenticacao(
        'Este e-mail já está cadastrado. Entre ou recupere sua senha.',
        campo: CampoAuth.email,
        codigo: 'email-already-in-use',
      );
    }
    final usuario = Usuario(
      id: 'u${_contas.length + 1}',
      nome: nome.trim(),
      email: chave,
      emailVerificado: false,
    );
    _contas[chave] = (senha, usuario);
    verificacoesEnviadas++;
    _definir(usuario);
    return usuario;
  }

  @override
  Future<void> recuperarSenha(String email) => Future<void>.delayed(atraso);

  @override
  Future<void> sair() async => _definir(null);

  @override
  Future<Usuario> atualizarNome(String nome) async {
    final atualizado = _logado().copyWith(nome: nome.trim());
    _atualizar(atualizado);
    return atualizado;
  }

  @override
  Future<void> reautenticar(String senhaAtual) async {
    await Future<void>.delayed(atraso);
    final conta = _contas[_logado().email.toLowerCase()];
    if (conta == null || conta.$1 != senhaAtual) {
      throw const FalhaAutenticacao(
        'Senha atual incorreta.',
        campo: CampoAuth.senha,
        codigo: 'wrong-password',
      );
    }
  }

  @override
  Future<void> alterarSenha({required String senhaAtual, required String novaSenha}) async {
    await reautenticar(senhaAtual);
    if (novaSenha.length < 8) {
      throw const FalhaAutenticacao(
        'Senha fraca. Use pelo menos 8 caracteres, com letras e números.',
        campo: CampoAuth.novaSenha,
        codigo: 'weak-password',
      );
    }
    final usuario = _logado();
    _contas[usuario.email.toLowerCase()] = (novaSenha, usuario);
  }

  @override
  Future<void> enviarVerificacaoEmail() async {
    _logado();
    verificacoesEnviadas++;
  }

  @override
  Future<Usuario?> recarregar() async => _atual;

  @override
  Future<void> excluirConta() async {
    final usuario = _logado();
    _contas.remove(usuario.email.toLowerCase());
    _definir(null);
  }

  /// Verdadeiro se ainda existe uma conta com este e-mail (testes).
  bool possuiConta(String email) => _contas.containsKey(email.trim().toLowerCase());
}
