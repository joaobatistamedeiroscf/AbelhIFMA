import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ícone SVG exportado do Figma (e-mail, cadeado, alerta...).
class IconeSvg extends StatelessWidget {
  const IconeSvg(this.asset, {super.key, this.tamanho = 18});

  final String asset;
  final double tamanho;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        asset,
        width: tamanho,
        height: tamanho,
        excludeFromSemantics: true,
      );
}
