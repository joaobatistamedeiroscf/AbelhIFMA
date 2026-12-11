import 'serializacao.dart';
import 'tipo_criatorio.dart';

/// O que o usuário cria. Esconde da interface o tipo que não se aplica.
enum TipoCriacao {
  apicultura('Apicultura', 'Apenas apiários (abelhas Apis)'),
  meliponicultura('Meliponicultura', 'Apenas meliponários (sem ferrão)'),
  ambos('Ambos', 'Apiários e meliponários');

  const TipoCriacao(this.rotulo, this.descricao);
  final String rotulo;
  final String descricao;

  /// Tipos de criatório exibidos na escolha de tipo e nos filtros.
  List<TipoCriatorio> get tipos => switch (this) {
        TipoCriacao.apicultura => const [TipoCriatorio.apiario],
        TipoCriacao.meliponicultura => const [TipoCriatorio.meliponario],
        TipoCriacao.ambos => TipoCriatorio.values,
      };
}

/// Preferências do usuário.
///
/// Firestore: campo `preferencias` do documento `usuarios/{uid}`.
class Preferencias {
  const Preferencias({
    this.horaLembrete = 8,
    this.minutoLembrete = 0,
    this.unidadeProducao = 'kg',
    this.tipoCriacao = TipoCriacao.ambos,
  });

  factory Preferencias.fromMap(Object? valor) {
    final dados = valor is Map ? valor : const {};
    final hora = Ler.numero(dados['horaLembrete'], 8).toInt();
    final minuto = Ler.numero(dados['minutoLembrete'], 0).toInt();
    final unidade = Ler.texto(dados['unidadeProducao'], 'kg');
    return Preferencias(
      horaLembrete: hora >= 0 && hora < 24 ? hora : 8,
      minutoLembrete: minuto >= 0 && minuto < 60 ? minuto : 0,
      unidadeProducao: unidadesValidas.contains(unidade) ? unidade : 'kg',
      tipoCriacao:
          Ler.enumPorNome(TipoCriacao.values, dados['tipoCriacao'], TipoCriacao.ambos),
    );
  }

  static const unidadesValidas = ['kg', 'g', 'L', 'ml'];

  /// Horário em que os lembretes de tarefa são disparados no dia da tarefa.
  final int horaLembrete;
  final int minutoLembrete;

  /// Unidade sugerida ao registrar produção.
  final String unidadeProducao;
  final TipoCriacao tipoCriacao;

  /// "8:00", "18:30"
  String get horarioFormatado =>
      '$horaLembrete:${minutoLembrete.toString().padLeft(2, '0')}';

  Preferencias copyWith({
    int? horaLembrete,
    int? minutoLembrete,
    String? unidadeProducao,
    TipoCriacao? tipoCriacao,
  }) =>
      Preferencias(
        horaLembrete: horaLembrete ?? this.horaLembrete,
        minutoLembrete: minutoLembrete ?? this.minutoLembrete,
        unidadeProducao: unidadeProducao ?? this.unidadeProducao,
        tipoCriacao: tipoCriacao ?? this.tipoCriacao,
      );

  Map<String, dynamic> toMap() => {
        'horaLembrete': horaLembrete,
        'minutoLembrete': minutoLembrete,
        'unidadeProducao': unidadeProducao,
        'tipoCriacao': tipoCriacao.name,
      };

  @override
  bool operator ==(Object other) =>
      other is Preferencias &&
      other.horaLembrete == horaLembrete &&
      other.minutoLembrete == minutoLembrete &&
      other.unidadeProducao == unidadeProducao &&
      other.tipoCriacao == tipoCriacao;

  @override
  int get hashCode => Object.hash(horaLembrete, minutoLembrete, unidadeProducao, tipoCriacao);
}
