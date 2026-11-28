import 'package:flutter/material.dart';

import '../datos.dart';

// Para que una pantalla se actualice sola cuando llegan datos nuevos de la nube
// (por ejemplo, un pedido nuevo o un cambio de estado hecho desde otro celular).
//
// Se usa agregando "with EscuchaDatos<NombreDeLaPantalla>" al State:
//
//   class _InventoryScreenState extends State<InventoryScreen>
//       with EscuchaDatos<InventoryScreen> { ... }
//
// No hace falta tocar nada más: ya avisa con setState cuando cambian los datos.
mixin EscuchaDatos<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    datosCambiaron.addListener(_alCambiar);
  }

  @override
  void dispose() {
    datosCambiaron.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() {
    if (mounted) setState(() {});
  }
}
