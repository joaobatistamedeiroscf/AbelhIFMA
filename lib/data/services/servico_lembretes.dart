/// Contrato dos lembretes de tarefa (notificações locais do aparelho).
///
/// - `LembretesLocais`: flutter_local_notifications (Android/iOS). Na web e
///   no desktop não agenda nada, sem erro.
/// - `LembretesEmMemoria`: guarda os agendamentos numa lista (testes).
abstract interface class ServicoLembretes {
  /// Prepara o plugin (fuso horário, canal). Pode ser chamado mais de uma vez.
  Future<void> inicializar();

  /// Pede a permissão de notificação (Android 13+ e iOS).
  /// Devolve false se o usuário negar ou se a plataforma não suportar.
  Future<bool> pedirPermissao();

  /// Agenda (ou reagenda) o lembrete da tarefa [chave] para [quando].
  Future<void> agendar({
    required String chave,
    required String titulo,
    required String corpo,
    required DateTime quando,
  });

  /// Cancela o lembrete da tarefa [chave], se existir.
  Future<void> cancelar(String chave);

  /// Cancela todos os lembretes (ao sair da conta).
  Future<void> cancelarTodos();
}

/// Id numérico estável para a notificação a partir do id da tarefa
/// (FNV-1a de 31 bits; `String.hashCode` muda entre execuções).
int idDaNotificacao(String chave) {
  var hash = 0x811c9dc5;
  for (final unidade in chave.codeUnits) {
    hash ^= unidade;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}
