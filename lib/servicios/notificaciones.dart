import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/modelos.dart';
import '../theme.dart';

// ============================================================
//  NOTIFICACIONES
//  Hay dos tipos:
//   1) Push (llegan aunque la app esté cerrada): las manda el servidor de la
//      carpeta server/ cuando pasa algo (pedido nuevo, abono...). Para eso
//      este celular le deja su "token" en Firestore (colección tokens).
//      Con la app cerrada o en segundo plano, Android las muestra solo.
//      Con la app abierta, Firebase no las muestra, así que aquí se
//      muestran como notificación local.
//   2) Locales: las genera la propia app (stock bajo al registrar una salida).
// ============================================================

// Los dos canales (Android los agrupa así en Ajustes > Notificaciones)
const String canalPedidos = 'pedidos';
const String canalStock = 'stock';

class Notificaciones {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _db;

  String? _correo; // de quién es este celular ahora
  String? _token;
  bool _listo = false;
  StreamSubscription? _subRefresco;
  StreamSubscription? _subMensajes;

  Notificaciones({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  // Se llama una vez al abrir la app (main.dart)
  Future<void> iniciar() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      var android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        canalPedidos,
        'Pedidos y solicitudes',
        description: 'Avisos de pedidos, solicitudes y abonos',
        importance: Importance.high,
      ));
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        canalStock,
        'Stock bajo',
        description: 'Avisos de productos por debajo del mínimo',
        importance: Importance.high,
      ));

      // En Android 13 o más hay que pedir permiso para mostrar notificaciones
      await FirebaseMessaging.instance.requestPermission();

      // Mensaje que llega con la app abierta: se muestra como notificación local
      _subMensajes = FirebaseMessaging.onMessage.listen(_mostrarPush);
      // ignore: deprecated_member_use
      _subRefresco = FirebaseMessaging.instance.onTokenRefresh.listen((t) {
        _token = t;
        if (_correo != null) _guardarToken();
      });
      _listo = true;
    } catch (e) {
      // Sin Google Play Services (algunos emuladores) las notificaciones no
      // funcionan, pero el resto de la app sí.
      debugPrint('Notificaciones: no se pudieron iniciar -> $e');
    }
  }

  void liberar() {
    _subRefresco?.cancel();
    _subMensajes?.cancel();
  }

  // Al iniciar sesión: este celular queda registrado para recibir los avisos
  // de ese usuario.
  Future<void> registrarToken(String correo) async {
    _correo = correo;
    if (!_listo) return;
    try {
      // ignore: deprecated_member_use
      _token = await FirebaseMessaging.instance.getToken();
      await _guardarToken();
    } catch (e) {
      debugPrint('Notificaciones: no se pudo registrar el token -> $e');
    }
  }

  Future<void> _guardarToken() async {
    String? token = _token;
    String? correo = _correo;
    if (token == null || correo == null) return;
    await _db.collection('tokens').doc(token).set({
      'correo': correo,
      'plataforma': 'android',
      'actualizado': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Al cerrar sesión: este celular deja de recibir los avisos de ese usuario
  Future<void> quitarToken() async {
    String? token = _token;
    _correo = null;
    if (token == null) return;
    try {
      await _db.collection('tokens').doc(token).delete();
    } catch (e) {
      debugPrint('Notificaciones: no se pudo quitar el token -> $e');
    }
  }

  void _mostrarPush(RemoteMessage mensaje) {
    var n = mensaje.notification;
    if (n == null) return;
    _mostrar(
      mensaje.hashCode,
      n.title ?? 'AbastoYa',
      n.body ?? '',
      n.android?.channelId ?? canalPedidos,
    );
  }

  // Aviso local: un producto acaba de bajar del mínimo
  void avisarStockBajo(Producto p) {
    _mostrar(
      p.id.hashCode,
      'Stock bajo: ${p.nombre}',
      'Quedan ${fmtNum(p.cantidad)} ${p.unidad} (mínimo ${fmtNum(p.stockMinimo)}).',
      canalStock,
    );
  }

  void _mostrar(int id, String titulo, String texto, String canal) {
    if (!_listo) return;
    try {
      _plugin.show(
        id: id,
        title: titulo,
        body: texto,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            canal,
            canal == canalStock ? 'Stock bajo' : 'Pedidos y solicitudes',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Notificaciones: no se pudo mostrar -> $e');
    }
  }
}
