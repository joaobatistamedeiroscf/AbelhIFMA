import 'dart:async';

import 'package:flutter/foundation.dart';

import 'mock/mock_data.dart';
import 'models/models.dart';
import 'services/banco_de_dados.dart';
import 'services/memoria/auth_em_memoria.dart';
import 'services/memoria/banco_em_memoria.dart';
import 'services/servico_autenticacao.dart';

/// Coleções gravadas em `usuarios/{uid}/...`.
enum _Colecao { criatorios, colonias, atividades, tarefas, producoes }

/// Estado da aplicação, compartilhado por todas as telas via `AppScope`.
///
/// Não conhece o Firebase diretamente: recebe um [ServicoAutenticacao] e um
/// [BancoDeDados]. Em `main.dart` são usados os do Firebase; nos testes e no
/// [AppStore.demonstracao], as versões em memória.
///
/// Leitura: ao entrar, o store passa a ouvir as coleções do usuário e
/// atualiza as listas a cada mudança (inclusive feitas em outro aparelho).
/// Escrita: os métodos gravam no banco e retornam na hora; a lista local é
/// atualizada pelo próprio banco. Falhas de gravação chegam em [erros].
class AppStore extends ChangeNotifier {
  // Quem chama usa os nomes públicos: AppStore(auth: ..., banco: ...).
  AppStore({
    required this._auth,
    required this._banco,
    DateTime? agora,
    this.modoDemonstracao = false,
  }) : agora = agora ?? DateTime.now() {
    _assinaturaAuth = _auth.alteracoes.listen(
      _aoMudarUsuario,
      onError: (Object _) => _aoMudarUsuario(null),
    );
  }

  /// Sem Firebase: conta de demonstração e dados de exemplo em memória.
  factory AppStore.demonstracao({
    bool logado = false,
    DateTime? agora,
    Duration atraso = const Duration(seconds: 1),
  }) {
    final momento = agora ?? DateTime.now();
    const demo = MockData.usuarioDemo;
    final banco = BancoEmMemoria()..gravar(escritasDeExemplo(demo.id, momento));
    return AppStore(
      auth: AuthEmMemoria(
        contas: {demo.email: (senhaDemo, demo)},
        usuarioInicial: logado ? demo : null,
        atraso: atraso,
      ),
      banco: banco,
      agora: momento,
      modoDemonstracao: true,
    );
  }

  /// Senha da conta de demonstração (somente no modo demonstração).
  static const senhaDemo = 'Abelh@123';

  /// Prefixo dos ids dos dados de exemplo, para poder removê-los depois.
  static const prefixoExemplo = 'exemplo-';

  final ServicoAutenticacao _auth;
  final BancoDeDados _banco;
  final DateTime agora;

  /// Verdadeiro quando roda sem Firebase (mostra a conta de teste no login).
  final bool modoDemonstracao;

  late final StreamSubscription<Usuario?> _assinaturaAuth;
  final _assinaturasDados = <StreamSubscription<List<Documento>>>[];
  final _pendentes = <_Colecao>{};
  final _erros = StreamController<String>.broadcast();
  final _pronto = Completer<void>();

  final _criatorios = <Criatorio>[];
  final _colonias = <Colonia>[];
  final _atividades = <Atividade>[];
  final _tarefas = <Tarefa>[];
  final _producoes = <Producao>[];
  Usuario? _usuario;
  bool _authVerificado = false;
  bool _descartado = false;

  // ───────────────────────── Ciclo de vida ─────────────────────────

  /// Mensagens de erro de gravação/leitura para exibir ao usuário.
  Stream<String> get erros => _erros.stream;

  /// Completa quando o login salvo (se houver) já foi verificado.
  Future<void> get pronto => _pronto.future;

  /// Verdadeiro enquanto verifica o login ou baixa os dados do usuário.
  bool get carregando => !_authVerificado || (_usuario != null && _pendentes.isNotEmpty);

  @override
  void dispose() {
    _descartado = true;
    _assinaturaAuth.cancel();
    _cancelarDados();
    _erros.close();
    super.dispose();
  }

  /// Ignora notificações que chegam depois do descarte.
  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }

  void _erro(String mensagem) {
    if (!_erros.isClosed) _erros.add(mensagem);
  }

  // ───────────────────────── Autenticação ─────────────────────────

  Usuario get usuario => _usuario ?? const Usuario(id: '', nome: 'Visitante', email: '');
  bool get autenticado => _usuario != null;

  /// Lança [FalhaAutenticacao] com a mensagem pronta para exibir.
  Future<void> entrar(String email, String senha) async {
    final usuario = await _auth.entrar(email, senha);
    _aoMudarUsuario(usuario);
  }

  /// Cria a conta, entra e grava o perfil em `usuarios/{uid}`.
  /// Lança [FalhaAutenticacao] (ex.: e-mail já cadastrado).
  Future<void> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final usuario = await _auth.cadastrar(nome: nome, email: email, senha: senha);
    _aoMudarUsuario(usuario);
    _gravar([
      Salvar(
        'usuarios',
        usuario.id,
        {...usuario.toMap(), 'criadoEm': DateTime.now()},
        mesclar: true,
      ),
    ]);
  }

  /// Lança [FalhaAutenticacao] (ex.: e-mail inválido).
  Future<void> recuperarSenha(String email) => _auth.recuperarSenha(email);

  Future<void> sair() async {
    await _auth.sair();
    _aoMudarUsuario(null);
  }

  void _aoMudarUsuario(Usuario? novo) {
    final trocouDeConta = !_authVerificado || novo?.id != _usuario?.id;
    _usuario = novo;
    _authVerificado = true;
    if (!_pronto.isCompleted) _pronto.complete();
    if (trocouDeConta) _ouvirDadosDe(novo);
    notifyListeners();
  }

  // ───────────────────────── Leitura em tempo real ─────────────────────────

  String _caminho(_Colecao colecao) => 'usuarios/${_usuario?.id}/${colecao.name}';

  void _cancelarDados() {
    for (final assinatura in _assinaturasDados) {
      assinatura.cancel();
    }
    _assinaturasDados.clear();
    _pendentes.clear();
  }

  void _ouvirDadosDe(Usuario? usuario) {
    _cancelarDados();
    _criatorios.clear();
    _colonias.clear();
    _atividades.clear();
    _tarefas.clear();
    _producoes.clear();
    if (usuario == null) return;

    _pendentes.addAll(_Colecao.values);
    _ouvir(_Colecao.criatorios, (docs) {
      _substituir(_criatorios, docs.map((d) => Criatorio.fromFirestore(d.id, d.dados)));
      _criatorios.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    });
    _ouvir(_Colecao.colonias, (docs) {
      _substituir(_colonias, docs.map((d) => Colonia.fromFirestore(d.id, d.dados)));
      _colonias.sort((a, b) => a.identificacao.compareTo(b.identificacao));
    });
    _ouvir(_Colecao.atividades, (docs) {
      _substituir(_atividades, docs.map((d) => Atividade.fromFirestore(d.id, d.dados)));
    });
    _ouvir(_Colecao.tarefas, (docs) {
      _substituir(_tarefas, docs.map((d) => Tarefa.fromFirestore(d.id, d.dados)));
    });
    _ouvir(_Colecao.producoes, (docs) {
      _substituir(_producoes, docs.map((d) => Producao.fromFirestore(d.id, d.dados)));
    });
  }

  void _ouvir(_Colecao colecao, void Function(List<Documento>) aplicar) {
    _assinaturasDados.add(
      _banco.observar(_caminho(colecao)).listen(
        (docs) {
          aplicar(docs);
          _pendentes.remove(colecao);
          notifyListeners();
        },
        onError: (Object erro) {
          _pendentes.remove(colecao);
          _erro(_mensagemDeFalha(erro, 'carregar seus dados'));
          notifyListeners();
        },
      ),
    );
  }

  static void _substituir<T>(List<T> lista, Iterable<T> novos) {
    lista
      ..clear()
      ..addAll(novos);
  }

  // ───────────────────────── Escrita ─────────────────────────

  void _gravar(List<Escrita> escritas) {
    if (_usuario == null) {
      _erro('Sua sessão expirou. Entre novamente.');
      return;
    }
    _banco.gravar(escritas).catchError((Object erro) {
      _erro(_mensagemDeFalha(erro, 'salvar'));
    });
  }

  static String _mensagemDeFalha(Object erro, String acao) {
    final texto = erro.toString();
    if (texto.contains('permission-denied')) {
      return 'Sem permissão para $acao. Confira as regras do Firestore.';
    }
    if (texto.contains('unavailable')) {
      return 'Sem conexão. Os dados serão enviados quando a internet voltar.';
    }
    return 'Não foi possível $acao. Tente novamente.';
  }

  String _novoId(_Colecao colecao) => _banco.novoId(_caminho(colecao));

  // ───────────────────────── Criatórios ─────────────────────────

  List<Criatorio> get criatorios => List.unmodifiable(_criatorios);

  List<Criatorio> criatoriosDoTipo(TipoCriatorio? tipo) => tipo == null
      ? criatorios
      : _criatorios.where((c) => c.tipo == tipo).toList();

  Criatorio? criatorio(String? id) => _criatorios.where((c) => c.id == id).firstOrNull;

  Criatorio adicionarCriatorio({
    required TipoCriatorio tipo,
    required String nome,
    required String localizacao,
    required String municipio,
    required String estado,
    String descricao = '',
    String observacoes = '',
  }) {
    final novo = Criatorio(
      id: _novoId(_Colecao.criatorios),
      nome: nome.trim(),
      tipo: tipo,
      localizacao: localizacao.trim(),
      municipio: municipio.trim(),
      estado: estado,
      descricao: descricao.trim(),
      observacoes: observacoes.trim(),
    );
    _gravar([Salvar(_caminho(_Colecao.criatorios), novo.id, novo.toMap())]);
    return novo;
  }

  // ───────────────────────── Colônias ─────────────────────────

  int get totalColonias => _colonias.length;

  List<Colonia> coloniasDo(String criatorioId) =>
      _colonias.where((c) => c.criatorioId == criatorioId).toList();

  Colonia? colonia(String? id) => _colonias.where((c) => c.id == id).firstOrNull;

  /// Sugere a próxima identificação: A-013, M-009...
  String proximaIdentificacao(Criatorio alvo) {
    final total =
        _colonias.where((c) => criatorio(c.criatorioId)?.tipo == alvo.tipo).length + 1;
    return '${alvo.tipo.prefixoColonia}-${total.toString().padLeft(3, '0')}';
  }

  Colonia adicionarColonia({
    required String criatorioId,
    required String identificacao,
    required String especie,
    required String tipoCaixa,
    required String origem,
    required DateTime dataInstalacao,
    required StatusColonia status,
    required String forca,
    required String presencaRainha,
    Map<String, String> detalhes = const {},
  }) {
    final nova = Colonia(
      id: _novoId(_Colecao.colonias),
      criatorioId: criatorioId,
      identificacao: identificacao.trim().toUpperCase(),
      especie: especie,
      tipoCaixa: tipoCaixa,
      origem: origem,
      dataInstalacao: dataInstalacao,
      status: status,
      forca: forca,
      presencaRainha: presencaRainha == 'Sim' ? 'Confirmada' : presencaRainha,
      detalhes: detalhes,
    );
    _gravar([Salvar(_caminho(_Colecao.colonias), nova.id, nova.toMap())]);
    return nova;
  }

  /// Exclui a colônia e todo o histórico dela, numa única operação.
  void excluirColonia(String id) {
    _gravar([
      Excluir(_caminho(_Colecao.colonias), id),
      for (final atividade in _atividades.where((a) => a.coloniaId == id))
        Excluir(_caminho(_Colecao.atividades), atividade.id),
    ]);
  }

  // ───────────────────────── Histórico ─────────────────────────

  List<Atividade> atividadesDa(String coloniaId) =>
      _atividades.where((a) => a.coloniaId == coloniaId).toList()
        ..sort((a, b) => b.data.compareTo(a.data));

  List<Atividade> atividadesDoCriatorio(String criatorioId) {
    final ids = coloniasDo(criatorioId).map((c) => c.id).toSet();
    return _atividades.where((a) => ids.contains(a.coloniaId)).toList()
      ..sort((a, b) => b.data.compareTo(a.data));
  }

  int revisoesDoCriatorio(String criatorioId) => atividadesDoCriatorio(criatorioId)
      .where((a) => a.tipo == TipoAtividade.revisao)
      .length;

  /// Grava a revisão no histórico e atualiza os dados da colônia.
  void registrarRevisao({
    required String coloniaId,
    required DateTime data,
    required String forca,
    required String presencaRainha,
    required Map<String, String> detalhes,
    String observacoes = '',
  }) {
    final colonia = this.colonia(coloniaId);
    if (colonia == null) return;
    final rainha = presencaRainha == 'Sim' ? 'Rainha presente' : 'Rainha ausente';
    final observacao = observacoes.trim();
    final atividade = Atividade(
      id: _novoId(_Colecao.atividades),
      coloniaId: coloniaId,
      tipo: TipoAtividade.revisao,
      titulo: 'Revisão',
      descricao: 'Força ${forca.toLowerCase()} • $rainha'
          '${observacao.isEmpty ? '' : ' • $observacao'}',
      data: data,
    );
    final ultimaRevisao = colonia.ultimaRevisao;
    _gravar([
      Salvar(_caminho(_Colecao.atividades), atividade.id, atividade.toMap()),
      Salvar(
        _caminho(_Colecao.colonias),
        coloniaId,
        {
          'forca': forca,
          'presencaRainha': presencaRainha == 'Sim' ? 'Confirmada' : 'Não observada',
          'detalhes': {...colonia.detalhes, ...detalhes},
          if (ultimaRevisao == null || data.isAfter(ultimaRevisao)) 'ultimaRevisao': data,
        },
        mesclar: true,
      ),
    ]);
  }

  void registrarManejo({
    required String coloniaId,
    required String tipoManejo,
    required DateTime data,
    required String descricao,
  }) {
    final atividade = Atividade(
      id: _novoId(_Colecao.atividades),
      coloniaId: coloniaId,
      tipo: TipoAtividade.manejo,
      titulo: tipoManejo,
      descricao: descricao.trim().isEmpty ? tipoManejo : descricao.trim(),
      data: data,
    );
    _gravar([Salvar(_caminho(_Colecao.atividades), atividade.id, atividade.toMap())]);
  }

  // ───────────────────────── Tarefas ─────────────────────────

  List<Tarefa> get tarefas => List.of(_tarefas)
    ..sort((a, b) {
      if (a.concluida != b.concluida) return a.concluida ? 1 : -1;
      return a.data.compareTo(b.data);
    });

  List<Tarefa> get tarefasPendentes => tarefas.where((t) => !t.concluida).toList();

  /// Tarefas da semana atual (segunda a domingo).
  List<Tarefa> get tarefasDaSemana {
    final inicio = DateTime(agora.year, agora.month, agora.day)
        .subtract(Duration(days: agora.weekday - 1));
    final fim = inicio.add(const Duration(days: 7));
    return _tarefas.where((t) => !t.data.isBefore(inicio) && t.data.isBefore(fim)).toList();
  }

  void adicionarTarefa({
    required String titulo,
    required DateTime data,
    required Prioridade prioridade,
    String descricao = '',
    String? criatorioId,
    String? coloniaId,
    bool lembrete = true,
  }) {
    final tarefa = Tarefa(
      id: _novoId(_Colecao.tarefas),
      titulo: titulo.trim(),
      descricao: descricao.trim(),
      criatorioId: criatorioId,
      coloniaId: coloniaId,
      data: data,
      prioridade: prioridade,
      lembrete: lembrete,
    );
    _gravar([Salvar(_caminho(_Colecao.tarefas), tarefa.id, tarefa.toMap())]);
  }

  void alternarTarefa(String id) {
    final tarefa = _tarefas.where((t) => t.id == id).firstOrNull;
    if (tarefa == null) return;
    _gravar([
      Salvar(_caminho(_Colecao.tarefas), id, {'concluida': !tarefa.concluida}, mesclar: true),
    ]);
  }

  // ───────────────────────── Produção ─────────────────────────

  List<Producao> producoesDoTipo(TipoCriatorio? tipo) => _producoes
      .where((p) => tipo == null || criatorio(p.criatorioId)?.tipo == tipo)
      .toList()
    ..sort((a, b) => b.data.compareTo(a.data));

  double producaoTotal({TipoCriatorio? tipo, String? criatorioId}) => _producoes
      .where((p) => criatorioId == null || p.criatorioId == criatorioId)
      .where((p) => tipo == null || criatorio(p.criatorioId)?.tipo == tipo)
      .fold(0, (soma, p) => soma + p.quantidadeBase);

  double producaoNoMes(DateTime mes, {TipoCriatorio? tipo, String? criatorioId}) =>
      _producoes
          .where((p) => p.data.year == mes.year && p.data.month == mes.month)
          .where((p) => criatorioId == null || p.criatorioId == criatorioId)
          .where((p) => tipo == null || criatorio(p.criatorioId)?.tipo == tipo)
          .fold(0, (soma, p) => soma + p.quantidadeBase);

  /// Variação percentual em relação ao mês anterior (null sem base de comparação).
  double? variacaoMensal({TipoCriatorio? tipo, String? criatorioId}) {
    final atual = producaoNoMes(agora, tipo: tipo, criatorioId: criatorioId);
    final anterior = producaoNoMes(
      DateTime(agora.year, agora.month - 1),
      tipo: tipo,
      criatorioId: criatorioId,
    );
    if (anterior == 0) return null;
    return (atual - anterior) / anterior * 100;
  }

  void adicionarProducao({
    required String criatorioId,
    required String produto,
    required double quantidade,
    required String unidade,
    required DateTime data,
    String? coloniaId,
    String observacoes = '',
  }) {
    final producao = Producao(
      id: _novoId(_Colecao.producoes),
      criatorioId: criatorioId,
      coloniaId: coloniaId,
      produto: produto,
      quantidade: quantidade,
      unidade: unidade,
      data: data,
      observacoes: observacoes.trim(),
    );
    _gravar([Salvar(_caminho(_Colecao.producoes), producao.id, producao.toMap())]);
  }

  // ───────────────────────── Dados de exemplo ─────────────────────────

  /// Conta sem nenhum registro (o Início oferece carregar os dados de exemplo).
  bool get contaVazia => _criatorios.isEmpty && _tarefas.isEmpty && _producoes.isEmpty;

  bool get possuiDadosDeExemplo =>
      _criatorios.any((c) => c.id.startsWith(prefixoExemplo)) ||
      _tarefas.any((t) => t.id.startsWith(prefixoExemplo));

  /// Grava na conta atual os criatórios, colônias, tarefas e produções do
  /// protótipo. Pode ser repetido: os mesmos documentos são sobrescritos.
  void carregarDadosDeExemplo() {
    final uid = _usuario?.id;
    if (uid == null) {
      _erro('Entre na sua conta para carregar os dados.');
      return;
    }
    _gravar(escritasDeExemplo(uid, agora));
  }

  /// Remove apenas os registros criados por [carregarDadosDeExemplo].
  void removerDadosDeExemplo() {
    bool exemplo(String id) => id.startsWith(prefixoExemplo);
    _gravar([
      for (final c in _criatorios.where((c) => exemplo(c.id)))
        Excluir(_caminho(_Colecao.criatorios), c.id),
      for (final c in _colonias.where((c) => exemplo(c.id)))
        Excluir(_caminho(_Colecao.colonias), c.id),
      for (final a in _atividades.where((a) => exemplo(a.id)))
        Excluir(_caminho(_Colecao.atividades), a.id),
      for (final t in _tarefas.where((t) => exemplo(t.id)))
        Excluir(_caminho(_Colecao.tarefas), t.id),
      for (final p in _producoes.where((p) => exemplo(p.id)))
        Excluir(_caminho(_Colecao.producoes), p.id),
    ]);
  }

  /// Escritas com os dados do protótipo para a conta [uid].
  static List<Escrita> escritasDeExemplo(String uid, DateTime agora) {
    final mock = MockData(agora);
    String id(String original) => '$prefixoExemplo$original';
    String colecao(_Colecao c) => 'usuarios/$uid/${c.name}';

    // Os vínculos (criatorioId/coloniaId) também recebem o prefixo.
    Map<String, dynamic> vincular(Map<String, dynamic> dados) => {
          ...dados,
          for (final campo in const ['criatorioId', 'coloniaId'])
            if (dados[campo] is String) campo: id(dados[campo] as String),
        };

    return [
      for (final c in mock.criatorios)
        Salvar(colecao(_Colecao.criatorios), id(c.id), c.toMap()),
      for (final c in mock.colonias)
        Salvar(colecao(_Colecao.colonias), id(c.id), vincular(c.toMap())),
      for (final a in mock.atividades)
        Salvar(colecao(_Colecao.atividades), id(a.id), vincular(a.toMap())),
      for (final t in mock.tarefas)
        Salvar(colecao(_Colecao.tarefas), id(t.id), vincular(t.toMap())),
      for (final p in mock.producoes)
        Salvar(colecao(_Colecao.producoes), id(p.id), vincular(p.toMap())),
    ];
  }
}
