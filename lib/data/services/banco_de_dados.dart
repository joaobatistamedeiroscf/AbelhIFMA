/// Contrato do banco de dados usado pelo [AppStore].
///
/// - `FirestoreBancoDeDados`: Cloud Firestore (app real).
/// - `BancoEmMemoria`: listas em memória (testes e modo demonstração).
abstract interface class BancoDeDados {
  /// Gera um id novo para um documento da coleção, sem gravar nada.
  String novoId(String colecao);

  /// Emite a lista completa de documentos sempre que a coleção mudar.
  Stream<List<Documento>> observar(String colecao);

  /// Emite o documento `colecao/id` sempre que ele mudar (null se não existir).
  /// Usado para o perfil (`usuarios/{uid}`), que não é uma subcoleção.
  Stream<Documento?> observarDocumento(String colecao, String id);

  /// Aplica todas as escritas de uma vez (tudo ou nada).
  Future<void> gravar(List<Escrita> escritas);
}

/// Documento lido do banco. As datas já chegam como [DateTime].
class Documento {
  const Documento(this.id, this.dados);

  final String id;
  final Map<String, dynamic> dados;
}

/// Operação de escrita em `colecao/id`.
sealed class Escrita {
  const Escrita(this.colecao, this.id);

  /// Caminho da coleção, ex.: `usuarios/{uid}/criatorios`.
  final String colecao;
  final String id;
}

/// Cria ou substitui o documento.
///
/// Com [mesclar], altera só os campos enviados (no primeiro nível): os demais
/// campos do documento continuam como estão, e cada campo enviado é gravado
/// por inteiro (um mapa como `detalhes` substitui o anterior).
class Salvar extends Escrita {
  const Salvar(super.colecao, super.id, this.dados, {this.mesclar = false});

  final Map<String, dynamic> dados;
  final bool mesclar;
}

class Excluir extends Escrita {
  const Excluir(super.colecao, super.id);
}
