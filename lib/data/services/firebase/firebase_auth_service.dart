import 'package:firebase_auth/firebase_auth.dart';

import '../../models/usuario.dart';
import '../servico_autenticacao.dart';

/// [ServicoAutenticacao] sobre o Firebase Authentication (e-mail e senha).
class FirebaseAuthService implements ServicoAutenticacao {
  FirebaseAuthService([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance {
    // E-mails de redefinição de senha em português.
    _auth.setLanguageCode('pt');
  }

  final FirebaseAuth _auth;

  @override
  Stream<Usuario?> get alteracoes => _auth.userChanges().map(_converter);

  @override
  Future<Usuario> entrar(String email, String senha) => _executar(() async {
        final credencial = await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: senha,
        );
        return _converter(credencial.user)!;
      });

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) =>
      _executar(() async {
        final credencial = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: senha,
        );
        final user = credencial.user!;
        await user.updateDisplayName(nome.trim());
        // O cadastro não depende do envio: se falhar, o Início oferece reenviar.
        try {
          await user.sendEmailVerification();
        } catch (_) {}
        return Usuario(
          id: user.uid,
          nome: nome.trim(),
          email: user.email ?? email.trim(),
          emailVerificado: user.emailVerified,
        );
      });

  @override
  Future<void> recuperarSenha(String email) =>
      _executar(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sair() => _auth.signOut();

  User get _user {
    final user = _auth.currentUser;
    if (user == null) throw traduzir('no-current-user');
    return user;
  }

  @override
  Future<Usuario> atualizarNome(String nome) => _executar(() async {
        final user = _user;
        await user.updateDisplayName(nome.trim());
        await user.reload();
        return _converter(_auth.currentUser) ?? _converter(user)!;
      });

  @override
  Future<void> reautenticar(String senhaAtual) => _executar(() async {
        final user = _user;
        final credencial = EmailAuthProvider.credential(
          email: user.email ?? '',
          password: senhaAtual,
        );
        try {
          await user.reauthenticateWithCredential(credencial);
        } on FirebaseAuthException catch (e) {
          // Aqui "credencial inválida" só pode ser a senha atual.
          if (const ['wrong-password', 'invalid-credential', 'INVALID_LOGIN_CREDENTIALS']
              .contains(e.code)) {
            throw FalhaAutenticacao(
              'Senha atual incorreta.',
              campo: CampoAuth.senha,
              codigo: e.code,
            );
          }
          rethrow;
        }
      });

  @override
  Future<void> alterarSenha({required String senhaAtual, required String novaSenha}) async {
    await reautenticar(senhaAtual);
    await _executar(() async {
      try {
        await _user.updatePassword(novaSenha);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'weak-password' || e.code == 'password-does-not-meet-requirements') {
          throw FalhaAutenticacao(
            'Senha fraca. Use pelo menos 8 caracteres, com letras e números.',
            campo: CampoAuth.novaSenha,
            codigo: e.code,
          );
        }
        rethrow;
      }
    });
  }

  @override
  Future<void> enviarVerificacaoEmail() =>
      _executar(() => _user.sendEmailVerification());

  @override
  Future<Usuario?> recarregar() => _executar(() async {
        await _auth.currentUser?.reload();
        return _converter(_auth.currentUser);
      });

  @override
  Future<void> excluirConta() => _executar(() => _user.delete());

  static Usuario? _converter(User? user) => user == null
      ? null
      : Usuario(
          id: user.uid,
          nome: user.displayName ?? '',
          email: user.email ?? '',
          emailVerificado: user.emailVerified,
        );

  static Future<T> _executar<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } on FalhaAutenticacao {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw traduzir(e.code);
    } catch (_) {
      throw const FalhaAutenticacao(
        'Não foi possível concluir agora. Tente novamente.',
        codigo: 'desconhecido',
      );
    }
  }

  /// Traduz os códigos do Firebase Auth para mensagens em português.
  static FalhaAutenticacao traduzir(String codigo) => switch (codigo) {
        'invalid-email' || 'missing-email' => FalhaAutenticacao(
            'O e-mail informado não é válido.',
            campo: CampoAuth.email,
            codigo: codigo,
          ),
        'user-not-found' => FalhaAutenticacao(
            'Não encontramos uma conta com este e-mail.',
            campo: CampoAuth.email,
            codigo: codigo,
          ),
        'wrong-password' => FalhaAutenticacao(
            'Senha incorreta.',
            campo: CampoAuth.senha,
            codigo: codigo,
          ),
        // Com a "proteção contra enumeração de e-mails" ativada (padrão em
        // projetos novos), o Firebase não diz qual dos dois está errado.
        'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' => FalhaAutenticacao(
            'E-mail ou senha incorretos.',
            campo: CampoAuth.senha,
            codigo: codigo,
          ),
        'missing-password' => FalhaAutenticacao(
            'Informe sua senha.',
            campo: CampoAuth.senha,
            codigo: codigo,
          ),
        'email-already-in-use' => FalhaAutenticacao(
            'Este e-mail já está cadastrado. Entre ou recupere sua senha.',
            campo: CampoAuth.email,
            codigo: codigo,
          ),
        'weak-password' || 'password-does-not-meet-requirements' => FalhaAutenticacao(
            'Senha fraca. Use pelo menos 8 caracteres, com letras e números.',
            campo: CampoAuth.senha,
            codigo: codigo,
          ),
        'user-disabled' => FalhaAutenticacao(
            'Esta conta foi desativada. Procure o administrador.',
            codigo: codigo,
          ),
        'too-many-requests' => FalhaAutenticacao(
            'Muitas tentativas seguidas. Aguarde alguns minutos e tente novamente.',
            codigo: codigo,
          ),
        'network-request-failed' => FalhaAutenticacao(
            'Sem conexão com a internet. Verifique sua rede.',
            codigo: codigo,
          ),
        'requires-recent-login' || 'user-token-expired' => FalhaAutenticacao(
            'Por segurança, saia e entre novamente antes de repetir esta ação.',
            codigo: codigo,
          ),
        'no-current-user' || 'user-mismatch' => FalhaAutenticacao(
            'Sua sessão expirou. Entre novamente.',
            codigo: codigo,
          ),
        'operation-not-allowed' => FalhaAutenticacao(
            'Login por e-mail e senha não está ativado no Firebase.',
            codigo: codigo,
          ),
        _ => FalhaAutenticacao(
            'Não foi possível concluir agora. Tente novamente.',
            codigo: codigo,
          ),
      };
}
