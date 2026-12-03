import 'package:cloud_firestore/cloud_firestore.dart';

import '../banco_de_dados.dart';

/// [BancoDeDados] sobre o Cloud Firestore.
///
/// As telas atualizam na hora: o Firestore emite o novo estado localmente
/// assim que uma escrita é feita, mesmo antes de chegar ao servidor
/// (e funciona offline no Android/iOS, sincronizando depois).
class FirestoreBancoDeDados implements BancoDeDados {
  FirestoreBancoDeDados([FirebaseFirestore? firestore])
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  String novoId(String colecao) => _db.collection(colecao).doc().id;

  @override
  Stream<List<Documento>> observar(String colecao) =>
      _db.collection(colecao).snapshots().map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                Documento(doc.id, _converter(doc.data()) as Map<String, dynamic>),
            ],
          );

  @override
  Future<void> gravar(List<Escrita> escritas) async {
    if (escritas.isEmpty) return;
    // Lotes do Firestore aceitam até 500 operações.
    for (var inicio = 0; inicio < escritas.length; inicio += 450) {
      final lote = _db.batch();
      for (final escrita in escritas.skip(inicio).take(450)) {
        final ref = _db.collection(escrita.colecao).doc(escrita.id);
        switch (escrita) {
          case Salvar(:final dados, :final mesclar):
            lote.set(ref, dados, SetOptions(merge: mesclar));
          case Excluir():
            lote.delete(ref);
        }
      }
      await lote.commit();
    }
  }

  /// Converte `Timestamp` em [DateTime] (inclusive em mapas e listas aninhados),
  /// para que os modelos não dependam do Firebase.
  static Object? _converter(Object? valor) => switch (valor) {
        Timestamp t => t.toDate(),
        Map<String, dynamic> m => <String, dynamic>{
          for (final e in m.entries) e.key: _converter(e.value),
        },
        Map m => <String, dynamic>{
          for (final e in m.entries) e.key.toString(): _converter(e.value),
        },
        List l => [for (final item in l) _converter(item)],
        _ => valor,
      };
}
