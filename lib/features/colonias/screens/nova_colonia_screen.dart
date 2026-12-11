import 'package:flutter/material.dart';

import '../../../core/constants/opcoes_formulario.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../data/models/models.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/mixins/preencher_formulario.dart';
import '../../../shared/widgets/widgets.dart';

/// 12 — Nova colônia (Apiário / Meliponário) / Editar colônia.
///
/// Informe [criatorioId] para cadastrar ou [coloniaId] para editar.
class NovaColoniaScreen extends StatefulWidget {
  const NovaColoniaScreen({super.key, this.criatorioId, this.coloniaId})
      : assert(criatorioId != null || coloniaId != null);

  final String? criatorioId;

  /// Colônia a editar. Nulo = cadastro.
  final String? coloniaId;

  @override
  State<NovaColoniaScreen> createState() => _NovaColoniaScreenState();
}

class _NovaColoniaScreenState extends State<NovaColoniaScreen>
    with PreencherFormulario<NovaColoniaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identificacao = TextEditingController();
  // Apiário: quadros / quadros de cria. Meliponário: discos de cria / potes.
  final _numero1 = TextEditingController();
  final _numero2 = TextEditingController();

  String? _especie;
  String? _tipoCaixa;
  String? _origem = OpcoesFormulario.origens.first;
  DateTime _dataInstalacao = DateTime.now();
  StatusColonia? _status = StatusColonia.ativa;
  String? _rainha = 'Sim';
  String? _forca = 'Forte';
  String? _condicao;

  bool get _editando => widget.coloniaId != null;

  /// Rótulos dos detalhes que este formulário edita, por tipo.
  static (String, String, String) _rotulosDetalhes(bool apiario) => apiario
      ? ('Quantidade de quadros', 'Quadros de cria', 'Alimento')
      : ('Discos de cria', 'Potes de alimento', 'Condição do ninho');

  String? get _criatorioId =>
      widget.criatorioId ?? AppScope.read(context).colonia(widget.coloniaId)?.criatorioId;

  @override
  void preencher(AppStore store) {
    final existente = store.colonia(widget.coloniaId);
    final criatorio = store.criatorio(widget.criatorioId ?? existente?.criatorioId);
    if (criatorio == null) return;
    final tipo = criatorio.tipo;
    final apiario = tipo == TipoCriatorio.apiario;
    final opcoesCondicao =
        apiario ? OpcoesFormulario.alimentoApiario : OpcoesFormulario.condicaoNinho;
    if (existente == null) {
      _identificacao.text = store.proximaIdentificacao(criatorio);
      _especie = tipo.especies.first;
      _tipoCaixa = tipo.tiposCaixa.first;
      _condicao = opcoesCondicao.first;
      return;
    }
    final (rotulo1, rotulo2, rotuloCondicao) = _rotulosDetalhes(apiario);
    _identificacao.text = existente.identificacao;
    _especie = existente.especie;
    _tipoCaixa = existente.tipoCaixa;
    _origem = existente.origem;
    _dataInstalacao = existente.dataInstalacao;
    _status = existente.status;
    _forca = existente.forca;
    _rainha = existente.rainhaPresente ? 'Sim' : 'Não';
    _numero1.text = existente.detalhes[rotulo1] ?? '';
    _numero2.text = existente.detalhes[rotulo2] ?? '';
    _condicao = existente.detalhes[rotuloCondicao] ?? opcoesCondicao.first;
  }

  @override
  void dispose() {
    for (final c in [_identificacao, _numero1, _numero2]) {
      c.dispose();
    }
    super.dispose();
  }

  void _salvar(Criatorio criatorio) {
    if (!_formKey.currentState!.validate()) return;
    final store = AppScope.read(context);
    final apiario = criatorio.tipo == TipoCriatorio.apiario;
    final (rotulo1, rotulo2, rotuloCondicao) = _rotulosDetalhes(apiario);
    final doFormulario = {
      if (_numero1.text.isNotEmpty) rotulo1: _numero1.text,
      if (_numero2.text.isNotEmpty) rotulo2: _numero2.text,
      rotuloCondicao: _condicao!,
    };
    final existente = store.colonia(widget.coloniaId);
    if (existente != null) {
      store.editarColonia(
        id: existente.id,
        identificacao: _identificacao.text,
        especie: _especie!,
        tipoCaixa: _tipoCaixa!,
        origem: _origem!,
        dataInstalacao: _dataInstalacao,
        status: _status!,
        forca: _forca!,
        presencaRainha: _rainha!,
        // Mantém os detalhes vindos das revisões e troca os deste formulário.
        detalhes: {
          for (final e in existente.detalhes.entries)
            if (e.key != rotulo1 && e.key != rotulo2 && e.key != rotuloCondicao) e.key: e.value,
          ...doFormulario,
        },
      );
      AppFeedback.sucesso(context, 'Colônia atualizada com sucesso.');
    } else {
      store.adicionarColonia(
        criatorioId: criatorio.id,
        identificacao: _identificacao.text,
        especie: _especie!,
        tipoCaixa: _tipoCaixa!,
        origem: _origem!,
        dataInstalacao: _dataInstalacao,
        status: _status!,
        forca: _forca!,
        presencaRainha: _rainha!,
        detalhes: doFormulario,
      );
      AppFeedback.sucesso(context, 'Colônia salva com sucesso.');
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    if (_editando && store.colonia(widget.coloniaId) == null) {
      return const TelaNaoEncontrada(titulo: 'Colônia não encontrada');
    }
    final criatorio = store.criatorio(_criatorioId);
    if (criatorio == null) return const TelaNaoEncontrada(titulo: 'Criatório não encontrado');
    final tipo = criatorio.tipo;
    final apiario = tipo == TipoCriatorio.apiario;
    String? obrigatorio(Object? v) => v == null ? 'Selecione.' : null;

    return TelaFormulario(
      titulo: _editando ? 'Editar colônia' : 'Nova colônia',
      subtitulo: '${criatorio.nome} • ${tipo.sufixo}',
      formKey: _formKey,
      children: [
        InfoBanner(icone: tipo.icone, texto: tipo.tituloColonia, tom: tipo.tom, negrito: true),
        const SizedBox(height: AppSpacing.lg),
        LinhaFormulario(children: [
          CampoFormulario(
            rotulo: 'Identificação',
            controller: _identificacao,
            textCapitalization: TextCapitalization.characters,
            validator: (v) => Validators.obrigatorio(v, 'Informe a identificação.'),
          ),
          CampoSelecao<String>(
            rotulo: 'Espécie',
            opcoes: tipo.especies,
            valor: _especie,
            onChanged: (v) => setState(() => _especie = v),
            validator: obrigatorio,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        LinhaFormulario(children: [
          CampoSelecao<String>(
            rotulo: 'Tipo de caixa',
            opcoes: tipo.tiposCaixa,
            valor: _tipoCaixa,
            onChanged: (v) => setState(() => _tipoCaixa = v),
            validator: obrigatorio,
          ),
          CampoSelecao<String>(
            rotulo: 'Origem',
            opcoes: OpcoesFormulario.origens,
            valor: _origem,
            onChanged: (v) => setState(() => _origem = v),
            validator: obrigatorio,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        LinhaFormulario(children: [
          CampoData(
            rotulo: 'Data de instalação',
            valor: _dataInstalacao,
            ultimaData: DateTime.now(),
            onChanged: (d) => setState(() => _dataInstalacao = d),
          ),
          CampoSelecao<StatusColonia>(
            rotulo: 'Status',
            opcoes: StatusColonia.values,
            valor: _status,
            rotuloDe: (s) => s.rotulo,
            onChanged: (v) => setState(() => _status = v),
            validator: obrigatorio,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        TituloSecao(tipo.tituloDados),
        LinhaFormulario(children: [
          CampoSelecao<String>(
            rotulo: 'Presença da rainha',
            opcoes: OpcoesFormulario.simNao,
            valor: _rainha,
            onChanged: (v) => setState(() => _rainha = v),
            validator: obrigatorio,
          ),
          CampoSelecao<String>(
            rotulo: 'Força da colônia',
            opcoes: OpcoesFormulario.forcas,
            valor: _forca,
            onChanged: (v) => setState(() => _forca = v),
            validator: obrigatorio,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        LinhaFormulario(children: [
          CampoFormulario.numero(
            rotulo: apiario ? 'Quantidade de quadros' : 'Discos de cria',
            controller: _numero1,
          ),
          CampoFormulario.numero(
            rotulo: apiario ? 'Quadros de cria' : 'Potes de alimento',
            controller: _numero2,
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        CampoSelecao<String>(
          rotulo: apiario ? 'Alimento' : 'Condição do ninho',
          opcoes: apiario ? OpcoesFormulario.alimentoApiario : OpcoesFormulario.condicaoNinho,
          valor: _condicao,
          onChanged: (v) => setState(() => _condicao = v),
          validator: obrigatorio,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          rotulo: _editando ? 'Salvar alterações' : 'Salvar colônia',
          onPressed: () => _salvar(criatorio),
        ),
      ],
    );
  }
}
