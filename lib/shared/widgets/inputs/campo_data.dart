import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import 'input_styles.dart';

/// Campo de data que abre o calendário ao ser tocado.
///
/// O intervalo [primeiraData]–[ultimaData] sempre inclui o [valor] atual, para
/// uma data já salva (ex.: tarefa de ontem) continuar editável.
class CampoData extends StatelessWidget {
  const CampoData({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.onChanged,
    this.primeiraData,
    this.ultimaData,
  });

  final String rotulo;
  final DateTime valor;
  final ValueChanged<DateTime> onChanged;
  final DateTime? primeiraData;
  final DateTime? ultimaData;

  static DateTime _menor(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
  static DateTime _maior(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  Future<void> _selecionar(BuildContext context) async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: valor,
      firstDate: _menor(primeiraData ?? DateTime(2000), valor),
      lastDate: _maior(ultimaData ?? DateTime(2100), valor),
      helpText: rotulo,
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (escolhida != null) onChanged(escolhida);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RotuloCampo(rotulo),
          Semantics(
            button: true,
            label: '$rotulo: ${Formatters.data(valor)}',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _selecionar(context),
              child: InputDecorator(
                decoration: InputStyles.compacto(
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.textoSecundario,
                  ),
                ),
                child: Text(Formatters.data(valor), style: InputStyles.textoCampo),
              ),
            ),
          ),
        ],
      );
}
