import 'serializacao.dart';

enum Prioridade {
  baixa('Baixa'),
  media('Média'),
  alta('Alta');

  const Prioridade(this.rotulo);
  final String rotulo;
}

/// Firestore: `usuarios/{uid}/tarefas/{id}`
class Tarefa {
  const Tarefa({
    required this.id,
    required this.titulo,
    required this.data,
    required this.prioridade,
    this.descricao = '',
    this.criatorioId,
    this.coloniaId,
    this.concluida = false,
    this.lembrete = true,
  });

  factory Tarefa.fromFirestore(String id, Map<String, dynamic> dados) => Tarefa(
        id: id,
        titulo: Ler.texto(dados['titulo']),
        descricao: Ler.texto(dados['descricao']),
        criatorioId: Ler.textoOuNulo(dados['criatorioId']),
        coloniaId: Ler.textoOuNulo(dados['coloniaId']),
        data: Ler.data(dados['data']),
        prioridade: Ler.enumPorNome(Prioridade.values, dados['prioridade'], Prioridade.media),
        concluida: Ler.booleano(dados['concluida']),
        lembrete: Ler.booleano(dados['lembrete'], true),
      );

  final String id;
  final String titulo;
  final String descricao;
  final String? criatorioId;
  final String? coloniaId;
  final DateTime data;
  final Prioridade prioridade;
  final bool concluida;
  final bool lembrete;

  Map<String, dynamic> toMap() => {
        'titulo': titulo,
        'descricao': descricao,
        'criatorioId': criatorioId,
        'coloniaId': coloniaId,
        'data': data,
        'prioridade': prioridade.name,
        'concluida': concluida,
        'lembrete': lembrete,
      };

  Tarefa copyWith({bool? concluida}) => Tarefa(
        id: id,
        titulo: titulo,
        descricao: descricao,
        criatorioId: criatorioId,
        coloniaId: coloniaId,
        data: data,
        prioridade: prioridade,
        concluida: concluida ?? this.concluida,
        lembrete: lembrete,
      );
}
