import 'dart:async';

import 'package:flutter/foundation.dart';

import 'mock/mock_data.dart';
import 'models/models.dart';
import 'services/banco_de_dados.dart';
import 'services/memoria/auth_em_memoria.dart';
import 'services/memoria/banco_em_memoria.dart';
import 'services/memoria/lembretes_em_memoria.dart';
import 'services/servico_autenticacao.dart';
import 'services/servico_lembretes.dart';

/// Coleções gravadas em `usuarios/{uid}/...`.
enum _Colecao { criatorios, colonias, atividades, tarefas, producoes }

/// Estado da aplicação, compartilhado por todas as telas via `AppScope`.
///
/// Não conhece o Firebase diretamente: recebe um [ServicoAutenticacao], um
/// [BancoDeDados] e um [ServicoLembretes]. Em `main.dart` são usados os do
/// Firebase e as notificações do aparelho; nos testes e no
/// [AppStore.demonstracao], as versões em memória.
///
/// Leitura: ao entrar, o store passa a ouvir as coleções do usuário e o
/// perfil (`usuarios/{uid}`), e atualiza as listas a cada mudança
/// (inclusive feitas em outro aparelho).
/// Escrita: os métodos gravam no banco e retornam na hora; a lista local é
/// atualizada pelo próprio banco. Falhas de gravação chegam em [erros].
/// Operações com mais de um documento são gravadas num único lote.
class AppStore extends ChangeNotifier {
  // Quem chama usa os nomes públicos: AppStore(auth: ..., banco: ...).
  AppStore({
    required this._auth,
    required this._banco,
    ServicoLembretes? lembretes,
    DateTime? agora,
    this.modoDemonstracao = false,
  })  : _lembretes = lembretes ?? LembretesEmMemoria(),
        agora = agora ?? DateTime.now() {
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
    BancoEmMemoria? banco,
    AuthEmMemoria? auth,
    ServicoLembretes? lembretes,
  }) {
    final momento = agora ?? DateTime.now();
    const demo = MockData.usuarioDemo;
    final bancoDemo = banco ?? BancoEmMemoria();
    bancoDemo.gravar(escritasDeExemplo(demo.id, momento));
    return AppStore(
      auth: auth ??
          AuthEmMemoria(
            contas: {demo.email: (senhaDemo, demo)},
            usuarioInicial: logado ? demo : null,
            atraso: atraso,
          ),
      banco: bancoDemo,
      lembretes: lembretes,
      agora: momento,
      modoDemonstracao: true,
    );
  }

  /// Senha da conta de demonstração (somente no modo demonstração).
  static const senhaDemo = 'Abelh@123';

  /// Prefixo dos ids dos dados de exemplo, para poder removê-los depois.
  static const prefixoExemplo = 'exemplo-';

  /// Coleção dos perfis (`usuarios/{uid}`).
  static const colecaoUsuarios = 'usuarios';

  /// Dias sem revisão a partir dos quais a colônia gera um alerta.
  static const diasSemRevisaoParaAlerta = 30;

  final ServicoAutenticacao _auth;
  final BancoDeDados _banco;
  final ServicoLembretes _lembretes;
  final DateTime agora;

  /// Verdadeiro quando roda sem Firebase (mostra a conta de teste no login).
  final bool modoDemonstracao;

  late final StreamSubscription<Usuario?> _assinaturaAuth;
  final _assinaturasDados = <StreamSubscription<List<Documento>>>[];
  StreamSubscription<Documento?>? _assinaturaPerfil;
  final _pendentes = <_Colecao>{};
  final _erros = StreamController<String>.broadcast();
  final _pronto = Completer<void>();

  final _criatorios = <Criatorio>[];
  final _colonias = <Colonia>[];
  final _atividades = <Atividade>[];
  final _tarefas = <Tarefa>[];
  final _producoes = <Producao>[];
  Usuario? _usuario;
  String _nomePerfil = '';
  String? _papelPerfil;
  Preferencias _preferencias = const Preferencias();
  bool _authVerificado = false;
  bool _descartado = false;
  bool _permissaoPedida = false;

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

  // ───────────────────────── Autenticação e conta ─────────────────────────

  Usuario get usuario {
    final atual = _usuario;
    if (atual == null) return const Usuario(id: '', nome: 'Visitante', email: '');
    // O nome do Firebase Auth tem prioridade; o do perfil cobre contas
    // antigas sem displayName.
    return atual.copyWith(
      nome: atual.nome.trim().isEmpty && _nomePerfil.isNotEmpty ? _nomePerfil : null,
      papel: _papelPerfil,
    );
  }

  bool get autenticado => _usuario != null;

  /// Lança [FalhaAutenticacao] com a mensagem pronta para exibir.
  Future<void> entrar(String email, String senha) async {
    final usuario = await _auth.entrar(email, senha);
    _aoMudarUsuario(usuario);
  }

  /// Cria a conta, entra, envia o e-mail de verificação e grava o perfil
  /// em `usuarios/{uid}`. Lança [FalhaAutenticacao] (ex.: e-mail já cadastrado).
  Future<void> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final usuario = await _auth.cadastrar(nome: nome, email: email, senha: senha);
    _aoMudarUsuario(usuario);
    _gravar([
      Salvar(
        colecaoUsuarios,
        usuario.id,
        {...usuario.toMap(), 'criadoEm': DateTime.now()},
        mesclar: true,
      ),
    ]);
  }

  /// Lança [FalhaAutenticacao] (ex.: e-mail inválido).
  Future<void> recuperarSenha(String email) => _auth.recuperarSenha(email);

  Future<void> sair() async {
    _semEsperar(_lembretes.cancelarTodos());
    await _auth.sair();
    _aoMudarUsuario(null);
  }

  /// Altera o nome no Firebase Auth e em `usuarios/{uid}`.
  /// Lança [FalhaAutenticacao] se não for possível.
  Future<void> atualizarNome(String nome) async {
    final limpo = nome.trim();
    final atualizado = await _auth.atualizarNome(limpo);
    final uid = _usuario?.id;
    if (uid == null || atualizado.id != uid) return;
    _usuario = atualizado;
    _nomePerfil = limpo;
    _gravar([Salvar(colecaoUsuarios, uid, {'nome': limpo}, mesclar: true)]);
    notifyListeners();
  }

  /// Reautentica com a senha atual e troca a senha.
  /// Lança [FalhaAutenticacao] (senha atual incorreta, senha fraca...).
  Future<void> alterarSenha({required String senhaAtual, required String novaSenha}) =>
      _auth.alterarSenha(senhaAtual: senhaAtual, novaSenha: novaSenha);

  /// Reenvia o e-mail de verificação. Lança [FalhaAutenticacao].
  Future<void> reenviarVerificacao() => _auth.enviarVerificacaoEmail();

  /// Consulta o servidor para saber se o e-mail já foi verificado.
  Future<bool> atualizarVerificacao() async {
    final atualizado = await _auth.recarregar();
    if (atualizado != null && atualizado.id == _usuario?.id) {
      _usuario = atualizado;
      notifyListeners();
    }
    return usuario.emailVerificado;
  }

  /// Exclui a conta: confirma a senha, apaga todos os dados do usuário no
  /// banco (em lote, incluindo `usuarios/{uid}`) e por fim a conta do Auth.
  /// Lança [FalhaAutenticacao] com a mensagem pronta para exibir.
  Future<void> excluirConta(String senhaAtual) async {
    final uid = _usuario?.id;
    if (uid == null) {
      throw const FalhaAutenticacao('Sua sessão expirou. Entre novamente.');
    }
    await _auth.reautenticar(senhaAtual);
    final escritas = <Escrita>[
      for (final c in _criatorios) Excluir(_caminho(_Colecao.criatorios), c.id),
      for (final c in _colonias) Excluir(_caminho(_Colecao.colonias), c.id),
      for (final a in _atividades) Excluir(_caminho(_Colecao.atividades), a.id),
      for (final t in _tarefas) Excluir(_caminho(_Colecao.tarefas), t.id),
      for (final p in _producoes) Excluir(_caminho(_Colecao.producoes), p.id),
      Excluir(colecaoUsuarios, uid),
    ];
    try {
      await _banco.gravar(escritas);
    } catch (erro) {
      throw FalhaAutenticacao(_mensagemDeFalha(erro, 'apagar seus dados'));
    }
    _semEsperar(_lembretes.cancelarTodos());
    await _auth.excluirConta();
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

  // ───────────────────────── Preferências ─────────────────────────

  Preferencias get preferencias => _preferencias;

  /// Tipos de criatório exibidos conforme o tipo de criação escolhido.
  List<TipoCriatorio> get tiposVisiveis => _preferencias.tipoCriacao.tipos;

  /// Grava as preferências em `usuarios/{uid}` e reagenda os lembretes.
  void salvarPreferencias(Preferencias novas) {
    final uid = _usuario?.id;
    if (uid == null) {
      _erro('Sua sessão expirou. Entre novamente.');
      return;
    }
    final mudouHorario = novas.horaLembrete != _preferencias.horaLembrete ||
        novas.minutoLembrete != _preferencias.minutoLembrete;
    _preferencias = novas;
    notifyListeners();
    _gravar([
      Salvar(colecaoUsuarios, uid, {'preferencias': novas.toMap()}, mesclar: true),
    ]);
    if (mudouHorario) _semEsperar(_sincronizarLembretes());
  }

  // ───────────────────────── Leitura em tempo real ─────────────────────────

  String _caminho(_Colecao colecao) => 'usuarios/${_usuario?.id}/${colecao.name}';

  void _cancelarDados() {
    for (final assinatura in _assinaturasDados) {
      assinatura.cancel();
    }
    _assinaturasDados.clear();
    _assinaturaPerfil?.cancel();
    _assinaturaPerfil = null;
    _pendentes.clear();
  }

  void _ouvirDadosDe(Usuario? usuario) {
    _cancelarDados();
    _criatorios.clear();
    _colonias.clear();
    _atividades.clear();
    _tarefas.clear();
    _producoes.clear();
    _nomePerfil = '';
    _papelPerfil = null;
    _preferencias = const Preferencias();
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
      // Mantém os lembretes do aparelho iguais às tarefas (inclusive as
      // alteradas em outro aparelho).
      _semEsperar(_sincronizarLembretes());
    });
    _ouvir(_Colecao.producoes, (docs) {
      _substituir(_producoes, docs.map((d) => Producao.fromFirestore(d.id, d.dados)));
    });

    _assinaturaPerfil = _banco.observarDocumento(colecaoUsuarios, usuario.id).listen(
      (doc) {
        final dados = doc?.dados ?? const <String, dynamic>{};
        final anteriores = _preferencias;
        _nomePerfil = Ler.texto(dados['nome']).trim();
        _papelPerfil = Ler.textoOuNulo(dados['papel']);
        _preferencias = Preferencias.fromMap(dados['preferencias']);
        if (anteriores.horaLembrete != _preferencias.horaLembrete ||
            anteriores.minutoLembrete != _preferencias.minutoLembrete) {
          _semEsperar(_sincronizarLembretes());
        }
        notifyListeners();
      },
      onError: (Object _) {},
    );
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
    if (escritas.isEmpty) return;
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

  /// Executa sem esperar, registrando a falha no console.
  static void _semEsperar(Future<void> tarefa) {
    tarefa.catchError((Object erro) => debugPrint('AppStore: $erro'));
  }

  static DateTime _dia(DateTime data) => DateTime(data.year, data.month, data.day);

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

  /// Altera todos os campos do criatório (o id continua o mesmo).
  void editarCriatorio({
    required String id,
    required TipoCriatorio tipo,
    required String nome,
    required String localizacao,
    required String municipio,
    required String estado,
    String descricao = '',
    String observacoes = '',
  }) {
    if (criatorio(id) == null) return;
    final editado = Criatorio(
      id: id,
      nome: nome.trim(),
      tipo: tipo,
      localizacao: localizacao.trim(),
      municipio: municipio.trim(),
      estado: estado,
      descricao: descricao.trim(),
      observacoes: observacoes.trim(),
    );
    _gravar([Salvar(_caminho(_Colecao.criatorios), id, editado.toMap(), mesclar: true)]);
  }

  /// Exclui o criatório em cascata, num único lote: as colônias dele, o
  /// histórico dessas colônias, as produções e as tarefas ligadas a ele.
  void excluirCriatorio(String id) {
    final idsColonias = coloniasDo(id).map((c) => c.id).toSet();
    final tarefas = _tarefas
        .where((t) => t.criatorioId == id || idsColonias.contains(t.coloniaId))
        .toList();
    _gravar([
      Excluir(_caminho(_Colecao.criatorios), id),
      for (final colonia in idsColonias) Excluir(_caminho(_Colecao.colonias), colonia),
      for (final a in _atividades.where((a) => idsColonias.contains(a.coloniaId)))
        Excluir(_caminho(_Colecao.atividades), a.id),
      for (final p in _producoes.where(
        (p) => p.criatorioId == id || idsColonias.contains(p.coloniaId),
      ))
        Excluir(_caminho(_Colecao.producoes), p.id),
      for (final t in tarefas) Excluir(_caminho(_Colecao.tarefas), t.id),
    ]);
    for (final t in tarefas) {
      _semEsperar(_lembretes.cancelar(t.id));
    }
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

  static String _rainhaParaGravar(String presencaRainha) =>
      presencaRainha == 'Sim' ? 'Confirmada' : presencaRainha;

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
      presencaRainha: _rainhaParaGravar(presencaRainha),
      detalhes: detalhes,
    );
    _gravar([Salvar(_caminho(_Colecao.colonias), nova.id, nova.toMap())]);
    return nova;
  }

  /// Altera os dados da colônia. [detalhes] substitui o mapa inteiro (a tela
  /// mantém as chaves que não edita, como as vindas das revisões).
  void editarColonia({
    required String id,
    required String identificacao,
    required String especie,
    required String tipoCaixa,
    required String origem,
    required DateTime dataInstalacao,
    required StatusColonia status,
    required String forca,
    required String presencaRainha,
    required Map<String, String> detalhes,
  }) {
    final atual = colonia(id);
    if (atual == null) return;
    _gravar([
      Salvar(
        _caminho(_Colecao.colonias),
        id,
        {
          'identificacao': identificacao.trim().toUpperCase(),
          'especie': especie,
          'tipoCaixa': tipoCaixa,
          'origem': origem,
          'dataInstalacao': dataInstalacao,
          'status': status.name,
          'forca': forca,
          'presencaRainha': _rainhaParaGravar(presencaRainha),
          'detalhes': detalhes,
        },
        mesclar: true,
      ),
    ]);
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

  Atividade? atividade(String? id) => _atividades.where((a) => a.id == id).firstOrNull;

  List<Atividade> atividadesDoCriatorio(String criatorioId) {
    final ids = coloniasDo(criatorioId).map((c) => c.id).toSet();
    return _atividades.where((a) => ids.contains(a.coloniaId)).toList()
      ..sort((a, b) => b.data.compareTo(a.data));
  }

  int revisoesDoCriatorio(String criatorioId) => atividadesDoCriatorio(criatorioId)
      .where((a) => a.tipo == TipoAtividade.revisao)
      .length;

  /// Nomes sugeridos no campo "Responsável": o usuário logado, quem já fez
  /// revisões ou manejos e a equipe. A tela permite digitar outro nome.
  List<String> get responsaveisSugeridos {
    final nomes = <String>{};
    final proprio = usuario.nome.trim();
    if (proprio.isNotEmpty) nomes.add(proprio);
    final porData = List.of(_atividades)..sort((a, b) => b.data.compareTo(a.data));
    for (final a in porData) {
      final nome = a.responsavel.trim();
      if (nome.isNotEmpty) nomes.add(nome);
    }
    nomes.add('Equipe IFMA');
    return nomes.toList();
  }

  /// Status da colônia depois de uma revisão com estes [campos]
  /// (chaves de [CampoRevisao]).
  ///
  /// Força "Fraca", rainha "Não", cria "Sem cria" ou alimento "Baixa"
  /// deixam a colônia em Atenção. Sem nenhum desses problemas ela volta a
  /// ficar Ativa. Uma colônia Inativa continua Inativa.
  static StatusColonia statusAposRevisao(StatusColonia atual, Map<String, String> campos) {
    if (atual == StatusColonia.inativa) return atual;
    final problema = campos[CampoRevisao.forca] == 'Fraca' ||
        campos[CampoRevisao.rainha] == 'Não' ||
        campos[CampoRevisao.cria] == 'Sem cria' ||
        campos[CampoRevisao.alimento] == 'Baixa';
    return problema ? StatusColonia.atencao : StatusColonia.ativa;
  }

  Atividade _montarRevisao({
    required String id,
    required String coloniaId,
    required DateTime data,
    required Map<String, String> campos,
    required String responsavel,
    required String observacoes,
  }) {
    final forca = campos[CampoRevisao.forca] ?? '';
    final rainha =
        campos[CampoRevisao.rainha] == 'Sim' ? 'Rainha presente' : 'Rainha ausente';
    final observacao = observacoes.trim();
    return Atividade(
      id: id,
      coloniaId: coloniaId,
      tipo: TipoAtividade.revisao,
      titulo: 'Revisão',
      descricao: 'Força ${forca.toLowerCase()} • $rainha'
          '${observacao.isEmpty ? '' : ' • $observacao'}',
      data: data,
      responsavel: responsavel.trim(),
      observacoes: observacao,
      dados: {
        for (final e in campos.entries)
          if (e.value.trim().isNotEmpty) e.key: e.value.trim(),
      },
    );
  }

  /// Campos da colônia atualizados pela revisão mais recente dela.
  Map<String, dynamic> _coloniaAposRevisao(Colonia colonia, Atividade revisao) {
    final apiario = criatorio(colonia.criatorioId)?.tipo != TipoCriatorio.meliponario;
    final campos = revisao.dados;
    return {
      'forca': campos[CampoRevisao.forca] ?? colonia.forca,
      'presencaRainha':
          campos[CampoRevisao.rainha] == 'Sim' ? 'Confirmada' : 'Não observada',
      'status': statusAposRevisao(colonia.status, campos).name,
      'detalhes': {
        ...colonia.detalhes,
        for (final e in campos.entries)
          if (e.key != CampoRevisao.forca && e.key != CampoRevisao.rainha)
            CampoRevisao.rotuloDe(e.key, apiario: apiario): e.value,
        if (revisao.responsavel.isNotEmpty) 'Responsável (última revisão)': revisao.responsavel,
      },
      'ultimaRevisao': revisao.data,
    };
  }

  /// Revisão mais recente da colônia, considerando [substituta] no lugar
  /// do registro de mesmo id e ignorando [ignorar].
  Atividade? _revisaoMaisRecente(String coloniaId, {Atividade? substituta, String? ignorar}) {
    Atividade? maisRecente;
    final revisoes = [
      for (final a in _atividades)
        if (a.coloniaId == coloniaId &&
            a.tipo == TipoAtividade.revisao &&
            a.id != ignorar &&
            a.id != substituta?.id)
          a,
      ?substituta,
    ];
    for (final r in revisoes) {
      if (maisRecente == null || !_dia(r.data).isBefore(_dia(maisRecente.data))) {
        maisRecente = r;
      }
    }
    return maisRecente;
  }

  /// Grava a revisão completa no histórico e, se ela for a mais recente,
  /// atualiza a colônia (força, rainha, status, detalhes e última revisão).
  ///
  /// [campos] usa as chaves de [CampoRevisao].
  void registrarRevisao({
    required String coloniaId,
    required DateTime data,
    required Map<String, String> campos,
    String responsavel = '',
    String observacoes = '',
  }) {
    final colonia = this.colonia(coloniaId);
    if (colonia == null) return;
    final revisao = _montarRevisao(
      id: _novoId(_Colecao.atividades),
      coloniaId: coloniaId,
      data: data,
      campos: campos,
      responsavel: responsavel,
      observacoes: observacoes,
    );
    final maisRecente = _revisaoMaisRecente(coloniaId, substituta: revisao);
    _gravar([
      Salvar(_caminho(_Colecao.atividades), revisao.id, revisao.toMap()),
      if (maisRecente?.id == revisao.id)
        Salvar(
          _caminho(_Colecao.colonias),
          coloniaId,
          _coloniaAposRevisao(colonia, revisao),
          mesclar: true,
        ),
    ]);
  }

  /// Edita uma revisão do histórico. Se ela continuar sendo a mais recente,
  /// a colônia é atualizada com os novos valores.
  void editarRevisao({
    required String id,
    required DateTime data,
    required Map<String, String> campos,
    String responsavel = '',
    String observacoes = '',
  }) {
    final original = atividade(id);
    final colonia = this.colonia(original?.coloniaId);
    if (original == null || colonia == null) return;
    final revisao = _montarRevisao(
      id: id,
      coloniaId: colonia.id,
      data: data,
      campos: campos,
      responsavel: responsavel,
      observacoes: observacoes,
    );
    final maisRecente = _revisaoMaisRecente(colonia.id, substituta: revisao);
    _gravar([
      Salvar(_caminho(_Colecao.atividades), id, revisao.toMap(), mesclar: true),
      if (maisRecente?.id == id)
        Salvar(
          _caminho(_Colecao.colonias),
          colonia.id,
          _coloniaAposRevisao(colonia, revisao),
          mesclar: true,
        )
      else if (maisRecente != null)
        Salvar(
          _caminho(_Colecao.colonias),
          colonia.id,
          {'ultimaRevisao': maisRecente.data},
          mesclar: true,
        ),
    ]);
  }

  void registrarManejo({
    required String coloniaId,
    required String tipoManejo,
    required DateTime data,
    required String descricao,
    String observacoes = '',
    String responsavel = '',
  }) {
    final atividade = _montarManejo(
      id: _novoId(_Colecao.atividades),
      coloniaId: coloniaId,
      tipoManejo: tipoManejo,
      data: data,
      descricao: descricao,
      observacoes: observacoes,
      responsavel: responsavel,
    );
    _gravar([Salvar(_caminho(_Colecao.atividades), atividade.id, atividade.toMap())]);
  }

  void editarManejo({
    required String id,
    required String tipoManejo,
    required DateTime data,
    required String descricao,
    String observacoes = '',
    String responsavel = '',
  }) {
    final original = atividade(id);
    if (original == null) return;
    final editado = _montarManejo(
      id: id,
      coloniaId: original.coloniaId,
      tipoManejo: tipoManejo,
      data: data,
      descricao: descricao,
      observacoes: observacoes,
      responsavel: responsavel,
    );
    _gravar([Salvar(_caminho(_Colecao.atividades), id, editado.toMap(), mesclar: true)]);
  }

  static Atividade _montarManejo({
    required String id,
    required String coloniaId,
    required String tipoManejo,
    required DateTime data,
    required String descricao,
    required String observacoes,
    required String responsavel,
  }) {
    final texto = descricao.trim().isEmpty ? tipoManejo : descricao.trim();
    final observacao = observacoes.trim();
    return Atividade(
      id: id,
      coloniaId: coloniaId,
      tipo: TipoAtividade.manejo,
      titulo: tipoManejo,
      descricao: observacao.isEmpty ? texto : '$texto • $observacao',
      data: data,
      observacoes: observacao,
      responsavel: responsavel.trim(),
      dados: {'descricao': texto},
    );
  }

  /// Exclui uma revisão ou um manejo. Se era a revisão mais recente, a data
  /// da última revisão da colônia passa a ser a da revisão anterior.
  void excluirAtividade(String id) {
    final original = atividade(id);
    if (original == null) return;
    final colonia = this.colonia(original.coloniaId);
    final eraMaisRecente = original.tipo == TipoAtividade.revisao &&
        colonia != null &&
        _revisaoMaisRecente(colonia.id)?.id == id;
    _gravar([
      Excluir(_caminho(_Colecao.atividades), id),
      if (eraMaisRecente)
        Salvar(
          _caminho(_Colecao.colonias),
          colonia.id,
          {'ultimaRevisao': _revisaoMaisRecente(colonia.id, ignorar: id)?.data},
          mesclar: true,
        ),
    ]);
  }

  // ───────────────────────── Tarefas ─────────────────────────

  List<Tarefa> get tarefas => List.of(_tarefas)
    ..sort((a, b) {
      if (a.concluida != b.concluida) return a.concluida ? 1 : -1;
      return a.data.compareTo(b.data);
    });

  List<Tarefa> get tarefasPendentes => tarefas.where((t) => !t.concluida).toList();

  Tarefa? tarefa(String? id) => _tarefas.where((t) => t.id == id).firstOrNull;

  /// Tarefas da semana atual (segunda a domingo).
  List<Tarefa> get tarefasDaSemana {
    final inicio = DateTime(agora.year, agora.month, agora.day)
        .subtract(Duration(days: agora.weekday - 1));
    final fim = inicio.add(const Duration(days: 7));
    return _tarefas.where((t) => !t.data.isBefore(inicio) && t.data.isBefore(fim)).toList();
  }

  /// Tarefas marcadas para o dia [dia] (pendentes primeiro).
  List<Tarefa> tarefasDoDia(DateTime dia) {
    final alvo = _dia(dia);
    return tarefas.where((t) => _dia(t.data) == alvo).toList();
  }

  /// Dias do mês de [mes] que têm alguma tarefa (para marcar no calendário).
  Set<int> diasComTarefas(DateTime mes) => {
        for (final t in _tarefas)
          if (t.data.year == mes.year && t.data.month == mes.month) t.data.day,
      };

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
    _atualizarLembrete(tarefa);
  }

  /// Altera a tarefa (mantém se está concluída) e reagenda o lembrete.
  void editarTarefa({
    required String id,
    required String titulo,
    required DateTime data,
    required Prioridade prioridade,
    String descricao = '',
    String? criatorioId,
    String? coloniaId,
    bool lembrete = true,
  }) {
    final atual = tarefa(id);
    if (atual == null) return;
    final editada = Tarefa(
      id: id,
      titulo: titulo.trim(),
      descricao: descricao.trim(),
      criatorioId: criatorioId,
      coloniaId: coloniaId,
      data: data,
      prioridade: prioridade,
      concluida: atual.concluida,
      lembrete: lembrete,
    );
    _gravar([Salvar(_caminho(_Colecao.tarefas), id, editada.toMap(), mesclar: true)]);
    _atualizarLembrete(editada);
  }

  void excluirTarefa(String id) {
    _gravar([Excluir(_caminho(_Colecao.tarefas), id)]);
    _semEsperar(_lembretes.cancelar(id));
  }

  void alternarTarefa(String id) {
    final tarefa = this.tarefa(id);
    if (tarefa == null) return;
    _gravar([
      Salvar(_caminho(_Colecao.tarefas), id, {'concluida': !tarefa.concluida}, mesclar: true),
    ]);
    _atualizarLembrete(tarefa.copyWith(concluida: !tarefa.concluida));
  }

  // ───────────────────────── Lembretes ─────────────────────────

  /// Momento do lembrete da tarefa: no dia dela, no horário das
  /// preferências. Null se não houver lembrete ou se já passou.
  DateTime? momentoDoLembrete(Tarefa tarefa) {
    if (!tarefa.lembrete || tarefa.concluida) return null;
    final momento = DateTime(
      tarefa.data.year,
      tarefa.data.month,
      tarefa.data.day,
      _preferencias.horaLembrete,
      _preferencias.minutoLembrete,
    );
    return momento.isAfter(DateTime.now()) ? momento : null;
  }

  void _atualizarLembrete(Tarefa tarefa) => _semEsperar(_aplicarLembrete(tarefa));

  Future<void> _aplicarLembrete(Tarefa tarefa) async {
    final quando = momentoDoLembrete(tarefa);
    if (quando == null) {
      await _lembretes.cancelar(tarefa.id);
      return;
    }
    final local = criatorio(tarefa.criatorioId)?.nome;
    await _lembretes.agendar(
      chave: tarefa.id,
      titulo: 'Tarefa de hoje: ${tarefa.titulo}',
      corpo: [
        if (tarefa.descricao.isNotEmpty) tarefa.descricao,
        ?local,
        'Prioridade ${tarefa.prioridade.rotulo.toLowerCase()}',
      ].join(' • '),
      quando: quando,
    );
  }

  /// Refaz todos os lembretes a partir das tarefas atuais.
  Future<void> _sincronizarLembretes() async {
    if (_usuario == null) return;
    await _lembretes.cancelarTodos();
    for (final tarefa in List.of(_tarefas)) {
      if (momentoDoLembrete(tarefa) != null) await _aplicarLembrete(tarefa);
    }
  }

  /// Pede a permissão de notificação uma vez por sessão (Android 13+ e iOS).
  void pedirPermissaoLembretes() {
    if (_permissaoPedida) return;
    _permissaoPedida = true;
    _semEsperar(() async {
      await _lembretes.inicializar();
      await _lembretes.pedirPermissao();
      await _sincronizarLembretes();
    }());
  }

  // ───────────────────────── Alertas ─────────────────────────

  /// Alertas da central de notificações, calculados a partir dos dados:
  /// colônias em Atenção ou Problema, tarefas atrasadas, tarefas de hoje e
  /// colônias sem revisão há mais de [diasSemRevisaoParaAlerta] dias.
  List<Alerta> get alertas {
    final hoje = _dia(agora);
    String nomeDoCriatorio(String? id) => criatorio(id)?.nome ?? '';

    final problemas = [
      for (final c in _colonias)
        if (c.status == StatusColonia.atencao || c.status == StatusColonia.problema)
          Alerta(
            tipo: TipoAlerta.coloniaComProblema,
            titulo: '${c.identificacao} em ${c.status.rotulo.toLowerCase()}',
            descricao: '${nomeDoCriatorio(c.criatorioId)} • Força ${c.forca.toLowerCase()}',
            coloniaId: c.id,
          ),
    ];
    final pendentes = tarefasPendentes;
    final atrasadas = [
      for (final t in pendentes)
        if (_dia(t.data).isBefore(hoje))
          Alerta(
            tipo: TipoAlerta.tarefaAtrasada,
            titulo: 'Tarefa atrasada: ${t.titulo}',
            descricao: 'Era para ${_dia(t.data).day.toString().padLeft(2, '0')}/'
                '${t.data.month.toString().padLeft(2, '0')}'
                '${t.criatorioId == null ? '' : ' • ${nomeDoCriatorio(t.criatorioId)}'}',
            tarefaId: t.id,
          ),
    ];
    final deHoje = [
      for (final t in pendentes)
        if (_dia(t.data) == hoje)
          Alerta(
            tipo: TipoAlerta.tarefaHoje,
            titulo: 'Para hoje: ${t.titulo}',
            descricao: t.criatorioId == null
                ? 'Prioridade ${t.prioridade.rotulo.toLowerCase()}'
                : nomeDoCriatorio(t.criatorioId),
            tarefaId: t.id,
          ),
    ];
    final semRevisao = <Alerta>[];
    for (final c in _colonias) {
      if (c.status == StatusColonia.inativa) continue;
      final referencia = _dia(c.ultimaRevisao ?? c.dataInstalacao);
      final dias = hoje.difference(referencia).inDays;
      if (dias <= diasSemRevisaoParaAlerta) continue;
      semRevisao.add(
        Alerta(
          tipo: TipoAlerta.coloniaSemRevisao,
          titulo: '${c.identificacao} sem revisão',
          descricao: c.ultimaRevisao == null
              ? 'Nunca revisada • instalada há $dias dias'
              : 'Última revisão há $dias dias • ${nomeDoCriatorio(c.criatorioId)}',
          coloniaId: c.id,
        ),
      );
    }
    return [...problemas, ...atrasadas, ...deHoje, ...semRevisao];
  }

  // ───────────────────────── Produção ─────────────────────────

  Producao? producao(String? id) => _producoes.where((p) => p.id == id).firstOrNull;

  Iterable<Producao> _producoesFiltradas({
    TipoCriatorio? tipo,
    String? criatorioId,
    String? coloniaId,
    DateTime? mes,
  }) =>
      _producoes
          .where((p) => mes == null || (p.data.year == mes.year && p.data.month == mes.month))
          .where((p) => criatorioId == null || p.criatorioId == criatorioId)
          .where((p) => coloniaId == null || p.coloniaId == coloniaId)
          .where((p) => tipo == null || criatorio(p.criatorioId)?.tipo == tipo);

  List<Producao> producoesDoTipo(TipoCriatorio? tipo) =>
      _producoesFiltradas(tipo: tipo).toList()..sort((a, b) => b.data.compareTo(a.data));

  /// Produções registradas para a colônia (mais recentes primeiro).
  List<Producao> producoesDaColonia(String coloniaId) =>
      _producoesFiltradas(coloniaId: coloniaId).toList()
        ..sort((a, b) => b.data.compareTo(a.data));

  /// Totais separados por unidade: {"kg": 45.0, "L": 2.5}. Massa (kg/g) e
  /// volume (L/ml) nunca são somados entre si. Unidades sem produção não
  /// aparecem.
  Map<String, double> totaisPorUnidade({
    TipoCriatorio? tipo,
    String? criatorioId,
    String? coloniaId,
    DateTime? mes,
  }) =>
      _somarPorUnidade(_producoesFiltradas(
        tipo: tipo,
        criatorioId: criatorioId,
        coloniaId: coloniaId,
        mes: mes,
      ));

  static Map<String, double> _somarPorUnidade(Iterable<Producao> producoes) {
    final totais = <String, double>{'kg': 0, 'L': 0};
    for (final p in producoes) {
      totais[p.unidadeBase] = totais[p.unidadeBase]! + p.quantidadeBase;
    }
    return {
      for (final e in totais.entries)
        if (e.value > 0) e.key: e.value,
    };
  }

  /// Resumo por produto: [("Mel", {"kg": 45}), ("Própolis", {"kg": 0.3})].
  List<(String produto, Map<String, double> totais)> resumoPorProduto({TipoCriatorio? tipo}) {
    final porProduto = <String, List<Producao>>{};
    for (final p in _producoesFiltradas(tipo: tipo)) {
      porProduto.putIfAbsent(p.produto, () => []).add(p);
    }
    final ordem = [
      ...Producao.produtos.where(porProduto.containsKey),
      ...porProduto.keys.where((p) => !Producao.produtos.contains(p)),
    ];
    return [for (final produto in ordem) (produto, _somarPorUnidade(porProduto[produto]!))];
  }

  /// Total em kg (só massa; litros ficam em [totaisPorUnidade]).
  double producaoTotal({TipoCriatorio? tipo, String? criatorioId}) =>
      totaisPorUnidade(tipo: tipo, criatorioId: criatorioId)['kg'] ?? 0;

  /// Total em kg no mês de [mes] (só massa).
  double producaoNoMes(DateTime mes, {TipoCriatorio? tipo, String? criatorioId}) =>
      totaisPorUnidade(mes: mes, tipo: tipo, criatorioId: criatorioId)['kg'] ?? 0;

  /// Variação percentual da produção em kg em relação ao mês anterior
  /// (null sem base de comparação).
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

  void editarProducao({
    required String id,
    required String criatorioId,
    required String produto,
    required double quantidade,
    required String unidade,
    required DateTime data,
    String? coloniaId,
    String observacoes = '',
  }) {
    if (producao(id) == null) return;
    final editada = Producao(
      id: id,
      criatorioId: criatorioId,
      coloniaId: coloniaId,
      produto: produto,
      quantidade: quantidade,
      unidade: unidade,
      data: data,
      observacoes: observacoes.trim(),
    );
    _gravar([Salvar(_caminho(_Colecao.producoes), id, editada.toMap(), mesclar: true)]);
  }

  void excluirProducao(String id) => _gravar([Excluir(_caminho(_Colecao.producoes), id)]);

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
    final tarefas = _tarefas.where((t) => exemplo(t.id)).toList();
    _gravar([
      for (final c in _criatorios.where((c) => exemplo(c.id)))
        Excluir(_caminho(_Colecao.criatorios), c.id),
      for (final c in _colonias.where((c) => exemplo(c.id)))
        Excluir(_caminho(_Colecao.colonias), c.id),
      for (final a in _atividades.where((a) => exemplo(a.id)))
        Excluir(_caminho(_Colecao.atividades), a.id),
      for (final t in tarefas) Excluir(_caminho(_Colecao.tarefas), t.id),
      for (final p in _producoes.where((p) => exemplo(p.id)))
        Excluir(_caminho(_Colecao.producoes), p.id),
    ]);
    for (final t in tarefas) {
      _semEsperar(_lembretes.cancelar(t.id));
    }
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
