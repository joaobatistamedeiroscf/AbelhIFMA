/// Funções de leitura tolerante para os dados vindos do banco.
///
/// Documentos antigos ou editados à mão no console podem ter campos
/// ausentes ou com outro tipo; estas funções nunca lançam exceção.
/// O serviço do Firestore já converte `Timestamp` em [DateTime] antes
/// de os dados chegarem aqui, então os modelos não dependem do Firebase.
abstract final class Ler {
  static String texto(Object? valor, [String padrao = '']) =>
      valor is String ? valor : (valor?.toString() ?? padrao);

  static String? textoOuNulo(Object? valor) =>
      valor is String && valor.isNotEmpty ? valor : null;

  static bool booleano(Object? valor, [bool padrao = false]) =>
      valor is bool ? valor : padrao;

  static double numero(Object? valor, [double padrao = 0]) => switch (valor) {
        num n => n.toDouble(),
        String s => double.tryParse(s.replaceAll(',', '.')) ?? padrao,
        _ => padrao,
      };

  static DateTime data(Object? valor) => dataOuNula(valor) ?? DateTime.now();

  static DateTime? dataOuNula(Object? valor) => switch (valor) {
        DateTime d => d,
        String s => DateTime.tryParse(s),
        int ms => DateTime.fromMillisecondsSinceEpoch(ms),
        _ => null,
      };

  static T enumPorNome<T extends Enum>(List<T> valores, Object? nome, T padrao) {
    for (final v in valores) {
      if (v.name == nome) return v;
    }
    return padrao;
  }

  static Map<String, String> mapaDeTexto(Object? valor) => valor is Map
      ? {for (final e in valor.entries) e.key.toString(): e.value?.toString() ?? ''}
      : const {};
}
