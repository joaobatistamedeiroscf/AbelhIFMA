import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';

/// Calendário mensal que marca com um ponto os dias que têm algo agendado
/// (usado na agenda de tarefas).
///
/// [marcadosNoMes] devolve os dias marcados do mês exibido.
class CalendarioMensal extends StatefulWidget {
  const CalendarioMensal({
    super.key,
    required this.selecionado,
    required this.onSelecionar,
    required this.marcadosNoMes,
    this.hoje,
  });

  final DateTime? selecionado;
  final ValueChanged<DateTime> onSelecionar;
  final Set<int> Function(DateTime mes) marcadosNoMes;
  final DateTime? hoje;

  @override
  State<CalendarioMensal> createState() => _CalendarioMensalState();
}

class _CalendarioMensalState extends State<CalendarioMensal> {
  static const _diasDaSemana = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  late DateTime _mes = _primeiroDia(widget.selecionado ?? widget.hoje ?? DateTime.now());

  static DateTime _primeiroDia(DateTime data) => DateTime(data.year, data.month);

  void _mudarMes(int delta) =>
      setState(() => _mes = DateTime(_mes.year, _mes.month + delta));

  bool _mesmoDia(DateTime? a, DateTime b) =>
      a != null && a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final hoje = widget.hoje ?? DateTime.now();
    final marcados = widget.marcadosNoMes(_mes);
    final diasNoMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    // Domingo na primeira coluna (weekday: segunda = 1 ... domingo = 7).
    final vaziosNoInicio = _mes.weekday % 7;
    final titulo = '${Formatters.mesExtenso(_mes)} de ${_mes.year}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Mês anterior',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _mudarMes(-1),
            ),
            Expanded(
              child: Text(
                '${titulo[0].toUpperCase()}${titulo.substring(1)}',
                textAlign: TextAlign.center,
                style: AppTextStyles.cardTitle,
              ),
            ),
            IconButton(
              tooltip: 'Próximo mês',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _mudarMes(1),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
          children: [
            for (final dia in _diasDaSemana)
              Center(
                child: Text(
                  dia,
                  style: AppTextStyles.label.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            for (var i = 0; i < vaziosNoInicio; i++) const SizedBox.shrink(),
            for (var dia = 1; dia <= diasNoMes; dia++)
              _Dia(
                data: DateTime(_mes.year, _mes.month, dia),
                selecionado: _mesmoDia(widget.selecionado, DateTime(_mes.year, _mes.month, dia)),
                hoje: _mesmoDia(hoje, DateTime(_mes.year, _mes.month, dia)),
                marcado: marcados.contains(dia),
                onTap: () => widget.onSelecionar(DateTime(_mes.year, _mes.month, dia)),
              ),
          ],
        ),
      ],
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia({
    required this.data,
    required this.selecionado,
    required this.hoje,
    required this.marcado,
    required this.onTap,
  });

  final DateTime data;
  final bool selecionado;
  final bool hoje;
  final bool marcado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionado,
      label: '${Formatters.data(data)}${marcado ? ', com tarefas' : ''}',
      excludeSemantics: true,
      child: Material(
        color: selecionado ? AppColors.amarelo : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          side: hoje && !selecionado
              ? const BorderSide(color: AppColors.verde)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.small),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${data.day}',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontSize: 13,
                  height: 1.1,
                  color: AppColors.carvao,
                  fontWeight: selecionado || hoje ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: marcado
                      ? (selecionado ? AppColors.carvao : AppColors.verde)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
