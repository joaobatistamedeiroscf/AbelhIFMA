import 'serializacao.dart';
import 'tipo_criatorio.dart';

/// Unidade produtiva: um apiário ou um meliponário.
///
/// Firestore: `usuarios/{uid}/criatorios/{id}`
class Criatorio {
  const Criatorio({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.localizacao,
    required this.municipio,
    required this.estado,
    this.descricao = '',
    this.observacoes = '',
  });

  factory Criatorio.fromFirestore(String id, Map<String, dynamic> dados) => Criatorio(
        id: id,
        nome: Ler.texto(dados['nome']),
        tipo: Ler.enumPorNome(TipoCriatorio.values, dados['tipo'], TipoCriatorio.apiario),
        localizacao: Ler.texto(dados['localizacao']),
        municipio: Ler.texto(dados['municipio']),
        estado: Ler.texto(dados['estado']),
        descricao: Ler.texto(dados['descricao']),
        observacoes: Ler.texto(dados['observacoes']),
      );

  final String id;
  final String nome;
  final TipoCriatorio tipo;
  final String localizacao;
  final String municipio;
  final String estado;
  final String descricao;
  final String observacoes;

  /// "São Luís - MA"
  String get cidadeUf => '$municipio - $estado';

  /// Nome sem o prefixo do tipo: "Apiário São José" → "São José".
  String get nomeCurto {
    final prefixo = '${tipo.nome} ';
    return nome.startsWith(prefixo) ? nome.substring(prefixo.length) : nome;
  }

  /// Campos gravados no documento (o id é o próprio id do documento).
  Map<String, dynamic> toMap() => {
        'nome': nome,
        'tipo': tipo.name,
        'localizacao': localizacao,
        'municipio': municipio,
        'estado': estado,
        'descricao': descricao,
        'observacoes': observacoes,
      };
}
