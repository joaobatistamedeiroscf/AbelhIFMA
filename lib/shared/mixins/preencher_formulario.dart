import 'package:flutter/widgets.dart';

import '../../data/app_scope.dart';
import '../../data/app_store.dart';

/// Preenche um formulário uma única vez, com os dados do [AppStore].
///
/// As telas de cadastro também servem para editar: recebem o id do registro e,
/// em [preencher], copiam os valores dele para os campos.
///
/// ```dart
/// class _NovaTarefaState extends State<NovaTarefaScreen>
///     with PreencherFormulario<NovaTarefaScreen> {
///   @override
///   void preencher(AppStore store) {
///     final tarefa = store.tarefa(widget.tarefaId);
///     if (tarefa != null) _titulo.text = tarefa.titulo;
///   }
/// }
/// ```
mixin PreencherFormulario<T extends StatefulWidget> on State<T> {
  bool _preenchido = false;

  /// Chamado antes do primeiro `build`, quando o `AppScope` já está disponível.
  void preencher(AppStore store);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_preenchido) return;
    _preenchido = true;
    preencher(AppScope.read(context));
  }
}
