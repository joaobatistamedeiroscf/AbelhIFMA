import 'serializacao.dart';
import 'tipo_criatorio.dart';

enum StatusColonia {
  ativa('Ativa'),
  atencao('Atenção'),
  problema('Problema'),
  inativa('Inativa');

  const StatusColonia(this.rotulo);
  final String rotulo;
}

/// Colônia (colmeia ou ninho) pertencente a um criatório.
///
/// Firestore: `usuarios/{uid}/colonias/{id}` (com o campo `criatorioId`).
class Colonia {
  const Colonia({
    required this.id,
    required this.criatorioId,
    required this.identificacao,
    required this.especie,
    required this.tipoCaixa,
    required this.origem,
    required this.dataInstalacao,
    required this.status,
    required this.forca,
    required this.presencaRainha,
    this.detalhes = const {},
    this.ultimaRevisao,
  });

  factory Colonia.fromFirestore(String id, Map<String, dynamic> dados) => Colonia(
        id: id,
        criatorioId: Ler.texto(dados['criatorioId']),
        identificacao: Ler.texto(dados['identificacao']),
        especie: Ler.texto(dados['especie']),
        tipoCaixa: NomesDeCaixa.normalizar(Ler.texto(dados['tipoCaixa'])),
        origem: Ler.texto(dados['origem']),
        dataInstalacao: Ler.data(dados['dataInstalacao']),
        status: Ler.enumPorNome(StatusColonia.values, dados['status'], StatusColonia.ativa),
        forca: Ler.texto(dados['forca']),
        presencaRainha: Ler.texto(dados['presencaRainha']),
        detalhes: Ler.mapaDeTexto(dados['detalhes']),
        ultimaRevisao: Ler.dataOuNula(dados['ultimaRevisao']),
      );

  final String id;
  final String criatorioId;
  final String identificacao;
  final String especie;
  final String tipoCaixa;
  final String origem;
  final DateTime dataInstalacao;
  final StatusColonia status;
  final String forca;
  final String presencaRainha;

  /// Campos específicos do tipo (quadros de cria, discos de cria, potes...).
  final Map<String, String> detalhes;
  final DateTime? ultimaRevisao;

  /// "Confirmada" (revisão/cadastro antigo) ou "Sim" contam como presente.
  bool get rainhaPresente => presencaRainha == 'Confirmada' || presencaRainha == 'Sim';

  Map<String, dynamic> toMap() => {
        'criatorioId': criatorioId,
        'identificacao': identificacao,
        'especie': especie,
        'tipoCaixa': tipoCaixa,
        'origem': origem,
        'dataInstalacao': dataInstalacao,
        'status': status.name,
        'forca': forca,
        'presencaRainha': presencaRainha,
        'detalhes': detalhes,
        'ultimaRevisao': ultimaRevisao,
      };

  Colonia copyWith({
    StatusColonia? status,
    String? forca,
    String? presencaRainha,
    Map<String, String>? detalhes,
    DateTime? ultimaRevisao,
  }) =>
      Colonia(
        id: id,
        criatorioId: criatorioId,
        identificacao: identificacao,
        especie: especie,
        tipoCaixa: tipoCaixa,
        origem: origem,
        dataInstalacao: dataInstalacao,
        status: status ?? this.status,
        forca: forca ?? this.forca,
        presencaRainha: presencaRainha ?? this.presencaRainha,
        detalhes: detalhes ?? this.detalhes,
        ultimaRevisao: ultimaRevisao ?? this.ultimaRevisao,
      );
}
