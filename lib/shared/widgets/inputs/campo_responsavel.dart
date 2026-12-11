import 'package:flutter/material.dart';

import '../../../core/constants/opcoes_formulario.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import 'campo_formulario.dart';
import 'campo_selecao.dart';

/// Campo "Responsável": lista de nomes sugeridos e a opção
/// "Outro (digitar nome)", que mostra um campo de texto.
///
/// O nome escolhido ou digitado fica sempre em [controller].
class CampoResponsavel extends StatefulWidget {
  const CampoResponsavel({super.key, required this.sugestoes, required this.controller});

  /// Nomes sugeridos (ex.: `AppStore.responsaveisSugeridos`).
  final List<String> sugestoes;
  final TextEditingController controller;

  @override
  State<CampoResponsavel> createState() => _CampoResponsavelState();
}

class _CampoResponsavelState extends State<CampoResponsavel> {
  static const _outro = OpcoesFormulario.outroResponsavel;
  late String? _opcao;

  @override
  void initState() {
    super.initState();
    final atual = widget.controller.text.trim();
    if (atual.isEmpty && widget.sugestoes.isNotEmpty) {
      _opcao = widget.sugestoes.first;
      widget.controller.text = _opcao!;
    } else {
      _opcao = widget.sugestoes.contains(atual) ? atual : _outro;
    }
  }

  void _escolher(String? opcao) {
    setState(() => _opcao = opcao);
    if (opcao == _outro) {
      widget.controller.clear();
    } else {
      widget.controller.text = opcao ?? '';
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CampoSelecao<String>(
            rotulo: 'Responsável',
            opcoes: [...widget.sugestoes, _outro],
            valor: _opcao,
            onChanged: _escolher,
          ),
          if (_opcao == _outro) ...[
            const SizedBox(height: AppSpacing.md),
            CampoFormulario(
              rotulo: 'Nome do responsável',
              controller: widget.controller,
              hint: 'Quem fez o registro',
              textCapitalization: TextCapitalization.words,
              validator: (v) => Validators.obrigatorio(v, 'Informe o nome do responsável.'),
            ),
          ],
        ],
      );
}
