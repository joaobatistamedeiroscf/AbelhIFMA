import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/tom_visual.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/app_scope.dart';
import '../../../data/app_store.dart';
import '../../../data/models/models.dart';
import '../../../shared/mixins/preencher_formulario.dart';
import '../../../shared/widgets/inputs/input_styles.dart';
import '../../../shared/widgets/widgets.dart';

/// Preferências gravadas em `usuarios/{uid}`: horário dos lembretes,
/// unidade padrão de produção e tipo de criação.
class PreferenciasScreen extends StatefulWidget {
  const PreferenciasScreen({super.key});

  @override
  State<PreferenciasScreen> createState() => _PreferenciasScreenState();
}

class _PreferenciasScreenState extends State<PreferenciasScreen>
    with PreencherFormulario<PreferenciasScreen> {
  final _formKey = GlobalKey<FormState>();
  late Preferencias _preferencias;

  @override
  void preencher(AppStore store) => _preferencias = store.preferencias;

  Future<void> _escolherHorario() async {
    final escolhido = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _preferencias.horaLembrete,
        minute: _preferencias.minutoLembrete,
      ),
      helpText: 'Horário dos lembretes',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (escolhido == null || !mounted) return;
    setState(() {
      _preferencias = _preferencias.copyWith(
        horaLembrete: escolhido.hour,
        minutoLembrete: escolhido.minute,
      );
    });
  }

  void _salvar() {
    AppScope.read(context).salvarPreferencias(_preferencias);
    AppFeedback.sucesso(context, 'Preferências salvas.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final horario = Formatters.hora(_preferencias.horaLembrete, _preferencias.minutoLembrete);
    return TelaFormulario(
      titulo: 'Preferências',
      subtitulo: 'Configurações da sua conta',
      formKey: _formKey,
      children: [
        const TituloSecao('Lembretes de tarefas'),
        RotuloCampoPreferencia(
          rotulo: 'Horário padrão',
          descricao: 'Os lembretes chegam no dia da tarefa, neste horário.',
          child: Semantics(
            button: true,
            label: 'Horário padrão dos lembretes: $horario',
            child: InkWell(
              key: const ValueKey('horario-lembrete'),
              borderRadius: BorderRadius.circular(8),
              onTap: _escolherHorario,
              child: InputDecorator(
                decoration: InputStyles.compacto(
                  suffixIcon: const Icon(
                    Icons.schedule,
                    size: 18,
                    color: AppColors.textoSecundario,
                  ),
                ),
                child: Text(horario, style: InputStyles.textoCampo),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const TituloSecao('Produção'),
        CampoSelecao<String>(
          rotulo: 'Unidade padrão',
          opcoes: Preferencias.unidadesValidas,
          valor: _preferencias.unidadeProducao,
          onChanged: (v) {
            if (v != null) {
              setState(() => _preferencias = _preferencias.copyWith(unidadeProducao: v));
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        const TituloSecao('Tipo de criação'),
        Text(
          'Esconde o que não se aplica, como o tipo de criatório e os filtros.',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: AppSpacing.sm),
        ChipsSelecao<TipoCriacao>(
          opcoes: TipoCriacao.values,
          selecionado: _preferencias.tipoCriacao,
          rotuloDe: (t) => t.rotulo,
          corSelecionado: AppColors.verde,
          onChanged: (t) => setState(() => _preferencias = _preferencias.copyWith(tipoCriacao: t)),
        ),
        const SizedBox(height: AppSpacing.sm),
        InfoBanner(
          icone: Icons.hive_outlined,
          tom: TomVisual.verde,
          texto: _preferencias.tipoCriacao.descricao,
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(rotulo: 'Salvar preferências', onPressed: _salvar),
      ],
    );
  }
}

/// Rótulo e descrição acima de um controle de preferência.
class RotuloCampoPreferencia extends StatelessWidget {
  const RotuloCampoPreferencia({
    super.key,
    required this.rotulo,
    required this.child,
    this.descricao,
  });

  final String rotulo;
  final String? descricao;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RotuloCampo(rotulo),
          child,
          if (descricao != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(descricao!, style: AppTextStyles.caption),
            ),
        ],
      );
}
