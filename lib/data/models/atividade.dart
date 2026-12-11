import 'serializacao.dart';

enum TipoAtividade { revisao, manejo }

/// Chaves dos campos de uma revisão gravados em [Atividade.dados].
///
/// As chaves são estáveis (gravadas no banco); os rótulos são os textos
/// exibidos no histórico e nos detalhes da colônia.
abstract final class CampoRevisao {
  static const forca = 'forca';
  static const rainha = 'rainha';
  static const cria = 'cria';
  static const alimento = 'alimento';
  static const estadoColmeia = 'estadoColmeia';
  static const condicaoNinho = 'condicaoNinho';
  static const condicaoEntrada = 'condicaoEntrada';
  static const numero1 = 'numero1';
  static const numero2 = 'numero2';

  /// Rótulos na ordem em que aparecem no histórico. Os números dependem do
  /// tipo de criatório e por isso são resolvidos em [rotuloDe].
  static const ordem = [
    forca, rainha, cria, alimento, estadoColmeia, condicaoNinho, condicaoEntrada,
    numero1, numero2,
  ];

  static String rotuloDe(String chave, {required bool apiario}) => switch (chave) {
        forca => 'Força',
        rainha => 'Presença da rainha',
        cria => 'Situação da cria',
        alimento => 'Disponibilidade de alimento',
        estadoColmeia => 'Estado da colmeia',
        condicaoNinho => 'Condição do ninho',
        condicaoEntrada => 'Condição da entrada',
        numero1 => apiario ? 'Quadros de cria' : 'Discos de cria',
        numero2 => apiario ? 'Quantidade de quadros' : 'Potes de alimento',
        _ => chave,
      };
}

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
    this.responsavel = '',
    this.observacoes = '',
    this.dados = const {},
  });

  factory Atividade.fromFirestore(String id, Map<String, dynamic> dados) => Atividade(
        id: id,
        coloniaId: Ler.texto(dados['coloniaId']),
        tipo: Ler.enumPorNome(TipoAtividade.values, dados['tipo'], TipoAtividade.manejo),
        titulo: Ler.texto(dados['titulo']),
        descricao: Ler.texto(dados['descricao']),
        data: Ler.data(dados['data']),
        responsavel: Ler.texto(dados['responsavel']),
        observacoes: Ler.texto(dados['observacoes']),
        dados: Ler.mapaDeTexto(dados['dados']),
      );

  final String id;
  final String coloniaId;
  final TipoAtividade tipo;

  /// "Revisão", "Alimentação", "Divisão"...
  final String titulo;

  /// Resumo exibido no histórico: "Força forte • Rainha presente",
  /// "2 litros de xarope"...
  final String descricao;
  final DateTime data;

  /// Quem fez a revisão ou o manejo.
  final String responsavel;
  final String observacoes;

  /// Campos da revisão por [CampoRevisao] (vazio nos manejos e nos
  /// registros antigos, que só tinham a [descricao]).
  final Map<String, String> dados;

  String get etiqueta => tipo == TipoAtividade.revisao ? 'Normal' : 'Manejo';

  /// Linhas extras do histórico ("Situação da cria: Normal"...).
  List<String> linhasDetalhe({required bool apiario}) => [
        for (final chave in CampoRevisao.ordem)
          if ((dados[chave] ?? '').isNotEmpty &&
              chave != CampoRevisao.forca &&
              chave != CampoRevisao.rainha)
            '${CampoRevisao.rotuloDe(chave, apiario: apiario)}: ${dados[chave]}',
        if (tipo == TipoAtividade.manejo && observacoes.isNotEmpty &&
            !descricao.contains(observacoes))
          'Observações: $observacoes',
        if (responsavel.isNotEmpty) 'Responsável: $responsavel',
      ];

  Map<String, dynamic> toMap() => {
        'coloniaId': coloniaId,
        'tipo': tipo.name,
        'titulo': titulo,
        'descricao': descricao,
        'data': data,
        'responsavel': responsavel,
        'observacoes': observacoes,
        'dados': dados,
      };
}
