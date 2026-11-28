import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'datos.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'servicios/almacen_firestore.dart';
import 'servicios/autenticacion_firebase.dart';
import 'servicios/notificaciones.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

    // Notificaciones (push y locales)
    Notificaciones notificaciones = Notificaciones();
    await notificaciones.iniciar();

    // La app guarda en Firestore y valida con Firebase Auth
    almacen = AlmacenFirestore(notificaciones: notificaciones);
    autenticacion = AutenticacionFirebase();
    alStockBajo = notificaciones.avisarStockBajo;

    // Los usuarios de ejemplo ahora viven en Firebase (los crea server/semilla.js),
    // así que se quitan los que estaban escritos en el código.
    usuarios.clear();
  } catch (e) {
    // Si Firebase no arranca, la app sigue con los datos de ejemplo en memoria
    debugPrint('Firebase no se pudo iniciar: $e');
  }

  runApp(const AbastoYaApp());
}

class AbastoYaApp extends StatelessWidget {
  const AbastoYaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AbastoYa',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashScreen(),
    );
  }
}
