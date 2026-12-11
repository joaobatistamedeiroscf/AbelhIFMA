import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/app_store.dart';
import 'data/services/dispositivo/lembretes_locais.dart';
import 'data/services/firebase/firebase_auth_service.dart';
import 'data/services/firebase/firestore_banco_de_dados.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Conecta ao projeto do Firebase configurado por `flutterfire configure`.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Cache offline em todas as plataformas, inclusive na web (IndexedDB,
  // sincronizado entre abas). Precisa ser definido antes de qualquer leitura.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    webPersistentTabManager: WebPersistentMultipleTabManager(),
  );

  final lembretes = LembretesLocais();
  await lembretes.inicializar();

  final store = AppStore(
    auth: FirebaseAuthService(),
    banco: FirestoreBancoDeDados(),
    lembretes: lembretes,
  );

  runApp(AbelhIFMA(store: store));
}
