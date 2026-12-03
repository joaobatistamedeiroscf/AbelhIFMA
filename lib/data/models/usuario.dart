import 'serializacao.dart';

/// Usuário autenticado. O [id] é o `uid` do Firebase Auth.
///
/// Firestore: `usuarios/{uid}` (perfil)
class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.papel = 'Gestor rural',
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

  String get primeiroNome {
    final nome = this.nome.trim();
    if (nome.isEmpty) return email.split('@').first;
    return nome.split(' ').first;
  }

  Map<String, dynamic> toMap() => {'nome': nome, 'email': email, 'papel': papel};
}
