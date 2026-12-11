import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../data/models/models.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/mixins/preencher_formulario.dart';
import '../../../shared/widgets/widgets.dart';

/// 17 — Registrar manejo (Apiário / Meliponário) / Editar manejo.
///
/// Informe [coloniaId] para registrar ou [atividadeId] para editar.
class RegistrarManejoScreen extends StatefulWidget {
  const RegistrarManejoScreen({super.key, this.coloniaId, this.atividadeId})
      : assert(coloniaId != null || atividadeId != null);

  final String? coloniaId;

  /// Manejo a editar. Nulo = novo registro.
  final String? atividadeId;

  @override
  State<RegistrarManejoScreen> createState() => _RegistrarManejoScreenState();
}

class _RegistrarManejoScreenState extends State<RegistrarManejoScreen>
    with PreencherFormulario<RegistrarManejoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descricao = TextEditingController();
  final _observacoes = TextEditingController();
  final _responsavel = TextEditingController();
  String _tipoManejo = 'Alimentação';
  DateTime _data = DateTime.now();

  bool get _editando => widget.atividadeId != null;

  @override
  void preencher(AppStore store) {
    final manejo = store.atividade(widget.atividadeId);
    if (manejo == null) return;
    _tipoManejo = manejo.titulo;
    _data = manejo.data;
    _observacoes.text = manejo.observacoes;
    _responsavel.text = manejo.responsavel;
    // Registros novos guardam a descrição separada; nos antigos ela pode
    // vir junto com as observações.
    _descricao.text = manejo.dados['descricao'] ?? manejo.descricao;
  }

  @override
  void dispose() {
    for (final c in [_descricao, _observacoes, _responsavel]) {
      c.dispose();
    }
    super.dispose();
  }

  void _salvar() {
    if (!_formKey.currentState!.validate()) return;
    final store = AppScope.read(context);
    if (_editando) {
      store.editarManejo(
        id: widget.atividadeId!,
        tipoManejo: _tipoManejo,
        data: _data,
        descricao: _descricao.text,
        observacoes: _observacoes.text,
        responsavel: _responsavel.text,
      );
      AppFeedback.sucesso(context, 'Manejo atualizado com sucesso.');
    } else {
      store.registrarManejo(
        coloniaId: widget.coloniaId!,
        tipoManejo: _tipoManejo,
        data: _data,
        descricao: _descricao.text,
        observacoes: _observacoes.text,
        responsavel: _responsavel.text,
      );
      AppFeedback.sucesso(context, 'Manejo registrado com sucesso.');
    }
    Navigator.of(context).pop();
  }

  void _excluir() {
    final store = AppScope.read(context);
    AppFeedback.confirmarExclusao(
      context,
      titulo: 'Excluir manejo?',
      detalhe: 'O manejo sai do histórico da colônia.',
      sucesso: 'Manejo excluído.',
      excluir: () => store.excluirAtividade(widget.atividadeId!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final manejo = store.atividade(widget.atividadeId);
    if (_editando && manejo == null) {
      return const TelaNaoEncontrada(titulo: 'Manejo não encontrado');
    }
    final colonia = store.colonia(widget.coloniaId ?? manejo?.coloniaId);
    final criatorio = store.criatorio(colonia?.criatorioId);
    if (colonia == null || criatorio == null) {
      return const TelaNaoEncontrada(titulo: 'Colônia não encontrada');
    }
    final tipo = criatorio.tipo;

    return TelaFormulario(
      titulo: _editando ? 'Editar manejo' : 'Registrar manejo',
      subtitulo: '${colonia.identificacao} • ${criatorio.nome}',
      formKey: _formKey,
      children: [
        InfoBanner(icone: tipo.icone, texto: tipo.tituloManejo, tom: tipo.tom, negrito: true),
        const TituloSecao('Tipo de manejo'),
        ChipsSelecao<String>(
          opcoes: tipo.tiposManejo,
          selecionado: _tipoManejo,
          corSelecionado: tipo == TipoCriatorio.apiario ? AppColors.amarelo : AppColors.verde,
          onChanged: (v) => setState(() => _tipoManejo = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        LinhaFormulario(children: [
          CampoData(
            rotulo: 'Data',
            valor: _data,
            ultimaData: DateTime.now(),
            onChanged: (d) => setState(() => _data = d),
          ),
          CampoResponsavel(
            sugestoes: store.responsaveisSugeridos,
            controller: _responsavel,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        CampoFormulario(
          rotulo: 'Descrição',
          controller: _descricao,
          hint: 'Ex.: Alimentação com xarope 1:1',
          validator: (v) => Validators.obrigatorio(v, 'Descreva o manejo.'),
        ),
        const SizedBox(height: AppSpacing.md),
        CampoFormulario(
          rotulo: 'Observações',
          controller: _observacoes,
          hint: 'Ex.: Aplicados 2 litros ao entardecer.',
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppSpacing.md),
        const InfoBanner(
          icone: Icons.verified_user_outlined,
          tom: TomVisual.verde,
          texto: 'Registre detalhes suficientes para apoiar o próximo manejo.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          rotulo: _editando ? 'Salvar alterações' : 'Salvar manejo',
          onPressed: _salvar,
        ),
        if (_editando) BotaoExcluir(rotulo: 'Excluir manejo', onPressed: _excluir),
      ],
    );
  }
}
