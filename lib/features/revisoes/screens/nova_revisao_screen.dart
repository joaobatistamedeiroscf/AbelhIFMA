import 'package:flutter/material.dart';

import '../../../core/constants/opcoes_formulario.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../data/models/models.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/mixins/preencher_formulario.dart';
import '../../../shared/widgets/widgets.dart';

/// 15 — Nova revisão (Apiário / Meliponário) / Editar revisão.
///
/// Informe [coloniaId] para registrar ou [atividadeId] para editar uma
/// revisão do histórico. Todos os campos são gravados e o status da colônia
/// é recalculado (veja `AppStore.statusAposRevisao`).
class NovaRevisaoScreen extends StatefulWidget {
  const NovaRevisaoScreen({super.key, this.coloniaId, this.atividadeId})
      : assert(coloniaId != null || atividadeId != null);

  final String? coloniaId;

  /// Revisão a editar. Nulo = nova revisão.
  final String? atividadeId;

  @override
  State<NovaRevisaoScreen> createState() => _NovaRevisaoScreenState();
}

class _NovaRevisaoScreenState extends State<NovaRevisaoScreen>
    with PreencherFormulario<NovaRevisaoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numero1 = TextEditingController();
  final _numero2 = TextEditingController();
  final _observacoes = TextEditingController();
  final _responsavel = TextEditingController();

  DateTime _data = DateTime.now();
  String? _forca = 'Forte';
  String? _rainha = 'Sim';
  String? _cria = OpcoesFormulario.situacaoCria.first;
  String? _alimento = OpcoesFormulario.disponibilidadeAlimento.first;
  String? _estado; // estado da colmeia ou condição do ninho
  String? _entrada = OpcoesFormulario.condicaoEntrada.first;

  bool get _editando => widget.atividadeId != null;

  @override
  void preencher(AppStore store) {
    final revisao = store.atividade(widget.atividadeId);
    if (revisao == null) return;
    final dados = revisao.dados;
    _data = revisao.data;
    _responsavel.text = revisao.responsavel;
    _forca = dados[CampoRevisao.forca] ?? _forca;
    _rainha = dados[CampoRevisao.rainha] ?? _rainha;
    _cria = dados[CampoRevisao.cria] ?? _cria;
    _alimento = dados[CampoRevisao.alimento] ?? _alimento;
    _estado = dados[CampoRevisao.estadoColmeia] ?? dados[CampoRevisao.condicaoNinho];
    _entrada = dados[CampoRevisao.condicaoEntrada] ?? _entrada;
    _numero1.text = dados[CampoRevisao.numero1] ?? '';
    _numero2.text = dados[CampoRevisao.numero2] ?? '';
    _observacoes.text = revisao.observacoes;
  }

  @override
  void dispose() {
    for (final c in [_numero1, _numero2, _observacoes, _responsavel]) {
      c.dispose();
    }
    super.dispose();
  }

  void _salvar(TipoCriatorio tipo) {
    if (!_formKey.currentState!.validate()) return;
    final apiario = tipo == TipoCriatorio.apiario;
    final campos = {
      CampoRevisao.forca: _forca ?? '',
      CampoRevisao.rainha: _rainha ?? '',
      CampoRevisao.cria: _cria ?? '',
      CampoRevisao.alimento: _alimento ?? '',
      if (apiario) CampoRevisao.estadoColmeia: _estado ?? '',
      if (!apiario) CampoRevisao.condicaoNinho: _estado ?? '',
      if (!apiario) CampoRevisao.condicaoEntrada: _entrada ?? '',
      CampoRevisao.numero1: _numero1.text,
      CampoRevisao.numero2: _numero2.text,
    };
    final store = AppScope.read(context);
    if (_editando) {
      store.editarRevisao(
        id: widget.atividadeId!,
        data: _data,
        campos: campos,
        responsavel: _responsavel.text,
        observacoes: _observacoes.text,
      );
      AppFeedback.sucesso(context, 'Revisão atualizada com sucesso.');
    } else {
      store.registrarRevisao(
        coloniaId: widget.coloniaId!,
        data: _data,
        campos: campos,
        responsavel: _responsavel.text,
        observacoes: _observacoes.text,
      );
      AppFeedback.sucesso(context, 'Revisão salva com sucesso.');
    }
    Navigator.of(context).pop();
  }

  void _excluir() {
    final store = AppScope.read(context);
    AppFeedback.confirmarExclusao(
      context,
      titulo: 'Excluir revisão?',
      detalhe: 'A revisão sai do histórico da colônia.',
      sucesso: 'Revisão excluída.',
      excluir: () => store.excluirAtividade(widget.atividadeId!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final revisao = store.atividade(widget.atividadeId);
    if (_editando && revisao == null) {
      return const TelaNaoEncontrada(titulo: 'Revisão não encontrada');
    }
    final colonia = store.colonia(widget.coloniaId ?? revisao?.coloniaId);
    final criatorio = store.criatorio(colonia?.criatorioId);
    if (colonia == null || criatorio == null) {
      return const TelaNaoEncontrada(titulo: 'Colônia não encontrada');
    }
    final tipo = criatorio.tipo;
    final apiario = tipo == TipoCriatorio.apiario;
    final opcoesEstado =
        apiario ? OpcoesFormulario.estadoColmeia : OpcoesFormulario.condicaoNinho.sublist(1);
    _estado ??= opcoesEstado.first;

    return TelaFormulario(
      titulo: _editando ? 'Editar revisão' : 'Nova revisão',
      subtitulo: '${colonia.identificacao} • ${criatorio.nome}',
      formKey: _formKey,
      children: [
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
        LinhaFormulario(children: [
          CampoSelecao<String>(
            rotulo: 'Força',
            opcoes: OpcoesFormulario.forcas,
            valor: _forca,
            onChanged: (v) => setState(() => _forca = v),
          ),
          CampoSelecao<String>(
            rotulo: 'Presença da rainha',
            opcoes: OpcoesFormulario.simNao,
            valor: _rainha,
            onChanged: (v) => setState(() => _rainha = v),
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        LinhaFormulario(children: [
          CampoSelecao<String>(
            rotulo: 'Situação da cria',
            opcoes: OpcoesFormulario.situacaoCria,
            valor: _cria,
            onChanged: (v) => setState(() => _cria = v),
          ),
          CampoSelecao<String>(
            rotulo: 'Disponibilidade de alimento',
            opcoes: OpcoesFormulario.disponibilidadeAlimento,
            valor: _alimento,
            onChanged: (v) => setState(() => _alimento = v),
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        InfoBanner(icone: tipo.icone, texto: tipo.tituloRevisao, tom: tipo.tom, negrito: true),
        const SizedBox(height: AppSpacing.md),
        LinhaFormulario(children: [
          CampoFormulario.numero(
            rotulo: CampoRevisao.rotuloDe(CampoRevisao.numero1, apiario: apiario),
            controller: _numero1,
          ),
          CampoFormulario.numero(
            rotulo: CampoRevisao.rotuloDe(CampoRevisao.numero2, apiario: apiario),
            controller: _numero2,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        if (apiario)
          CampoSelecao<String>(
            rotulo: 'Estado da colmeia',
            opcoes: opcoesEstado,
            valor: _estado,
            onChanged: (v) => setState(() => _estado = v),
          )
        else
          LinhaFormulario(children: [
            CampoSelecao<String>(
              rotulo: 'Condição do ninho',
              opcoes: opcoesEstado,
              valor: _estado,
              onChanged: (v) => setState(() => _estado = v),
            ),
            CampoSelecao<String>(
              rotulo: 'Condição da entrada',
              opcoes: OpcoesFormulario.condicaoEntrada,
              valor: _entrada,
              onChanged: (v) => setState(() => _entrada = v),
            ),
          ]),
        const SizedBox(height: AppSpacing.md),
        CampoFormulario(
          rotulo: 'Observações',
          controller: _observacoes,
          hint: 'Como a colônia está se desenvolvendo?',
          maxLines: 3,
          textInputAction: TextInputAction.newline,
        ),
        const SizedBox(height: AppSpacing.md),
        const InfoBanner(
          icone: Icons.info_outline,
          texto: 'Força fraca, rainha ausente, sem cria ou alimento baixo deixam a '
              'colônia em Atenção. Sem esses problemas, ela volta a ficar Ativa.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          rotulo: _editando ? 'Salvar alterações' : 'Salvar revisão',
          onPressed: () => _salvar(tipo),
        ),
        if (_editando) BotaoExcluir(rotulo: 'Excluir revisão', onPressed: _excluir),
      ],
    );
  }
}
