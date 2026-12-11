import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import 'caixa_de_texto.dart';
import 'icone_svg.dart';

/// Campo de senha com cadeado e botão para mostrar/ocultar o texto.
///
/// Usado no login, no cadastro, em Alterar senha e em Excluir conta.
class CampoSenha extends StatefulWidget {
  const CampoSenha({
    super.key,
    required this.rotulo,
    required this.controller,
    this.hint,
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
    this.autofillHints = const [AutofillHints.password],
    this.validator,
    this.errorText,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final String rotulo;
  final TextEditingController controller;
  final String? hint;
  final bool enabled;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<CampoSenha> createState() => _CampoSenhaState();
}

class _CampoSenhaState extends State<CampoSenha> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) => CaixaDeTexto(
        label: widget.rotulo,
        hint: widget.hint,
        controller: widget.controller,
        enabled: widget.enabled,
        obscureText: _oculta,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        prefixIcon: const IconeSvg(AppAssets.iconeCadeado),
        suffixIcon: IconButton(
          tooltip: _oculta ? 'Mostrar senha' : 'Ocultar senha',
          onPressed: widget.enabled ? () => setState(() => _oculta = !_oculta) : null,
          icon: Icon(
            _oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 20,
            color: AppColors.textoSecundario,
          ),
        ),
        validator: widget.validator,
        errorText: widget.errorText,
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onFieldSubmitted,
      );
}
