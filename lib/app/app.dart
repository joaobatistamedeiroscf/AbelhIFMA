import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../data/app_scope.dart';
import '../data/app_store.dart';
import 'routes/app_router.dart';
import 'routes/app_routes.dart';

class AbelhIFMA extends StatefulWidget {
  const AbelhIFMA({super.key, required this.store, this.initialRoute = AppRoutes.splash});

  /// Estado do app. Em `main.dart` usa o Firebase; nos testes,
  /// `AppStore.demonstracao()` (tudo em memória).
  final AppStore store;

  /// Rota inicial (os testes começam direto no login ou na home).
  final String initialRoute;

  @override
  State<AbelhIFMA> createState() => _AbelhIFMAState();
}

class _AbelhIFMAState extends State<AbelhIFMA> {
  final _mensagens = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<String>? _erros;

  @override
  void initState() {
    super.initState();
    // Falhas de gravação/leitura do banco aparecem em qualquer tela.
    _erros = widget.store.erros.listen(
      (mensagem) => _mensagens.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(mensagem),
            backgroundColor: AppColors.erro,
          ),
        ),
    );
  }

  @override
  void dispose() {
    _erros?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
        store: widget.store,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'AbelhIFMA',
          // Calendários, seletor de hora e textos do Material em português.
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTheme.light,
          scaffoldMessengerKey: _mensagens,
          initialRoute: widget.initialRoute,
          onGenerateRoute: AppRouter.onGenerateRoute,
          // Evita que '/home' gere também a rota '/' (splash) por baixo.
          onGenerateInitialRoutes: (rota) => [
            AppRouter.onGenerateRoute(RouteSettings(name: rota)),
          ],
        ),
      );
}
