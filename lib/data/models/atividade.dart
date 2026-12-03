import 'serializacao.dart';

enum TipoAtividade { revisao, manejo }

/// Registro do histórico de uma colônia (revisão ou manejo).
///
/// Firestore: `usuarios/{uid}/atividades/{id}` (com o campo `coloniaId`).
class Atividade {
  const Atividade({
    required this.id,
    required this.coloniaId,
    required this.tipo,
    required this.titulo,
    required this.descricao,
    required this.data,
  });

  factory Atividade.fromFirestore(String id, Map<String, dynamic> dados) => Atividade(
        id: id,
        coloniaId: Ler.texto(dados['coloniaId']),
        tipo: Ler.enumPorNome(TipoAtividade.values, dados['tipo'], TipoAtividade.manejo),
        titulo: Ler.texto(dados['titulo']),
        descricao: Ler.texto(dados['descricao']),
        data: Ler.data(dados['data']),
      );

  final String id;
  final String coloniaId;
  final TipoAtividade tipo;

  /// "Revisão", "Alimentação", "Divisão"...
  final String titulo;

  /// "Força forte • Rainha presente", "2 litros de xarope"...
  final String descricao;
  final DateTime data;

  String get etiqueta => tipo == TipoAtividade.revisao ? 'Normal' : 'Manejo';

  Map<String, dynamic> toMap() => {
        'coloniaId': coloniaId,
        'tipo': tipo.name,
        'titulo': titulo,
        'descricao': descricao,
        'data': data,
      };
}
