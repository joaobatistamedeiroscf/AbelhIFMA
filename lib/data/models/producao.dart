import 'serializacao.dart';

/// Registro de colheita (mel, própolis, pólen...).
///
/// Firestore: `usuarios/{uid}/producoes/{id}`
class Producao {
  const Producao({
    required this.id,
    required this.criatorioId,
    required this.produto,
    required this.quantidade,
    required this.unidade,
    required this.data,
    this.coloniaId,
    this.observacoes = '',
  });

  factory Producao.fromFirestore(String id, Map<String, dynamic> dados) => Producao(
        id: id,
        criatorioId: Ler.texto(dados['criatorioId']),
        coloniaId: Ler.textoOuNulo(dados['coloniaId']),
        produto: Ler.texto(dados['produto'], 'Mel'),
        quantidade: Ler.numero(dados['quantidade']),
        unidade: Ler.texto(dados['unidade'], 'kg'),
        data: Ler.data(dados['data']),
        observacoes: Ler.texto(dados['observacoes']),
      );

  static const produtos = ['Mel', 'Própolis', 'Pólen', 'Cera', 'Geleia real'];
  static const unidades = ['kg', 'g', 'L', 'ml'];

  final String id;
  final String criatorioId;
  final String? coloniaId;
  final String produto;
  final double quantidade;
  final String unidade;
  final DateTime data;
  final String observacoes;

  /// Quantidade convertida para kg (massa) ou L (volume), usada nos totais.
  double get quantidadeBase => switch (unidade) {
        'g' || 'ml' => quantidade / 1000,
        _ => quantidade,
      };

  /// Unidade dos totais: "kg" para kg/g e "L" para L/ml.
  /// Massa e volume nunca são somados entre si.
  String get unidadeBase => unidadeBaseDe(unidade);

  static String unidadeBaseDe(String unidade) => switch (unidade) {
        'L' || 'ml' => 'L',
        _ => 'kg',
      };

  Map<String, dynamic> toMap() => {
        'criatorioId': criatorioId,
        'coloniaId': coloniaId,
        'produto': produto,
        'quantidade': quantidade,
        'unidade': unidade,
        'data': data,
        'observacoes': observacoes,
      };
}
