import 'dart:async';

import '../banco_de_dados.dart';

/// [BancoDeDados] em memória: usado nos testes e no modo demonstração.
/// Os dados se perdem ao fechar o app.
class BancoEmMemoria implements BancoDeDados {
  final _colecoes = <String, Map<String, Map<String, dynamic>>>{};
  final _ouvintes = <String, StreamController<List<Documento>>>{};
  int _sequencia = 0;

  Map<String, Map<String, dynamic>> _colecao(String caminho) =>
      _colecoes.putIfAbsent(caminho, () => {});

  StreamController<List<Documento>> _ouvinte(String caminho) =>
      _ouvintes.putIfAbsent(caminho, StreamController<List<Documento>>.broadcast);

  List<Documento> _documentos(String caminho) => [
        for (final e in _colecao(caminho).entries) Documento(e.key, Map.of(e.value)),
      ];

  @override
  String novoId(String colecao) => 'mem${_sequencia++}';

  @override
  Stream<List<Documento>> observar(String colecao) async* {
    yield _documentos(colecao);
    yield* _ouvinte(colecao).stream;
  }

  @override
  Future<void> gravar(List<Escrita> escritas) async {
    final alteradas = <String>{};
    for (final escrita in escritas) {
      final colecao = _colecao(escrita.colecao);
      switch (escrita) {
        case Salvar(:final dados, :final mesclar):
          colecao[escrita.id] = mesclar ? {...?colecao[escrita.id], ...dados} : Map.of(dados);
        case Excluir():
          colecao.remove(escrita.id);
      }
      alteradas.add(escrita.colecao);
    }
    for (final caminho in alteradas) {
      _ouvinte(caminho).add(_documentos(caminho));
    }
  }
}
