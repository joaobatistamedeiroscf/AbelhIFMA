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

  void _definir(Usuario? usuario) {
    _atual = usuario;
    _controller.add(usuario);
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
    final usuario = Usuario(id: 'u${_contas.length + 1}', nome: nome.trim(), email: chave);
    _contas[chave] = (senha, usuario);
    _definir(usuario);
    return usuario;
  }

  @override
  Future<void> recuperarSenha(String email) => Future<void>.delayed(atraso);

  @override
  Future<void> sair() async => _definir(null);
}
