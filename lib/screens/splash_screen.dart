import 'package:flutter/material.dart';

import '../datos.dart';
import '../theme.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _arrancar();
  }

  // Espera 2 segundos (para que se vea el logo) y mientras revisa si ya había
  // una sesión iniciada. Si la había, entra directo; si no, va al login.
  Future<void> _arrancar() async {
    bool haySesion = false;
    try {
      var resultados = await Future.wait([
        restaurarSesion(),
        Future.delayed(const Duration(seconds: 2)),
      ]);
      haySesion = resultados[0] == true;
    } catch (e) {
      haySesion = false;
    }
    if (!mounted) return;
    if (haySesion) {
      irAlInicio(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: kRojo,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront, size: 100, color: Colors.white),
            SizedBox(height: 20),
            Text('AbastoYa',
                style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            SizedBox(height: 10),
            Text('Negocios y proveedores conectados',
                style: TextStyle(fontSize: 16, color: Colors.white70)),
            SizedBox(height: 40),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
