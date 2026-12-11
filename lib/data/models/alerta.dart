/// Motivo de um alerta da central de notificações.
enum TipoAlerta {
  coloniaComProblema,
  coloniaSemRevisao,
  tarefaAtrasada,
  tarefaHoje,
}

/// Alerta calculado a partir dos dados (não é gravado no banco).
class Alerta {
  const Alerta({
    required this.tipo,
    required this.titulo,
    required this.descricao,
    this.coloniaId,
    this.tarefaId,
  });

  final TipoAlerta tipo;
  final String titulo;
  final String descricao;

  /// Colônia a abrir (alertas de colônia).
  final String? coloniaId;

  /// Tarefa a abrir (alertas de tarefa).
  final String? tarefaId;
}
