import '../models/modelos.dart';

// ============================================================
//  PUERTOS
//  Son los "enchufes" por donde la app guarda datos e inicia sesión.
//  datos.dart solo conoce estas interfaces; no sabe si detrás hay Firebase o
//  nada. Así las pruebas corren sin internet (usan las versiones "Local") y la
//  app real usa Firestore y Firebase Auth (ver almacen_firestore.dart y
//  autenticacion_firebase.dart). Es la misma idea del PuertoPush de loteria_push.
// ============================================================

// Quién guarda los datos
abstract class Almacen {
  // Guarda (o actualiza) un documento de una colección
  void guardar(String coleccion, String id, Map<String, dynamic> datos);

  // Borra un documento
  void borrar(String coleccion, String id);

  // Número del siguiente pedido. Lo reparte la nube para que no se repita
  // aunque dos negocios pidan al mismo tiempo. Falla si no hay internet.
  Future<int> siguienteNumeroPedido();

  // Empieza a recibir los datos del usuario que acaba de iniciar sesión
  Future<void> abrirSesion(Usuario u);

  // Deja de recibir datos y limpia lo que había en memoria
  Future<void> cerrarSesion(Usuario u);
}

// Quién valida correo y contraseña.
// Las dos funciones devuelven (mensaje de error, usuario): si algo sale mal el
// error trae el mensaje y el usuario es null.
abstract class Autenticacion {
  Future<(String?, Usuario?)> entrar(String correo, String password);

  // Crea la cuenta. A los proveedores también les pone su código.
  Future<(String?, Usuario?)> crearCuenta(Usuario perfil, String password);

  // Si ya había una sesión abierta (al volver a abrir la app), la recupera
  Future<Usuario?> sesionGuardada();

  Future<void> salir();
}

// ------------------------------------------------------------
//  Versiones locales: todo en memoria. Son las que usan las pruebas.
// ------------------------------------------------------------

class AlmacenLocal implements Almacen {
  int _contadorPedido = 0;

  @override
  void guardar(String coleccion, String id, Map<String, dynamic> datos) {}

  @override
  void borrar(String coleccion, String id) {}

  @override
  Future<int> siguienteNumeroPedido() async => ++_contadorPedido;

  @override
  Future<void> abrirSesion(Usuario u) async {}

  @override
  Future<void> cerrarSesion(Usuario u) async {}
}

class AutenticacionLocal implements Autenticacion {
  // La lista de usuarios de datos.dart (se la pasan al crear esta clase)
  final List<Usuario> usuarios;
  AutenticacionLocal(this.usuarios);

  @override
  Future<(String?, Usuario?)> entrar(String correo, String password) async {
    for (var u in usuarios) {
      if (u.correo == correo) {
        if (u.password != password) break;
        if (!u.activo) return ('Tu cuenta está suspendida.', null);
        return (null, u);
      }
    }
    return ('Correo o contraseña incorrectos.', null);
  }

  @override
  Future<(String?, Usuario?)> crearCuenta(
      Usuario perfil, String password) async {
    if (usuarios.any((u) => u.correo == perfil.correo)) {
      return ('Ya existe una cuenta con ese correo.', null);
    }
    perfil.password = password;
    if (perfil.rol == 'proveedor') {
      int n = usuarios.where((u) => u.rol == 'proveedor').length + 1;
      String codigo = 'PROV${n.toString().padLeft(2, '0')}';
      // si ya existe, se sigue subiendo el número
      while (usuarios.any((u) => u.codigo == codigo)) {
        n++;
        codigo = 'PROV${n.toString().padLeft(2, '0')}';
      }
      perfil.codigo = codigo;
    }
    usuarios.add(perfil);
    return (null, perfil);
  }

  @override
  Future<Usuario?> sesionGuardada() async => null;

  @override
  Future<void> salir() async {}
}
