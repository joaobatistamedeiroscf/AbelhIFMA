import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/validators.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../data/models/models.dart';
import '../../../shared/extensions/visual_extensions.dart';
import '../../../shared/mixins/preencher_formulario.dart';
import '../../../shared/widgets/widgets.dart';

/// 08 — Novo apiário / 09 — Novo meliponário / Editar criatório.
///
/// Uma única tela atende os dois tipos; textos e cores vêm de [TipoCriatorio].
/// Com [criatorioId], abre preenchida e salva as alterações.
class NovoCriatorioScreen extends StatefulWidget {
  const NovoCriatorioScreen({super.key, this.tipo = TipoCriatorio.apiario, this.criatorioId});

  /// Tipo do novo criatório (ignorado na edição, que usa o tipo salvo).
  final TipoCriatorio tipo;

  /// Criatório a editar. Nulo = cadastro.
  final String? criatorioId;

  static const estados = [
    'AC', 'AL', 'AM', 'AP', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MG', 'MS', 'MT', 'PA',
    'PB', 'PE', 'PI', 'PR', 'RJ', 'RN', 'RO', 'RR', 'RS', 'SC', 'SE', 'SP', 'TO',
  ];

  @override
  State<NovoCriatorioScreen> createState() => _NovoCriatorioScreenState();
}

class _NovoCriatorioScreenState extends State<NovoCriatorioScreen>
    with PreencherFormulario<NovoCriatorioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _localizacao = TextEditingController();
  final _municipio = TextEditingController();
  final _descricao = TextEditingController();
  final _observacoes = TextEditingController();
  late TipoCriatorio _tipo = widget.tipo;
  String? _estado = 'MA';

  bool get _editando => widget.criatorioId != null;

  @override
  void preencher(AppStore store) {
    final existente = store.criatorio(widget.criatorioId);
    if (existente == null) return;
    _tipo = existente.tipo;
    _nome.text = existente.nome;
    _localizacao.text = existente.localizacao;
    _municipio.text = existente.municipio;
    _descricao.text = existente.descricao;
    _observacoes.text = existente.observacoes;
    _estado = NovoCriatorioScreen.estados.contains(existente.estado) ? existente.estado : null;
  }

  @override
  void dispose() {
    for (final c in [_nome, _localizacao, _municipio, _descricao, _observacoes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _salvar() {
    if (!_formKey.currentState!.validate()) return;
    final store = AppScope.read(context);
    if (_editando) {
      store.editarCriatorio(
        id: widget.criatorioId!,
        tipo: _tipo,
        nome: _nome.text,
        localizacao: _localizacao.text,
        municipio: _municipio.text,
        estado: _estado!,
        descricao: _descricao.text,
        observacoes: _observacoes.text,
      );
      AppFeedback.sucesso(context, '${_tipo.nome} atualizado com sucesso.');
    } else {
      store.adicionarCriatorio(
        tipo: _tipo,
        nome: _nome.text,
        localizacao: _localizacao.text,
        municipio: _municipio.text,
        estado: _estado!,
        descricao: _descricao.text,
        observacoes: _observacoes.text,
      );
      AppFeedback.sucesso(context, '${_tipo.nome} salvo com sucesso.');
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    if (_editando && store.criatorio(widget.criatorioId) == null) {
      return const TelaNaoEncontrada(titulo: 'Criatório não encontrado');
    }
    final tipo = _tipo;
    final nomeMinusculo = tipo.nome.toLowerCase();
    // O tipo só muda enquanto não há colônias (espécies e caixas dependem dele).
    final podeMudarTipo = _editando && store.coloniasDo(widget.criatorioId!).isEmpty;

    return TelaFormulario(
      titulo: _editando ? 'Editar $nomeMinusculo' : 'Novo $nomeMinusculo',
      subtitulo: tipo.subtitulo,
      formKey: _formKey,
      children: [
        if (_editando) ...[
          const TituloSecao('Tipo de criatório'),
          if (podeMudarTipo)
            ChipsSelecao<TipoCriatorio>(
              opcoes: TipoCriatorio.values,
              selecionado: _tipo,
              rotuloDe: (t) => t.nome,
              corDe: (t) => t.tom.destaque,
              onChanged: (t) => setState(() => _tipo = t),
            )
          else
            InfoBanner(
              icone: tipo.icone,
              tom: tipo.tom,
              negrito: true,
              texto: '${tipo.resumo} • o tipo não pode ser alterado porque já há colônias.',
            ),
        ] else
          InfoBanner(icone: tipo.icone, texto: tipo.resumo, tom: tipo.tom, negrito: true),
        const SizedBox(height: AppSpacing.lg),
        CampoFormulario(
          rotulo: 'Nome do $nomeMinusculo',
          hint: tipo == TipoCriatorio.apiario ? 'Apiário São José' : 'Meliponário IFMA',
          controller: _nome,
          textCapitalization: TextCapitalization.words,
          validator: (v) => Validators.obrigatorio(v, 'Informe o nome.'),
        ),
        const SizedBox(height: AppSpacing.md),
        CampoFormulario(
          rotulo: 'Localização',
          hint: 'Comunidade, sítio ou referência',
          controller: _localizacao,
          validator: (v) => Validators.obrigatorio(v, 'Informe a localização.'),
        ),
        const SizedBox(height: AppSpacing.md),
        LinhaFormulario(
          larguraMinima: 260,
          flex: const [3, 2],
          children: [
            CampoFormulario(
              rotulo: 'Município',
              controller: _municipio,
              textCapitalization: TextCapitalization.words,
              validator: (v) => Validators.obrigatorio(v, 'Informe o município.'),
            ),
            CampoSelecao<String>(
              rotulo: 'Estado',
              hint: 'UF',
              opcoes: NovoCriatorioScreen.estados,
              valor: _estado,
              onChanged: (v) => setState(() => _estado = v),
              validator: (v) => v == null ? 'Selecione.' : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        CampoFormulario(rotulo: 'Descrição', controller: _descricao),
        const SizedBox(height: AppSpacing.md),
        CampoFormulario(
          rotulo: 'Observações',
          controller: _observacoes,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: AppSpacing.md),
        const InfoBanner(
          icone: Icons.location_on_outlined,
          tom: TomVisual.verde,
          texto: 'Informe uma referência clara para facilitar o manejo em campo.',
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          rotulo: _editando ? 'Salvar alterações' : 'Salvar $nomeMinusculo',
          onPressed: _salvar,
        ),
      ],
    );
  }
}
