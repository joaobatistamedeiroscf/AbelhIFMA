import 'package:flutter/material.dart';

import '../../../app/routes/app_navigation.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../data/app_scope.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/widgets.dart';

/// Central de notificações do sino do Início.
///
/// Os alertas são calculados a partir dos dados (`AppStore.alertas`):
/// colônias em Atenção ou Problema, tarefas atrasadas, tarefas de hoje e
/// colônias sem revisão há mais de 30 dias. Cada um abre a tela certa.
class NotificacoesScreen extends StatelessWidget {
  const NotificacoesScreen({super.key});

  static (IconData, TomVisual, String) _visual(TipoAlerta tipo) => switch (tipo) {
        TipoAlerta.coloniaComProblema => (
            Icons.warning_amber_rounded,
            TomVisual.vermelho,
            'Colônias que precisam de atenção',
          ),
        TipoAlerta.tarefaAtrasada => (Icons.event_busy_outlined, TomVisual.vermelho, 'Tarefas atrasadas'),
        TipoAlerta.tarefaHoje => (Icons.today_outlined, TomVisual.amarelo, 'Tarefas de hoje'),
        TipoAlerta.coloniaSemRevisao => (
            Icons.fact_check_outlined,
            TomVisual.cinza,
            'Colônias sem revisão há mais de 30 dias',
          ),
      };

  void _abrir(BuildContext context, Alerta alerta) {
    if (alerta.coloniaId != null) {
      context.abrirNaAba(AppRoutes.coloniaDetalhes, argumentos: alerta.coloniaId);
    } else if (alerta.tarefaId != null) {
      context.abrirTelaCheia(AppRoutes.editarTarefa, argumentos: alerta.tarefaId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alertas = AppScope.of(context).alertas;
    final grupos = <TipoAlerta, List<Alerta>>{};
    for (final a in alertas) {
      grupos.putIfAbsent(a.tipo, () => []).add(a);
    }

    return Scaffold(
      appBar: AppHeader.voltar(
        titulo: 'Notificações',
        subtitulo: alertas.isEmpty
            ? 'Tudo em dia'
            : '${alertas.length} ${alertas.length == 1 ? 'alerta' : 'alertas'}',
      ),
      body: alertas.isEmpty
          ? const SuccessState(
              icone: Icons.notifications_none,
              titulo: 'Nenhum alerta no momento.',
              mensagem: 'Colônias, revisões e tarefas estão em dia.',
            )
          : PageBody(
              children: [
                for (final grupo in grupos.entries) ...[
                  TituloSecao(_visual(grupo.key).$3),
                  CardListaPontuada(
                    itens: [
                      for (final alerta in grupo.value)
                        ItemPontuado(
                          corPonto: _visual(alerta.tipo).$2.destaque,
                          titulo: alerta.titulo,
                          subtitulo: alerta.descricao,
                          trailing: Icon(
                            _visual(alerta.tipo).$1,
                            size: 20,
                            color: _visual(alerta.tipo).$2.destaque,
                          ),
                          onTap: () => _abrir(context, alerta),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
    );
  }
}
