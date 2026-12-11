import 'package:abelhifma/core/utils/formatters.dart';
import 'package:abelhifma/data/models/models.dart';
import 'package:abelhifma/data/services/servico_lembretes.dart';
import 'package:flutter_test/flutter_test.dart';

// toMap → fromFirestore deve devolver o mesmo modelo, e a leitura deve
// tolerar documentos incompletos ou com tipos errados (nunca lança).

void main() {
  final data = DateTime(2026, 9, 30, 14, 15);

  group('Criatorio', () {
    test('ida e volta', () {
      const original = Criatorio(
        id: 'c1',
        nome: 'Apiário São José',
        tipo: TipoCriatorio.apiario,
        localizacao: 'Comunidade São Pedro',
        municipio: 'São Luís',
        estado: 'MA',
        descricao: 'Área produtiva',
        observacoes: 'Estrada principal',
      );
      final lido = Criatorio.fromFirestore('c1', original.toMap());
      expect(lido.nome, original.nome);
      expect(lido.tipo, TipoCriatorio.apiario);
      expect(lido.localizacao, original.localizacao);
      expect(lido.municipio, original.municipio);
      expect(lido.estado, 'MA');
      expect(lido.descricao, original.descricao);
      expect(lido.observacoes, original.observacoes);
      expect(original.toMap()['tipo'], 'apiario');
    });

    test('documento vazio ou com tipo desconhecido não lança', () {
      final lido = Criatorio.fromFirestore('x', {'tipo': 'colmeia', 'nome': 42});
      expect(lido.tipo, TipoCriatorio.apiario);
      expect(lido.nome, '42');
      expect(lido.municipio, '');
    });
  });

  group('Colonia', () {
    test('ida e volta com detalhes e última revisão', () {
      final original = Colonia(
        id: 'col1',
        criatorioId: 'c1',
        identificacao: 'A-001',
        especie: 'Apis mellifera',
        tipoCaixa: 'Langstroth',
        origem: 'Divisão',
        dataInstalacao: data,
        status: StatusColonia.atencao,
        forca: 'Média',
        presencaRainha: 'Confirmada',
        detalhes: const {'Quadros de cria': '6', 'Situação da cria': 'Normal'},
        ultimaRevisao: data,
      );
      final lido = Colonia.fromFirestore('col1', original.toMap());
      expect(lido.status, StatusColonia.atencao);
      expect(lido.detalhes, original.detalhes);
      expect(lido.dataInstalacao, data);
      expect(lido.ultimaRevisao, data);
      expect(lido.rainhaPresente, isTrue);
    });

    test('nomes antigos de caixa viram o nome atual', () {
      Colonia ler(String caixa) => Colonia.fromFirestore('x', {'tipoCaixa': caixa});
      expect(ler('INPA').tipoCaixa, 'INPA (Fernando Oliveira)');
      expect(ler('Fernando Oliveira').tipoCaixa, 'INPA (Fernando Oliveira)');
      expect(ler('Nordestina').tipoCaixa, 'Nordestina (baiana)');
      expect(ler('Top bar').tipoCaixa, 'Top bar (queniana)');
      expect(ler('Langstroth').tipoCaixa, 'Langstroth');
      for (final tipo in TipoCriatorio.values) {
        expect(tipo.tiposCaixa.toSet(), hasLength(tipo.tiposCaixa.length));
        for (final caixa in tipo.tiposCaixa) {
          expect(NomesDeCaixa.normalizar(caixa), caixa);
        }
      }
    });

    test('tolerante a campos ausentes e tipos errados', () {
      final lido = Colonia.fromFirestore('x', {
        'status': 'sumiu',
        'detalhes': {'Discos': 5},
        'ultimaRevisao': 'não é data',
      });
      expect(lido.status, StatusColonia.ativa);
      expect(lido.detalhes, {'Discos': '5'});
      expect(lido.ultimaRevisao, isNull);
      expect(lido.rainhaPresente, isFalse);
    });
  });

  group('Atividade', () {
    test('revisão completa: responsável, observações e campos', () {
      final original = Atividade(
        id: 'a1',
        coloniaId: 'col1',
        tipo: TipoAtividade.revisao,
        titulo: 'Revisão',
        descricao: 'Força forte • Rainha presente',
        data: data,
        responsavel: 'Maria Souza',
        observacoes: 'Tudo certo',
        dados: const {
          CampoRevisao.forca: 'Forte',
          CampoRevisao.cria: 'Normal',
          CampoRevisao.alimento: 'Boa',
          CampoRevisao.estadoColmeia: 'Boa conservação',
        },
      );
      final lido = Atividade.fromFirestore('a1', original.toMap());
      expect(lido.tipo, TipoAtividade.revisao);
      expect(lido.responsavel, 'Maria Souza');
      expect(lido.observacoes, 'Tudo certo');
      expect(lido.dados, original.dados);
      expect(lido.data, data);
      final linhas = lido.linhasDetalhe(apiario: true);
      expect(linhas, contains('Situação da cria: Normal'));
      expect(linhas, contains('Disponibilidade de alimento: Boa'));
      expect(linhas, contains('Estado da colmeia: Boa conservação'));
      expect(linhas, contains('Responsável: Maria Souza'));
    });

    test('registro antigo, só com descrição, continua legível', () {
      final lido = Atividade.fromFirestore('a2', {
        'coloniaId': 'col1',
        'tipo': 'manejo',
        'titulo': 'Alimentação',
        'descricao': '2 litros de xarope',
        'data': data,
      });
      expect(lido.responsavel, '');
      expect(lido.dados, isEmpty);
      expect(lido.linhasDetalhe(apiario: true), isEmpty);
    });
  });

  group('Tarefa', () {
    test('ida e volta com vínculos opcionais nulos', () {
      final original = Tarefa(
        id: 't1',
        titulo: 'Revisar A-001',
        descricao: 'Avaliar força',
        data: data,
        prioridade: Prioridade.alta,
        concluida: true,
        lembrete: false,
      );
      final mapa = original.toMap();
      expect(mapa['criatorioId'], isNull);
      final lido = Tarefa.fromFirestore('t1', mapa);
      expect(lido.titulo, original.titulo);
      expect(lido.prioridade, Prioridade.alta);
      expect(lido.concluida, isTrue);
      expect(lido.lembrete, isFalse);
      expect(lido.criatorioId, isNull);
    });

    test('lembrete ausente vale verdadeiro; prioridade inválida vale média', () {
      final lido = Tarefa.fromFirestore('t', {'prioridade': 'urgente', 'concluida': 'sim'});
      expect(lido.lembrete, isTrue);
      expect(lido.concluida, isFalse);
      expect(lido.prioridade, Prioridade.media);
    });
  });

  group('Producao', () {
    test('ida e volta e unidade base', () {
      final original = Producao(
        id: 'p1',
        criatorioId: 'c1',
        coloniaId: 'col1',
        produto: 'Própolis',
        quantidade: 250,
        unidade: 'g',
        data: data,
        observacoes: 'Lote 09',
      );
      final lido = Producao.fromFirestore('p1', original.toMap());
      expect(lido.produto, 'Própolis');
      expect(lido.quantidade, 250);
      expect(lido.unidade, 'g');
      expect(lido.coloniaId, 'col1');
      expect(lido.quantidadeBase, 0.25);
      expect(lido.unidadeBase, 'kg');
      expect(Producao.unidadeBaseDe('ml'), 'L');
      expect(Producao.unidadeBaseDe('L'), 'L');
    });

    test('quantidade em texto com vírgula é convertida', () {
      final lido = Producao.fromFirestore('p', {'quantidade': '12,5'});
      expect(lido.quantidade, 12.5);
      expect(lido.produto, 'Mel');
      expect(lido.unidade, 'kg');
    });
  });

  group('Usuario e Preferencias', () {
    test('perfil ida e volta', () {
      const original = Usuario(id: 'u1', nome: 'Maria Souza', email: 'maria@ifma.edu.br');
      final lido = Usuario.fromFirestore('u1', original.toMap());
      expect(lido.nome, 'Maria Souza');
      expect(lido.email, 'maria@ifma.edu.br');
      expect(lido.papel, 'Gestor rural');
      expect(lido.primeiroNome, 'Maria');
      expect(original.copyWith(nome: 'Ana').nome, 'Ana');
    });

    test('preferências ida e volta', () {
      const original = Preferencias(
        horaLembrete: 18,
        minutoLembrete: 30,
        unidadeProducao: 'L',
        tipoCriacao: TipoCriacao.meliponicultura,
      );
      final lido = Preferencias.fromMap(original.toMap());
      expect(lido, original);
      expect(lido.horarioFormatado, '18:30');
      expect(lido.tipoCriacao.tipos, [TipoCriatorio.meliponario]);
    });

    test('preferências inválidas ou ausentes usam o padrão', () {
      expect(Preferencias.fromMap(null), const Preferencias());
      final lido = Preferencias.fromMap({
        'horaLembrete': 30,
        'minutoLembrete': -1,
        'unidadeProducao': 'toneladas',
        'tipoCriacao': 'aquicultura',
      });
      expect(lido, const Preferencias());
      expect(lido.horarioFormatado, '8:00');
      expect(lido.tipoCriacao.tipos, TipoCriatorio.values);
    });
  });

  group('Utilitários', () {
    test('id da notificação é estável e positivo', () {
      expect(idDaNotificacao('mem12'), idDaNotificacao('mem12'));
      expect(idDaNotificacao('mem12'), isNot(idDaNotificacao('mem13')));
      expect(idDaNotificacao('exemplo-t1'), greaterThanOrEqualTo(0));
    });

    test('totais por unidade formatados', () {
      expect(Formatters.totais({'kg': 12, 'L': 2.5}), '12 kg • 2,5 L');
      expect(Formatters.totais({}), '0 kg');
      expect(Formatters.quantidade(0.25), '0,25');
      expect(Formatters.quantidade(12.5), '12,5');
      expect(Formatters.hora(8, 0), '8:00');
    });
  });
}
