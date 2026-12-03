import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'data/app_store.dart';
import 'data/services/firebase/firebase_auth_service.dart';
import 'data/services/firebase/firestore_banco_de_dados.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Conecta ao projeto do Firebase configurado por `flutterfire configure`.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final store = AppStore(
    auth: FirebaseAuthService(),
    banco: FirestoreBancoDeDados(),
  );

  runApp(AbelhIFMA(store: store));
}
