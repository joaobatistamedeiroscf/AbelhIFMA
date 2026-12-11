import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../servico_lembretes.dart';

/// [ServicoLembretes] com notificações locais reais (flutter_local_notifications).
///
/// Funciona no Android e no iOS. Na web e no desktop todos os métodos
/// retornam sem fazer nada, para o app seguir funcionando sem erro.
class LembretesLocais implements ServicoLembretes {
  LembretesLocais([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _iniciado;

  static const _canal = AndroidNotificationDetails(
    'lembretes_tarefas',
    'Lembretes de tarefas',
    channelDescription: 'Avisos no dia das tarefas do AbelhIFMA',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _detalhes = NotificationDetails(
    android: _canal,
    iOS: DarwinNotificationDetails(),
  );

  /// Apenas Android e iOS têm notificações agendadas configuradas no app.
  static bool get suportado =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> inicializar() async => _garantirInicio();

  Future<bool> _garantirInicio() => _iniciado ??= _iniciar();

  Future<bool> _iniciar() async {
    if (!suportado) return false;
    try {
      // Os horários são convertidos para UTC antes de agendar (veja
      // [agendar]), então basta o banco de fusos com UTC carregado.
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // A permissão é pedida depois, em [pedirPermissao].
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      return true;
    } catch (erro) {
      debugPrint('Lembretes indisponíveis: $erro');
      return false;
    }
  }

  @override
  Future<bool> pedirPermissao() async {
    if (!await _garantirInicio()) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) return await android.requestNotificationsPermission() ?? false;
      final ios = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
      }
    } catch (erro) {
      debugPrint('Não foi possível pedir a permissão de notificação: $erro');
    }
    return false;
  }

  @override
  Future<void> agendar({
    required String chave,
    required String titulo,
    required String corpo,
    required DateTime quando,
  }) async {
    if (!await _garantirInicio()) return;
    // O instante é o mesmo em qualquer fuso: converte o horário local do
    // aparelho para UTC e agenda nesse instante exato.
    final instante = tz.TZDateTime.from(quando, tz.UTC);
    if (!instante.isAfter(tz.TZDateTime.now(tz.UTC))) return;
    try {
      await _plugin.zonedSchedule(
        id: idDaNotificacao(chave),
        title: titulo,
        body: corpo,
        scheduledDate: instante,
        notificationDetails: _detalhes,
        // Lembrete do dia não precisa de alarme exato (dispensa a
        // permissão SCHEDULE_EXACT_ALARM do Android 14+).
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: chave,
      );
    } catch (erro) {
      debugPrint('Não foi possível agendar o lembrete: $erro');
    }
  }

  @override
  Future<void> cancelar(String chave) async {
    if (!await _garantirInicio()) return;
    try {
      await _plugin.cancel(id: idDaNotificacao(chave));
    } catch (erro) {
      debugPrint('Não foi possível cancelar o lembrete: $erro');
    }
  }

  @override
  Future<void> cancelarTodos() async {
    if (!await _garantirInicio()) return;
    try {
      await _plugin.cancelAll();
    } catch (erro) {
      debugPrint('Não foi possível cancelar os lembretes: $erro');
    }
  }
}
