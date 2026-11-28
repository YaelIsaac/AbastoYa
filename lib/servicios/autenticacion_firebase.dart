import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/modelos.dart';
import 'puertos.dart';

// ============================================================
//  AUTENTICACIÓN CON FIREBASE
//  Firebase Auth guarda el correo y la contraseña (cifrada, nosotros nunca la
//  vemos). El perfil (nombre, empresa, rol...) vive en Firestore, en
//  usuarios/{correo}.
// ============================================================

class AutenticacionFirebase implements Autenticacion {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AutenticacionFirebase({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  @override
  Future<(String?, Usuario?)> entrar(String correo, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: correo, password: password);
    } on FirebaseAuthException catch (e) {
      return (_mensaje(e), null);
    } catch (e) {
      return ('No se pudo iniciar sesión. Intenta de nuevo.', null);
    }
    return _cargarPerfil(correo);
  }

  @override
  Future<(String?, Usuario?)> crearCuenta(
      Usuario perfil, String password) async {
    User? nuevo;
    try {
      var cred = await _auth.createUserWithEmailAndPassword(
          email: perfil.correo, password: password);
      nuevo = cred.user;
    } on FirebaseAuthException catch (e) {
      return (_mensaje(e), null);
    } catch (e) {
      return ('No se pudo crear la cuenta. Intenta de nuevo.', null);
    }

    try {
      if (perfil.rol == 'proveedor') {
        perfil.codigo = await _siguienteCodigo();
      }
      await _db.collection('usuarios').doc(perfil.correo).set(perfil.aMapa());
    } catch (e) {
      // Si no se pudo guardar el perfil, se borra la cuenta para poder
      // intentarlo otra vez con el mismo correo.
      try {
        await nuevo?.delete();
      } catch (_) {}
      return ('No se pudo guardar tu perfil. Revisa tu conexión.', null);
    }

    // Correo de verificación (si falla no pasa nada, se puede pedir después)
    try {
      await nuevo?.sendEmailVerification();
    } catch (_) {}
    return (null, perfil);
  }

  // Si al abrir la app ya había una sesión, la recupera sin pedir contraseña
  @override
  Future<Usuario?> sesionGuardada() async {
    User? u = _auth.currentUser;
    // Al arrancar, Firebase tarda un momento en leer la sesión guardada
    u ??= await _auth
        .authStateChanges()
        .first
        .timeout(const Duration(seconds: 3), onTimeout: () => null);
    if (u == null || u.email == null) return null;
    var (error, perfil) = await _cargarPerfil(u.email!.toLowerCase());
    return error == null ? perfil : null;
  }

  @override
  Future<void> salir() => _auth.signOut();

  // Lee usuarios/{correo} (y cobros/{correo} si es proveedor)
  Future<(String?, Usuario?)> _cargarPerfil(String correo) async {
    try {
      var doc = await _db.collection('usuarios').doc(correo).get();
      Map<String, dynamic>? m = doc.data();
      if (m == null) {
        await _auth.signOut();
        return ('Tu cuenta no tiene perfil. Pide ayuda al administrador.', null);
      }
      Usuario u = usuarioDeMapa(m);
      if (!u.activo) {
        await _auth.signOut();
        return ('Tu cuenta está suspendida.', null);
      }
      if (u.rol == 'proveedor') {
        var cobro = await _db.collection('cobros').doc(correo).get();
        if (cobro.data() != null) u.leerCobro(cobro.data()!);
      }
      return (null, u);
    } catch (e) {
      return ('No se pudo cargar tu perfil. Revisa tu conexión.', null);
    }
  }

  // PROV01, PROV02... repartidos por la nube para que no se repitan
  Future<String> _siguienteCodigo() async {
    var ref = _db.collection('contadores').doc('proveedores');
    int n = await _db.runTransaction<int>((t) async {
      var doc = await t.get(ref);
      int actual = (doc.data()?['valor'] as num?)?.toInt() ?? 0;
      t.set(ref, {'valor': actual + 1});
      return actual + 1;
    });
    return 'PROV${n.toString().padLeft(2, '0')}';
  }

  String _mensaje(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'Correo o contraseña incorrectos.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con ese correo.';
      case 'weak-password':
        return 'La contraseña es muy débil (mínimo 6 caracteres).';
      case 'user-disabled':
        return 'Tu cuenta está suspendida.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos y vuelve a intentar.';
      case 'network-request-failed':
        return 'Sin conexión a internet.';
      default:
        return 'No se pudo completar la acción (${e.code}).';
    }
  }
}
