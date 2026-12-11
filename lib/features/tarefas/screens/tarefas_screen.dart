import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/app_scope.dart';
import '../../../shared/widgets/widgets.dart';

enum _FiltroTarefa { todas, pendentes, concluidas }

/// 18 — Tarefas.
///
/// O calendário do cabeçalho abre a agenda mensal (dias com tarefas
/// marcados); escolher um dia filtra a lista por essa data.
class TarefasScreen extends StatefulWidget {
  const TarefasScreen({super.key});

  @override
  State<TarefasScreen> createState() => _TarefasScreenState();
}

class _TarefasScreenState extends State<TarefasScreen> {
  _FiltroTarefa _filtro = _FiltroTarefa.todas;
  DateTime? _dia;

  String _rotulo(_FiltroTarefa f) => switch (f) {
        _FiltroTarefa.todas => 'Todas',
        _FiltroTarefa.pendentes => 'Pendentes',
        _FiltroTarefa.concluidas => 'Concluídas',
      };

  Future<void> _abrirAgenda() async {
    final store = AppScope.read(context);
    final escolhido = await AppBottomSheet.abrir<DateTime>(
      context,
      titulo: 'Agenda',
      subtitulo: 'Os dias com tarefas estão marcados. Toque em um dia para filtrar.',
      larguraMaxima: 420,
      builder: (contexto) => CalendarioMensal(
        selecionado: _dia,
        hoje: store.agora,
        marcadosNoMes: store.diasComTarefas,
        onSelecionar: (dia) => Navigator.of(contexto).pop(dia),
      ),
    );
    if (escolhido != null && mounted) setState(() => _dia = escolhido);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final base = _dia == null ? store.tarefas : store.tarefasDoDia(_dia!);
    final tarefas = base.where((t) => switch (_filtro) {
          _FiltroTarefa.todas => true,
          _FiltroTarefa.pendentes => !t.concluida,
          _FiltroTarefa.concluidas => t.concluida,
        }).toList();
    final semana = store.tarefasDaSemana;
    final pendentesSemana = semana.where((t) => !t.concluida).length;

    return Scaffold(
      appBar: AppHeader.logo(
        titulo: 'Tarefas',
        subtitulo: '$pendentesSemana ${pendentesSemana == 1 ? 'pendente' : 'pendentes'} nesta semana',
        acao: HeaderIconButton(
          icone: Icons.calendar_month_outlined,
          tooltip: 'Agenda',
          onPressed: _abrirAgenda,
        ),
      ),
      body: PageBody(
        children: [
          if (_dia != null) ...[
            ChipRemovivel(
              icone: Icons.event_outlined,
              rotulo: 'Dia ${Formatters.data(_dia!)} • ${Formatters.diaPorExtenso(_dia!)}',
              tooltipRemover: 'Limpar filtro de data',
              onRemover: () => setState(() => _dia = null),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          FiltroChips<_FiltroTarefa>(
            opcoes: _FiltroTarefa.values,
            selecionado: _filtro,
            rotuloDe: _rotulo,
            onChanged: (f) => setState(() => _filtro = f),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_dia == null) ...[
            ProgressoCard(
              titulo: 'Semana atual',
              concluidas: semana.where((t) => t.concluida).length,
              total: semana.length,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (tarefas.isEmpty)
            CardListaPontuada(
              itens: const [],
              vazio: _dia == null
                  ? 'Nenhuma tarefa neste filtro.'
                  : 'Nenhuma tarefa em ${Formatters.data(_dia!)}.',
            )
          else
            GradeResponsiva(
              children: [
                for (final t in tarefas)
                  TarefaCard(
                    key: ValueKey(t.id),
                    tarefa: t,
                    agora: store.agora,
                    subtitulo: store.criatorio(t.criatorioId)?.nome,
                    onAlternar: () => store.alternarTarefa(t.id),
                    onTap: () => context.abrirTelaCheia(AppRoutes.editarTarefa, argumentos: t.id),
                  ),
              ],
            ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            rotulo: '+ Nova tarefa',
            onPressed: () => context.abrirTelaCheia(AppRoutes.novaTarefa, argumentos: _dia),
          ),
        ],
      ),
    );
  }
}
