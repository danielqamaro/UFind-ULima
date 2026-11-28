import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'app/app_dependencies.dart';

export 'app.dart' show LostFoundApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final dependencias = await AppDependencies.cargar();
  runApp(UFindRoot(dependencias: dependencias));
}