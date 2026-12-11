/// Tipo de criatório. Concentra os textos e opções que mudam entre
/// apiário (abelhas Apis) e meliponário (abelhas sem ferrão), evitando
/// telas duplicadas para cada tipo.
enum TipoCriatorio {
  apiario(
    nome: 'Apiário',
    descricao: 'Criação de abelhas do gênero Apis',
    subtitulo: 'Abelhas do gênero Apis',
    resumo: 'Apiário • Apis',
    sufixo: 'Apis',
    abelhas: 'Abelhas Apis',
    tituloColonia: 'Colônia de Apis',
    tituloDados: 'Dados do apiário',
    tituloRevisao: 'Avaliação de colmeia Apis',
    tituloManejo: 'Manejo para abelhas Apis',
    prefixoColonia: 'A',
    especies: ['Apis mellifera', 'Apis mellifera ligustica', 'Apis mellifera carnica'],
    tiposCaixa: [
      'Langstroth',
      'Langstroth (núcleo)',
      'Schenk',
      'Dadant',
      'Schirmer',
      'Top bar (queniana)',
      'Warré',
      'Rústica (cortiço)',
    ],
    tiposManejo: [
      'Alimentação', 'Inspeção', 'Adição de melgueira', 'Retirada de melgueira',
      'Colheita', 'Troca de rainha', 'Divisão', 'União', 'Controle sanitário', 'Outro',
    ],
  ),
  meliponario(
    nome: 'Meliponário',
    descricao: 'Criação de abelhas sem ferrão',
    subtitulo: 'Abelhas sem ferrão',
    resumo: 'Meliponário • sem ferrão',
    sufixo: 'sem ferrão',
    abelhas: 'Abelhas sem ferrão',
    tituloColonia: 'Colônia de abelhas sem ferrão',
    tituloDados: 'Dados do meliponário',
    tituloRevisao: 'Avaliação de ninho sem ferrão',
    tituloManejo: 'Manejo para abelhas sem ferrão',
    prefixoColonia: 'M',
    especies: ['Jataí', 'Uruçu', 'Mandaçaia', 'Tiúba', 'Manduri'],
    // A caixa INPA é o modelo Portugal-Araújo modificado por Fernando
    // Oliveira e Warwick Kerr: "INPA" e "Fernando Oliveira" são a mesma.
    // "Nordestina" e "Baiana" também são o mesmo modelo horizontal.
    tiposCaixa: [
      'INPA (Fernando Oliveira)',
      'Nordestina (baiana)',
      'PNN (Nogueira-Neto)',
      'Uberlândia',
      'UTOB',
      'Horizontal (cabocla)',
      'Rústica (cortiço)',
    ],
    tiposManejo: [
      'Alimentação', 'Divisão', 'Multiplicação', 'Transferência', 'Troca de caixa',
      'Resgate', 'Formação de colônia', 'Manejo do ninho', 'Colheita',
      'Controle sanitário', 'Outro',
    ],
  );

  const TipoCriatorio({
    required this.nome,
    required this.descricao,
    required this.subtitulo,
    required this.resumo,
    required this.sufixo,
    required this.abelhas,
    required this.tituloColonia,
    required this.tituloDados,
    required this.tituloRevisao,
    required this.tituloManejo,
    required this.prefixoColonia,
    required this.especies,
    required this.tiposCaixa,
    required this.tiposManejo,
  });

  final String nome;
  final String descricao;
  final String subtitulo;
  final String resumo;
  final String sufixo;
  final String abelhas;
  final String tituloColonia;
  final String tituloDados;
  final String tituloRevisao;
  final String tituloManejo;
  final String prefixoColonia;
  final List<String> especies;
  final List<String> tiposCaixa;
  final List<String> tiposManejo;

  String get nomeMaiusculo => nome.toUpperCase();
}

/// Nomes antigos ou alternativos de caixas → nome usado nas listas.
///
/// Usado na leitura das colônias, para registros salvos com nomes antigos
/// ("INPA", "Fernando Oliveira", "Top bar"...) aparecerem com o nome atual
/// sem precisar alterar o banco.
abstract final class NomesDeCaixa {
  static const _apelidos = {
    'inpa': 'INPA (Fernando Oliveira)',
    'fernando oliveira': 'INPA (Fernando Oliveira)',
    'fo': 'INPA (Fernando Oliveira)',
    'portugal-araújo': 'INPA (Fernando Oliveira)',
    'nordestina': 'Nordestina (baiana)',
    'nordestino': 'Nordestina (baiana)',
    'baiana': 'Nordestina (baiana)',
    'baiano': 'Nordestina (baiana)',
    'pnn': 'PNN (Nogueira-Neto)',
    'nogueira-neto': 'PNN (Nogueira-Neto)',
    'top bar': 'Top bar (queniana)',
    'queniana': 'Top bar (queniana)',
    'núcleo': 'Langstroth (núcleo)',
    'cortiço': 'Rústica (cortiço)',
    'rústica': 'Rústica (cortiço)',
    'rustica': 'Rústica (cortiço)',
    'cabocla': 'Horizontal (cabocla)',
  };

  /// Devolve o nome atual da caixa (ou o próprio texto, se já for atual).
  static String normalizar(String nome) => _apelidos[nome.trim().toLowerCase()] ?? nome;
}
