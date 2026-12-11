import '../servico_lembretes.dart';

/// [ServicoLembretes] em memória: guarda o que seria agendado (testes e
/// modo demonstração, onde não há notificações reais).
class LembretesEmMemoria implements ServicoLembretes {
  /// Lembretes agendados: id da tarefa → data e hora do disparo.
  final agendados = <String, DateTime>{};

  /// Títulos dos lembretes agendados, por id da tarefa.
  final titulos = <String, String>{};

  bool permissaoPedida = false;

  @override
  Future<void> inicializar() async {}

  @override
  Future<bool> pedirPermissao() async {
    permissaoPedida = true;
    return true;
  }

  @override
  Future<void> agendar({
    required String chave,
    required String titulo,
    required String corpo,
    required DateTime quando,
  }) async {
    agendados[chave] = quando;
    titulos[chave] = titulo;
  }

  @override
  Future<void> cancelar(String chave) async {
    agendados.remove(chave);
    titulos.remove(chave);
  }

  @override
  Future<void> cancelarTodos() async {
    agendados.clear();
    titulos.clear();
  }
}
