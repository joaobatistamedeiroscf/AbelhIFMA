import 'serializacao.dart';

/// Usuário autenticado. O [id] é o `uid` do Firebase Auth.
///
/// Firestore: `usuarios/{uid}` (perfil). As preferências ficam no mesmo
/// documento, no campo `preferencias` (veja `Preferencias`).
class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.papel = 'Gestor rural',
    this.emailVerificado = true,
  });

  factory Usuario.fromFirestore(String id, Map<String, dynamic> dados) => Usuario(
        id: id,
        nome: Ler.texto(dados['nome']),
        email: Ler.texto(dados['email']),
        papel: Ler.texto(dados['papel'], 'Gestor rural'),
      );

  final String id;
  final String nome;
  final String email;
  final String papel;

  /// Vem do Firebase Auth (não é gravado no Firestore).
  final bool emailVerificado;

  String get primeiroNome {
    final nome = this.nome.trim();
    if (nome.isEmpty) return email.split('@').first;
    return nome.split(' ').first;
  }

  Usuario copyWith({String? nome, String? papel, bool? emailVerificado}) => Usuario(
        id: id,
        nome: nome ?? this.nome,
        email: email,
        papel: papel ?? this.papel,
        emailVerificado: emailVerificado ?? this.emailVerificado,
      );

  Map<String, dynamic> toMap() => {'nome': nome, 'email': email, 'papel': papel};
}
