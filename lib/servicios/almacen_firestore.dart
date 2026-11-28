import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../datos.dart';
import 'notificaciones.dart';

// ============================================================
//  ALMACÉN CON FIRESTORE
//  - guardar / borrar: escriben en la nube (Firestore guarda una copia en el
//    celular, así que también funciona sin internet y se sube después).
//  - abrirSesion: se "suscribe" a los datos del usuario. Cada vez que algo
//    cambia en la nube, Firestore avisa y aquí se actualizan las listas de
//    datos.dart (las mismas que leen las pantallas).
// ============================================================

class AlmacenFirestore implements Almacen {
  final FirebaseFirestore _db;
  final Notificaciones? notificaciones;

  // Todas las suscripciones abiertas (para cancelarlas al cerrar sesión)
  final List<StreamSubscription> _subs = [];
  // Suscripciones por proveedor (cobros y catálogo de cada proveedor vinculado)
  final Map<String, List<StreamSubscription>> _porProveedor = {};

  AlmacenFirestore({FirebaseFirestore? db, this.notificaciones})
      : _db = db ?? FirebaseFirestore.instance;

  @override
  void guardar(String coleccion, String id, Map<String, dynamic> datos) {
    // No se espera la respuesta: si no hay internet, Firestore lo sube cuando
    // vuelva. Solo se anota el error si la nube lo rechaza.
    _db
        .collection(coleccion)
        .doc(id)
        .set(datos, SetOptions(merge: true))
        .catchError((Object e) => _avisarError('guardar $coleccion/$id', e));
  }

  @override
  void borrar(String coleccion, String id) {
    _db
        .collection(coleccion)
        .doc(id)
        .delete()
        .catchError((Object e) => _avisarError('borrar $coleccion/$id', e));
  }

  void _avisarError(String que, Object e) {
    debugPrint('Firestore: no se pudo $que -> $e');
  }

  // El número de pedido sube de uno en uno. Se hace en una "transacción" para
  // que dos pedidos al mismo tiempo no reciban el mismo número.
  @override
  Future<int> siguienteNumeroPedido() {
    DocumentReference<Map<String, dynamic>> ref =
        _db.collection('contadores').doc('pedidos');
    return _db.runTransaction<int>((t) async {
      var doc = await t.get(ref);
      int actual = (doc.data()?['valor'] as num?)?.toInt() ?? 0;
      t.set(ref, {'valor': actual + 1});
      return actual + 1;
    }).timeout(const Duration(seconds: 15));
  }

  // ------------------------------------------------------------
  //  Suscripciones
  // ------------------------------------------------------------

  @override
  Future<void> abrirSesion(Usuario u) async {
    await _cancelarTodo();
    _vaciarListas(conservar: u);

    String yo = u.correo;
    if (u.rol == 'admin') {
      _escuchar<Usuario>(_db.collection('usuarios'), usuarios,
          (id, m) => usuarioDeMapa(m), (x) => x.correo, (a, b) => a.copiarDe(b));
      _escuchar<Pedido>(_db.collection('pedidos'), pedidos, pedidoDeMapa,
          (x) => x.id, (a, b) => a.copiarDe(b));
      _escuchar<Producto>(_db.collection('productos'), productos,
          productoDeMapa, (x) => x.id, (a, b) => a.copiarDe(b));
      _escuchar<Vinculo>(_db.collection('vinculos'), vinculos,
          (id, m) => vinculoDeMapa(m), (x) => x.id, (a, b) => a.copiarDe(b));
      _escuchar<Abono>(_db.collection('abonos'), abonos, abonoDeMapa,
          (x) => x.id, (a, b) => a.copiarDe(b));
    } else if (u.rol == 'proveedor') {
      _escucharMiUsuario(u);
      _escucharMiCobro(u);
      // Los negocios (para ver sus datos y agregarlos)
      _escuchar<Usuario>(
          _db.collection('usuarios').where('rol', isEqualTo: 'negocio'),
          usuarios,
          (id, m) => usuarioDeMapa(m),
          (x) => x.correo,
          (a, b) => a.copiarDe(b));
      _escuchar<ItemCatalogo>(
          _db.collection('catalogo').where('proveedor', isEqualTo: yo),
          catalogo,
          itemCatalogoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Vinculo>(
          _db.collection('vinculos').where('proveedor', isEqualTo: yo),
          vinculos,
          (id, m) => vinculoDeMapa(m),
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Invitacion>(
          _db.collection('invitaciones').where('proveedor', isEqualTo: yo),
          invitaciones,
          (id, m) => invitacionDeMapa(m),
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Pedido>(
          _db.collection('pedidos').where('proveedor', isEqualTo: yo),
          pedidos,
          pedidoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Abono>(
          _db.collection('abonos').where('proveedor', isEqualTo: yo),
          abonos,
          abonoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
    } else {
      // negocio
      _escucharMiUsuario(u);
      // Los proveedores (para poder pedir que te acepten)
      _escuchar<Usuario>(
          _db.collection('usuarios').where('rol', isEqualTo: 'proveedor'),
          usuarios,
          (id, m) => usuarioDeMapa(m),
          (x) => x.correo,
          (a, b) => a.copiarDe(b));
      _escuchar<Producto>(
          _db.collection('productos').where('dueno', isEqualTo: yo),
          productos,
          productoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Movimiento>(
          _db.collection('movimientos').where('dueno', isEqualTo: yo),
          movimientos,
          movimientoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Vinculo>(
          _db.collection('vinculos').where('negocio', isEqualTo: yo),
          vinculos,
          (id, m) => vinculoDeMapa(m),
          (x) => x.id,
          (a, b) => a.copiarDe(b),
          alCambiar: _sincronizarProveedores);
      _escuchar<Invitacion>(
          _db.collection('invitaciones').where('correo', isEqualTo: yo),
          invitaciones,
          (id, m) => invitacionDeMapa(m),
          (x) => x.id,
          (a, b) => a.copiarDe(b),
          alCambiar: _aceptarInvitaciones);
      _escuchar<Pedido>(
          _db.collection('pedidos').where('negocio', isEqualTo: yo),
          pedidos,
          pedidoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
      _escuchar<Abono>(
          _db.collection('abonos').where('negocio', isEqualTo: yo),
          abonos,
          abonoDeMapa,
          (x) => x.id,
          (a, b) => a.copiarDe(b));
    }

    await notificaciones?.registrarToken(yo);
  }

  @override
  Future<void> cerrarSesion(Usuario u) async {
    await notificaciones?.quitarToken();
    await _cancelarTodo();
    _vaciarListas(conservar: null);
  }

  Future<void> _cancelarTodo() async {
    for (var s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    for (var lista in _porProveedor.values) {
      for (var s in lista) {
        await s.cancel();
      }
    }
    _porProveedor.clear();
  }

  void _vaciarListas({required Usuario? conservar}) {
    usuarios.clear();
    if (conservar != null) usuarios.add(conservar);
    productos.clear();
    movimientos.clear();
    catalogo.clear();
    vinculos.clear();
    invitaciones.clear();
    pedidos.clear();
    abonos.clear();
  }

  // Escucha una consulta y mantiene "lista" igual que la nube.
  //  - crear: arma el objeto desde el mapa
  //  - idDe: cómo saber el id de un objeto de la lista
  //  - copiar: pasa los datos nuevos al objeto que ya existe (sin reemplazarlo,
  //    así las pantallas que lo tienen en la mano ven el cambio)
  void _escuchar<T>(
    Query<Map<String, dynamic>> consulta,
    List<T> lista,
    T Function(String id, Map<String, dynamic> datos) crear,
    String Function(T) idDe,
    void Function(T actual, T nuevo) copiar, {
    void Function()? alCambiar,
  }) {
    var sub = consulta.snapshots().listen((snap) {
      for (var cambio in snap.docChanges) {
        String id = cambio.doc.id;
        if (cambio.type == DocumentChangeType.removed) {
          lista.removeWhere((x) => idDe(x) == id);
          continue;
        }
        Map<String, dynamic> datos = cambio.doc.data() ?? {};
        T nuevo = crear(id, datos);
        int i = lista.indexWhere((x) => idDe(x) == id);
        if (i >= 0) {
          copiar(lista[i], nuevo);
        } else {
          lista.add(nuevo);
        }
      }
      datosCambiaron.value++;
      alCambiar?.call();
    }, onError: (Object e) => _avisarError('escuchar', e));
    _subs.add(sub);
  }

  // Mi propio perfil: se mantiene al día (por ejemplo si el admin me suspende)
  void _escucharMiUsuario(Usuario u) {
    var sub = _db.collection('usuarios').doc(u.correo).snapshots().listen(
        (doc) {
      Map<String, dynamic>? m = doc.data();
      if (m == null) return;
      u.copiarDe(usuarioDeMapa(m));
      datosCambiaron.value++;
    }, onError: (Object e) => _avisarError('escuchar mi perfil', e));
    _subs.add(sub);
  }

  // Los datos de transferencia del proveedor
  void _escucharMiCobro(Usuario u) {
    var sub = _db.collection('cobros').doc(u.correo).snapshots().listen((doc) {
      Map<String, dynamic>? m = doc.data();
      if (m == null) return;
      u.leerCobro(m);
      datosCambiaron.value++;
    }, onError: (Object e) => _avisarError('escuchar mi cobro', e));
    _subs.add(sub);
  }

  // Un negocio solo puede leer el catálogo y los datos de cobro de los
  // proveedores con los que ya está vinculado (activo). Cuando cambian los
  // vínculos se abren o cierran esas suscripciones.
  void _sincronizarProveedores() {
    Set<String> activos = vinculos
        .where((v) => v.estado == 'activo')
        .map((v) => v.proveedor)
        .toSet();

    // cerrar los que ya no están activos
    for (var prov in _porProveedor.keys.toList()) {
      if (!activos.contains(prov)) {
        for (var s in _porProveedor[prov]!) {
          s.cancel();
        }
        _porProveedor.remove(prov);
        catalogo.removeWhere((c) => c.proveedor == prov);
      }
    }

    // abrir los nuevos
    for (var prov in activos) {
      if (_porProveedor.containsKey(prov)) continue;
      var subs = <StreamSubscription>[];

      subs.add(_db
          .collection('catalogo')
          .where('proveedor', isEqualTo: prov)
          .snapshots()
          .listen((snap) {
        for (var cambio in snap.docChanges) {
          String id = cambio.doc.id;
          if (cambio.type == DocumentChangeType.removed) {
            catalogo.removeWhere((x) => x.id == id);
            continue;
          }
          ItemCatalogo nuevo = itemCatalogoDeMapa(id, cambio.doc.data() ?? {});
          int i = catalogo.indexWhere((x) => x.id == id);
          if (i >= 0) {
            catalogo[i].copiarDe(nuevo);
          } else {
            catalogo.add(nuevo);
          }
        }
        datosCambiaron.value++;
      }, onError: (Object e) => _avisarError('escuchar catálogo', e)));

      subs.add(_db.collection('cobros').doc(prov).snapshots().listen((doc) {
        Map<String, dynamic>? m = doc.data();
        if (m == null) return;
        int i = usuarios.indexWhere((x) => x.correo == prov);
        if (i >= 0) usuarios[i].leerCobro(m);
        datosCambiaron.value++;
      }, onError: (Object e) => _avisarError('escuchar cobro', e)));

      _porProveedor[prov] = subs;
    }
  }

  // Si un proveedor invitó a este correo antes de que tuviera cuenta, al
  // entrar (con el correo verificado) se crea el vínculo y se borra la
  // invitación. Se pide el correo verificado para que nadie pueda "colarse"
  // registrándose con un correo que no es suyo.
  bool _aceptando = false;
  Future<void> _aceptarInvitaciones() async {
    if (_aceptando || invitaciones.isEmpty) return;
    User? yo = FirebaseAuth.instance.currentUser;
    if (yo == null) return;
    _aceptando = true;
    try {
      if (!yo.emailVerified) {
        await yo.reload();
        yo = FirebaseAuth.instance.currentUser;
        if (yo == null || !yo.emailVerified) return;
      }
      for (var inv in invitaciones.toList()) {
        Vinculo v = Vinculo(
            proveedor: inv.proveedor,
            negocio: inv.correo,
            estado: 'activo',
            notas: inv.notas);
        await _db
            .collection('vinculos')
            .doc(v.id)
            .set(v.aMapa(), SetOptions(merge: true));
        await _db.collection('invitaciones').doc(inv.id).delete();
      }
    } catch (e) {
      _avisarError('aceptar invitaciones', e);
    } finally {
      _aceptando = false;
    }
  }
}
