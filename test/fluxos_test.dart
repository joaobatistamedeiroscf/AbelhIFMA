import 'package:abelhifma/app/app.dart';
import 'package:abelhifma/app/routes/app_routes.dart';
import 'package:abelhifma/data/app_store.dart';
import 'package:abelhifma/data/mock/mock_data.dart';
import 'package:abelhifma/data/models/models.dart';
import 'package:abelhifma/data/services/memoria/auth_em_memoria.dart';
import 'package:abelhifma/data/services/memoria/banco_em_memoria.dart';
import 'package:abelhifma/data/services/memoria/lembretes_em_memoria.dart';
import 'package:abelhifma/data/services/servico_autenticacao.dart';
import 'package:abelhifma/shared/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Fluxos novos testados com AppStore.demonstracao() (tudo em memória).
// Os dados de exemplo usam ids com o prefixo "exemplo-":
//   exemplo-c1  Apiário São José   → colônias col1 (A-001) e col2 (A-005)
//   exemplo-c2  Meliponário IFMA   → colônias col3 (M-001) e col4 (M-003)
//   exemplo-c3  Apiário Boa Vista  → sem colônias
//   tarefas t1 (hoje, c1), t2 (amanhã, c2), t3 (+5 dias, c1), t4 (ontem, c1, concluída)
//   produções p1, p3, p4 (c1) e p2 (c2)

const _uid = 'demo';
String _col(String nome) => 'usuarios/$_uid/$nome';
String _ex(String id) => '${AppStore.prefixoExemplo}$id';

/// Deixa os streams em memória entregarem os eventos pendentes.
Future<void> esperar() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class Ambiente {
  Ambiente._(this.store, this.banco, this.lembretes, this.auth);

  final AppStore store;
  final BancoEmMemoria banco;
  final LembretesEmMemoria lembretes;
  final AuthEmMemoria auth;

  static Ambiente criar({bool logado = true}) {
    final banco = BancoEmMemoria();
    final lembretes = LembretesEmMemoria();
    const demo = MockData.usuarioDemo;
    final auth = AuthEmMemoria(
      contas: {demo.email: (AppStore.senhaDemo, demo)},
      usuarioInicial: logado ? demo : null,
      atraso: Duration.zero,
    );
    final store = AppStore.demonstracao(banco: banco, auth: auth, lembretes: lembretes);
    return Ambiente._(store, banco, lembretes, auth);
  }

  static Future<Ambiente> pronto() async {
    final ambiente = criar();
    await ambiente.store.pronto;
    await esperar();
    return ambiente;
  }
}

Map<String, String> camposRevisao({
  String forca = 'Forte',
  String rainha = 'Sim',
  String cria = 'Normal',
  String alimento = 'Boa',
}) =>
    {
      CampoRevisao.forca: forca,
      CampoRevisao.rainha: rainha,
      CampoRevisao.cria: cria,
      CampoRevisao.alimento: alimento,
      CampoRevisao.estadoColmeia: 'Boa conservação',
    };

void main() {
  group('Criatório', () {
    test('editar altera todos os campos', () async {
      final a = await Ambiente.pronto();
      a.store.editarCriatorio(
        id: _ex('c3'),
        tipo: TipoCriatorio.meliponario,
        nome: 'Meliponário Boa Vista',
        localizacao: 'Sítio Novo',
        municipio: 'Caxias',
        estado: 'PI',
        descricao: 'Nova descrição',
        observacoes: 'Nova observação',
      );
      await esperar();
      final c = a.store.criatorio(_ex('c3'))!;
      expect(c.nome, 'Meliponário Boa Vista');
      expect(c.tipo, TipoCriatorio.meliponario);
      expect(c.localizacao, 'Sítio Novo');
      expect(c.municipio, 'Caxias');
      expect(c.estado, 'PI');
      expect(c.descricao, 'Nova descrição');
      expect(c.observacoes, 'Nova observação');
    });

    test('excluir apaga em cascata num único lote', () async {
      final a = await Ambiente.pronto();
      final lotesAntes = a.banco.lotesGravados;
      a.store.excluirCriatorio(_ex('c1'));
      await esperar();

      expect(a.banco.lotesGravados, lotesAntes + 1);
      expect(a.store.criatorio(_ex('c1')), isNull);
      expect(a.store.coloniasDo(_ex('c1')), isEmpty);
      final colonias = a.banco.listar(_col('colonias')).map((d) => d.id);
      expect(colonias, unorderedEquals([_ex('col3'), _ex('col4')]));
      final atividades = a.banco.listar(_col('atividades'));
      expect(
        atividades.map((d) => d.dados['coloniaId']),
        everyElement(isIn([_ex('col3'), _ex('col4')])),
      );
      expect(a.banco.listar(_col('producoes')).map((d) => d.id), [_ex('p2')]);
      expect(a.banco.listar(_col('tarefas')).map((d) => d.id), [_ex('t2')]);
      // O outro criatório continua intacto.
      expect(a.store.coloniasDo(_ex('c2')), hasLength(2));
    });
  });

  group('Colônia', () {
    test('editar altera os dados e mantém os detalhes das revisões', () async {
      final a = await Ambiente.pronto();
      final antes = a.store.colonia(_ex('col1'))!;
      a.store.editarColonia(
        id: antes.id,
        identificacao: 'a-010',
        especie: 'Apis mellifera ligustica',
        tipoCaixa: 'Schenk',
        origem: 'Compra',
        dataInstalacao: DateTime(2026, 1, 5),
        status: StatusColonia.inativa,
        forca: 'Fraca',
        presencaRainha: 'Não',
        detalhes: {...antes.detalhes, 'Quantidade de quadros': '12'},
      );
      await esperar();
      final c = a.store.colonia(_ex('col1'))!;
      expect(c.identificacao, 'A-010');
      expect(c.especie, 'Apis mellifera ligustica');
      expect(c.tipoCaixa, 'Schenk');
      expect(c.origem, 'Compra');
      expect(c.dataInstalacao, DateTime(2026, 1, 5));
      expect(c.status, StatusColonia.inativa);
      expect(c.forca, 'Fraca');
      expect(c.rainhaPresente, isFalse);
      expect(c.detalhes['Quantidade de quadros'], '12');
      expect(c.detalhes['Quadros de cria'], '6');
      expect(c.criatorioId, _ex('c1'));
    });
  });

  group('Revisão', () {
    test('status por regra', () {
      Map<String, String> campos(String chave, String valor) =>
          {...camposRevisao(), chave: valor};
      expect(AppStore.statusAposRevisao(StatusColonia.ativa, camposRevisao()), StatusColonia.ativa);
      expect(
        AppStore.statusAposRevisao(StatusColonia.ativa, campos(CampoRevisao.forca, 'Fraca')),
        StatusColonia.atencao,
      );
      expect(
        AppStore.statusAposRevisao(StatusColonia.ativa, campos(CampoRevisao.rainha, 'Não')),
        StatusColonia.atencao,
      );
      expect(
        AppStore.statusAposRevisao(StatusColonia.ativa, campos(CampoRevisao.cria, 'Sem cria')),
        StatusColonia.atencao,
      );
      expect(
        AppStore.statusAposRevisao(StatusColonia.ativa, campos(CampoRevisao.alimento, 'Baixa')),
        StatusColonia.atencao,
      );
      expect(
        AppStore.statusAposRevisao(StatusColonia.problema, camposRevisao()),
        StatusColonia.ativa,
      );
      expect(
        AppStore.statusAposRevisao(StatusColonia.inativa, campos(CampoRevisao.forca, 'Fraca')),
        StatusColonia.inativa,
      );
    });

    test('grava todos os campos e muda o status da colônia', () async {
      final a = await Ambiente.pronto();
      final hoje = a.store.agora;
      a.store.registrarRevisao(
        coloniaId: _ex('col1'),
        data: hoje,
        campos: camposRevisao(cria: 'Sem cria'),
        responsavel: 'Maria Souza',
        observacoes: 'Poucas larvas',
      );
      await esperar();
      var colonia = a.store.colonia(_ex('col1'))!;
      expect(colonia.status, StatusColonia.atencao);
      expect(colonia.detalhes['Situação da cria'], 'Sem cria');
      expect(colonia.detalhes['Disponibilidade de alimento'], 'Boa');
      expect(colonia.detalhes['Estado da colmeia'], 'Boa conservação');
      expect(colonia.detalhes['Responsável (última revisão)'], 'Maria Souza');

      final revisao = a.store.atividadesDa(_ex('col1')).first;
      expect(revisao.tipo, TipoAtividade.revisao);
      expect(revisao.responsavel, 'Maria Souza');
      expect(revisao.observacoes, 'Poucas larvas');
      expect(revisao.dados[CampoRevisao.cria], 'Sem cria');
      expect(a.store.responsaveisSugeridos, contains('Maria Souza'));
      expect(a.store.responsaveisSugeridos.first, MockData.usuarioDemo.nome);

      // Editar a revisão sem problemas devolve a colônia para Ativa.
      a.store.editarRevisao(
        id: revisao.id,
        data: hoje,
        campos: camposRevisao(),
        responsavel: 'Maria Souza',
      );
      await esperar();
      colonia = a.store.colonia(_ex('col1'))!;
      expect(colonia.status, StatusColonia.ativa);
      expect(a.store.atividade(revisao.id)!.dados[CampoRevisao.cria], 'Normal');
    });

    test('colônia inativa continua inativa', () async {
      final a = await Ambiente.pronto();
      final c = a.store.colonia(_ex('col3'))!;
      a.store.editarColonia(
        id: c.id,
        identificacao: c.identificacao,
        especie: c.especie,
        tipoCaixa: c.tipoCaixa,
        origem: c.origem,
        dataInstalacao: c.dataInstalacao,
        status: StatusColonia.inativa,
        forca: c.forca,
        presencaRainha: 'Sim',
        detalhes: c.detalhes,
      );
      await esperar();
      a.store.registrarRevisao(
        coloniaId: c.id,
        data: a.store.agora,
        campos: camposRevisao(forca: 'Fraca'),
      );
      await esperar();
      expect(a.store.colonia(c.id)!.status, StatusColonia.inativa);
    });

    test('excluir manejo e revisão do histórico', () async {
      final a = await Ambiente.pronto();
      final total = a.store.atividadesDa(_ex('col1')).length;
      a.store.editarManejo(
        id: _ex('at2'),
        tipoManejo: 'Divisão',
        data: a.store.agora,
        descricao: 'Divisão em duas caixas',
        observacoes: 'Rainha nova',
      );
      await esperar();
      final manejo = a.store.atividade(_ex('at2'))!;
      expect(manejo.titulo, 'Divisão');
      expect(manejo.descricao, 'Divisão em duas caixas • Rainha nova');

      a.store.excluirAtividade(_ex('at2'));
      a.store.excluirAtividade(_ex('at1'));
      await esperar();
      expect(a.store.atividadesDa(_ex('col1')), hasLength(total - 2));
      // A última revisão passa a ser a anterior (at3, há 15 dias).
      final colonia = a.store.colonia(_ex('col1'))!;
      expect(colonia.ultimaRevisao, a.store.atividade(_ex('at3'))!.data);
    });
  });

  group('Tarefa', () {
    test('editar e excluir, com lembrete agendado, reagendado e cancelado', () async {
      final a = await Ambiente.pronto();
      final amanha = DateTime.now().add(const Duration(days: 1));
      a.store.adicionarTarefa(
        titulo: 'Colher mel',
        data: amanha,
        prioridade: Prioridade.media,
        criatorioId: _ex('c1'),
      );
      await esperar();
      final tarefa = a.store.tarefas.firstWhere((t) => t.titulo == 'Colher mel');
      expect(
        a.lembretes.agendados[tarefa.id],
        DateTime(amanha.year, amanha.month, amanha.day, 8),
      );

      final depois = DateTime.now().add(const Duration(days: 3));
      a.store.editarTarefa(
        id: tarefa.id,
        titulo: 'Colher mel e própolis',
        data: depois,
        prioridade: Prioridade.alta,
      );
      await esperar();
      final editada = a.store.tarefa(tarefa.id)!;
      expect(editada.titulo, 'Colher mel e própolis');
      expect(editada.prioridade, Prioridade.alta);
      expect(editada.criatorioId, isNull);
      expect(
        a.lembretes.agendados[tarefa.id],
        DateTime(depois.year, depois.month, depois.day, 8),
      );

      a.store.alternarTarefa(tarefa.id);
      await esperar();
      expect(a.store.tarefa(tarefa.id)!.concluida, isTrue);
      expect(a.lembretes.agendados.containsKey(tarefa.id), isFalse);

      a.store.alternarTarefa(tarefa.id);
      await esperar();
      expect(a.lembretes.agendados.containsKey(tarefa.id), isTrue);

      a.store.excluirTarefa(tarefa.id);
      await esperar();
      expect(a.store.tarefa(tarefa.id), isNull);
      expect(a.lembretes.agendados.containsKey(tarefa.id), isFalse);
    });

    test('agenda: tarefas do dia e dias marcados no mês', () async {
      final a = await Ambiente.pronto();
      final hoje = a.store.agora;
      expect(a.store.tarefasDoDia(hoje).map((t) => t.id), [_ex('t1')]);
      expect(a.store.diasComTarefas(hoje), contains(hoje.day));
      final daqui5 = hoje.add(const Duration(days: 5));
      expect(a.store.tarefasDoDia(daqui5).map((t) => t.id), [_ex('t3')]);
    });
  });

  group('Produção', () {
    test('editar, excluir e totais separados por unidade', () async {
      final a = await Ambiente.pronto();
      a.store.adicionarProducao(
        criatorioId: _ex('c1'),
        produto: 'Mel',
        quantidade: 500,
        unidade: 'ml',
        data: a.store.agora,
      );
      await esperar();
      final totais = a.store.totaisPorUnidade(criatorioId: _ex('c1'));
      expect(totais['kg'], 120); // 12 + 28 + 80
      expect(totais['L'], 0.5);

      a.store.editarProducao(
        id: _ex('p1'),
        criatorioId: _ex('c1'),
        produto: 'Própolis',
        quantidade: 300,
        unidade: 'g',
        data: a.store.agora,
      );
      await esperar();
      expect(a.store.producao(_ex('p1'))!.produto, 'Própolis');
      final resumo = {
        for (final (produto, totaisProduto) in a.store.resumoPorProduto()) produto: totaisProduto,
      };
      expect(resumo['Própolis'], {'kg': 0.3});
      expect(resumo['Mel'], {'kg': 113.0, 'L': 0.5}); // 28 + 80 + 5 (c2)

      a.store.excluirProducao(_ex('p1'));
      await esperar();
      expect(a.store.producao(_ex('p1')), isNull);
      expect(a.store.producoesDaColonia(_ex('col1')), isEmpty);
    });
  });

  group('Perfil e conta', () {
    test('editar perfil altera o nome no Auth e em usuarios/{uid}', () async {
      final a = await Ambiente.pronto();
      await a.store.atualizarNome('  Maria Clara  ');
      await esperar();
      expect(a.store.usuario.nome, 'Maria Clara');
      expect(a.store.usuario.primeiroNome, 'Maria');
      expect(a.banco.ler(AppStore.colecaoUsuarios, _uid)?['nome'], 'Maria Clara');
    });

    test('preferências são gravadas, relidas e reagendam lembretes', () async {
      final a = await Ambiente.pronto();
      final amanha = DateTime.now().add(const Duration(days: 1));
      a.store.adicionarTarefa(titulo: 'Alimentar', data: amanha, prioridade: Prioridade.baixa);
      await esperar();
      final id = a.store.tarefas.firstWhere((t) => t.titulo == 'Alimentar').id;

      a.store.salvarPreferencias(const Preferencias(
        horaLembrete: 18,
        minutoLembrete: 30,
        unidadeProducao: 'L',
        tipoCriacao: TipoCriacao.apicultura,
      ));
      await esperar();
      final gravado = a.banco.ler(AppStore.colecaoUsuarios, _uid)!['preferencias'];
      expect(Preferencias.fromMap(gravado).horaLembrete, 18);
      expect(a.store.preferencias.unidadeProducao, 'L');
      expect(a.store.tiposVisiveis, [TipoCriatorio.apiario]);
      expect(
        a.lembretes.agendados[id],
        DateTime(amanha.year, amanha.month, amanha.day, 18, 30),
      );
    });

    test('alterar senha exige a senha atual', () async {
      final a = await Ambiente.pronto();
      await expectLater(
        a.store.alterarSenha(senhaAtual: 'errada', novaSenha: 'NovaSenha1'),
        throwsA(isA<FalhaAutenticacao>().having((f) => f.campo, 'campo', CampoAuth.senha)),
      );
      await a.store.alterarSenha(senhaAtual: AppStore.senhaDemo, novaSenha: 'NovaSenha1');
      await a.store.sair();
      await a.store.entrar(MockData.usuarioDemo.email, 'NovaSenha1');
      expect(a.store.autenticado, isTrue);
    });

    test('excluir conta apaga todos os dados, o perfil e a conta', () async {
      final a = await Ambiente.pronto();
      await a.store.atualizarNome('João Silva');
      await esperar();
      await expectLater(a.store.excluirConta('errada'), throwsA(isA<FalhaAutenticacao>()));
      expect(a.store.autenticado, isTrue);

      await a.store.excluirConta(AppStore.senhaDemo);
      await esperar();
      expect(a.store.autenticado, isFalse);
      expect(a.auth.possuiConta(MockData.usuarioDemo.email), isFalse);
      expect(a.banco.ler(AppStore.colecaoUsuarios, _uid), isNull);
      for (final colecao in ['criatorios', 'colonias', 'atividades', 'tarefas', 'producoes']) {
        expect(a.banco.listar(_col(colecao)), isEmpty, reason: colecao);
      }
    });

    test('verificação de e-mail no cadastro e reenvio', () async {
      final a = Ambiente.criar(logado: false);
      await a.store.pronto;
      await a.store.cadastrar(nome: 'Ana Lima', email: 'ana@ifma.edu.br', senha: 'SenhaForte1');
      await esperar();
      expect(a.store.usuario.emailVerificado, isFalse);
      expect(a.auth.verificacoesEnviadas, 1);
      await a.store.reenviarVerificacao();
      expect(a.auth.verificacoesEnviadas, 2);
      a.auth.confirmarEmail();
      expect(await a.store.atualizarVerificacao(), isTrue);
    });
  });

  group('Central de notificações', () {
    test('calcula alertas de colônias e tarefas', () async {
      final a = await Ambiente.pronto();
      a.store.adicionarColonia(
        criatorioId: _ex('c3'),
        identificacao: 'A-099',
        especie: 'Apis mellifera',
        tipoCaixa: 'Langstroth',
        origem: 'Compra',
        dataInstalacao: a.store.agora.subtract(const Duration(days: 60)),
        status: StatusColonia.ativa,
        forca: 'Forte',
        presencaRainha: 'Sim',
      );
      a.store.adicionarTarefa(
        titulo: 'Tarefa esquecida',
        data: a.store.agora.subtract(const Duration(days: 3)),
        prioridade: Prioridade.alta,
      );
      await esperar();
      final alertas = a.store.alertas;
      List<TipoAlerta> tipos(String? colonia, String? titulo) => [
            for (final al in alertas)
              if ((colonia != null && al.titulo.startsWith(colonia)) ||
                  (titulo != null && al.titulo.contains(titulo)))
                al.tipo,
          ];
      expect(tipos('A-005', null), [TipoAlerta.coloniaComProblema]);
      expect(tipos('M-003', null), [TipoAlerta.coloniaComProblema]);
      expect(tipos('A-099', null), [TipoAlerta.coloniaSemRevisao]);
      expect(tipos(null, 'Tarefa esquecida'), [TipoAlerta.tarefaAtrasada]);
      expect(tipos(null, 'Revisar A-001'), [TipoAlerta.tarefaHoje]);
      expect(alertas.where((al) => al.tarefaId == _ex('t4')), isEmpty); // concluída
    });
  });

  // ───────────────────────── Telas ─────────────────────────

  group('Telas', () {
    Future<AppStore> abrirLogado(WidgetTester tester) async {
      final store = AppStore.demonstracao(logado: true);
      await tester.pumpWidget(AbelhIFMA(store: store, initialRoute: AppRoutes.home));
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('Agenda filtra as tarefas pela data escolhida', (tester) async {
      final store = await abrirLogado(tester);
      await tester.tap(find.text('Tarefas').last);
      await tester.pumpAndSettle();
      expect(find.text('Registrar produção'), findsOneWidget);

      await tester.tap(find.byTooltip('Agenda'));
      await tester.pumpAndSettle();
      expect(find.byType(CalendarioMensal), findsOneWidget);
      final hoje = find.descendant(
        of: find.byType(CalendarioMensal),
        matching: find.text('${store.agora.day}'),
      );
      await tester.ensureVisible(hoje);
      await tester.pumpAndSettle();
      await tester.tap(hoje);
      await tester.pumpAndSettle();

      expect(find.byType(ChipRemovivel), findsOneWidget);
      expect(find.text('Revisar A-001'), findsOneWidget);
      expect(find.text('Registrar produção'), findsNothing);

      await tester.tap(find.byTooltip('Limpar filtro de data'));
      await tester.pumpAndSettle();
      expect(find.byType(ChipRemovivel), findsNothing);
      expect(find.text('Registrar produção'), findsOneWidget);
    });

    testWidgets('Tocar no card abre a edição da tarefa', (tester) async {
      final store = await abrirLogado(tester);
      await tester.tap(find.text('Tarefas').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alimentar M-003'));
      await tester.pumpAndSettle();
      expect(find.text('Editar tarefa'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Alimentar M-003 com xarope');
      await tester.ensureVisible(find.text('Salvar alterações'));
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(find.text('Tarefa atualizada com sucesso.'), findsOneWidget);
      expect(store.tarefa(_ex('t2'))!.titulo, 'Alimentar M-003 com xarope');
    });

    testWidgets('Excluir criatório pelo menu dos detalhes', (tester) async {
      final store = await abrirLogado(tester);
      await tester.tap(find.text('Criatórios').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apiário Boa Vista'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mais opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir apiário?'), findsOneWidget);
      await tester.tap(find.text('Excluir').last);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(store.criatorio(_ex('c3')), isNull);
      expect(find.text('Meus criatórios'), findsOneWidget);
    });

    testWidgets('Editar perfil atualiza o nome no Início', (tester) async {
      await abrirLogado(tester);
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar perfil'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Pedro Alves');
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(find.text('Perfil atualizado com sucesso.'), findsOneWidget);
      expect(find.text('Pedro Alves'), findsOneWidget);
      await tester.tap(find.text('Início').last);
      await tester.pumpAndSettle();
      expect(find.text('Olá, Pedro! 👋'), findsOneWidget);
    });

    testWidgets('Engrenagem abre as preferências e o tipo de criação filtra', (tester) async {
      final store = await abrirLogado(tester);
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Configurações'));
      await tester.pumpAndSettle();
      expect(find.text('Horário padrão'), findsOneWidget);
      await tester.tap(find.text('Apicultura'));
      await tester.pump();
      await tester.ensureVisible(find.text('Salvar preferências'));
      await tester.tap(find.text('Salvar preferências'));
      await tester.pumpAndSettle();
      expect(store.preferencias.tipoCriacao, TipoCriacao.apicultura);

      await tester.tap(find.text('Criatórios').last);
      await tester.pumpAndSettle();
      // Com um só tipo de criação, os filtros por tipo somem.
      expect(find.text('Meliponários'), findsNothing);
    });

    testWidgets('Sino abre a central e o alerta leva à colônia', (tester) async {
      await abrirLogado(tester);
      await tester.tap(find.byTooltip('Notificações'));
      await tester.pumpAndSettle();
      expect(find.text('Colônias que precisam de atenção'), findsOneWidget);
      await tester.tap(find.text('A-005 em atenção'));
      await tester.pumpAndSettle();
      expect(find.text('Nova revisão'), findsOneWidget);
    });

    testWidgets('No cadastro, "termos de uso" abre os termos', (tester) async {
      await tester.pumpWidget(
        AbelhIFMA(store: AppStore.demonstracao(), initialRoute: AppRoutes.cadastro),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('link-termos')));
      await tester.tap(find.byKey(const ValueKey('link-termos')));
      await tester.pumpAndSettle();
      expect(find.text('Termos de uso'), findsOneWidget);
      expect(find.text('1. Sobre o AbelhIFMA'), findsOneWidget);
    });

    for (final tamanho in const [Size(320, 568), Size(1440, 900)]) {
      testWidgets('Novas telas sem overflow em ${tamanho.width} px', (tester) async {
        tester.view.physicalSize = tamanho;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await abrirLogado(tester);
        for (final aba in ['Tarefas', 'Produção', 'Perfil']) {
          await tester.tap(find.text(aba).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: aba);
        }
        await tester.tap(find.byTooltip('Configurações'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Preferências');
      });
    }
  });

  group('Widgets reutilizáveis', () {
    Widget emTela(Widget filho) => MaterialApp(
          home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: filho)),
        );

    testWidgets('CampoResponsavel sugere nomes e permite digitar outro', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(emTela(
        CampoResponsavel(sugestoes: const ['João Silva', 'Equipe IFMA'], controller: controller),
      ));
      expect(controller.text, 'João Silva');
      expect(find.text('Nome do responsável'), findsNothing);

      await tester.tap(find.text('João Silva'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Outro (digitar nome)').last);
      await tester.pumpAndSettle();
      expect(find.text('Nome do responsável'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Ana Lima');
      expect(controller.text, 'Ana Lima');
    });

    testWidgets('CampoSelecao mantém um valor antigo fora da lista', (tester) async {
      await tester.pumpWidget(emTela(
        CampoSelecao<String>(
          rotulo: 'Força',
          opcoes: const ['Forte', 'Média', 'Fraca'],
          valor: 'Muito forte',
          onChanged: (_) {},
        ),
      ));
      expect(find.text('Muito forte'), findsOneWidget);
    });

    testWidgets('confirmarExclusao só exclui depois de confirmar', (tester) async {
      var excluidos = 0;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => AppFeedback.confirmarExclusao(
                  context,
                  titulo: 'Excluir item?',
                  sucesso: 'Item excluído.',
                  fecharTela: false,
                  excluir: () => excluidos++,
                ),
                child: const Text('Apagar'),
              ),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('Apagar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      expect(excluidos, 0);

      await tester.tap(find.text('Apagar'));
      await tester.pumpAndSettle();
      expect(find.text('Esta ação não poderá ser desfeita.'), findsOneWidget);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      expect(excluidos, 1);
      expect(find.text('Item excluído.'), findsOneWidget);
    });
  });
}
