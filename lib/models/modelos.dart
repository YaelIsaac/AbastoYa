import 'dart:math';

import 'package:flutter/material.dart';

// Aquí están todas las clases (modelos) de la app.
// Cada una guarda los datos de algo: un usuario, un producto, un pedido...

// Identificador único para cualquier cosa que se guarde (producto, pedido...).
// Mezcla la hora con un número al azar, así no se repite aunque dos celulares
// creen cosas al mismo tiempo.
final Random _azar = Random();
int _contadorId = 0;

String nuevoId() {
  _contadorId++;
  return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_azar.nextInt(1 << 20).toRadixString(36)}$_contadorId';
}

// Los usuarios se identifican por su correo (no se repite).
class Usuario {
  String nombre;
  String empresa;
  String correo;
  String password;
  String rol; // 'admin', 'proveedor' o 'negocio'
  String telefono;
  String direccion;
  String giro; // qué productos maneja (proveedor)
  String codigo; // código del proveedor
  // Datos para transferencias (proveedor)
  String titular;
  String banco;
  String cuenta;
  String instrucciones;
  bool verificado;
  bool activo;

  Usuario({
    required this.nombre,
    required this.empresa,
    required this.correo,
    required this.password,
    required this.rol,
    this.telefono = '',
    this.direccion = '',
    this.giro = '',
    this.codigo = '',
    this.titular = '',
    this.banco = '',
    this.cuenta = '',
    this.instrucciones = '',
    this.verificado = false,
    this.activo = true,
  });

  String get titulo => empresa.isNotEmpty ? empresa : nombre;

  String get etiquetaRol {
    if (rol == 'admin') return 'Administrador';
    if (rol == 'proveedor') return 'Proveedor';
    return 'Negocio';
  }
}

// Producto del inventario de un negocio
class Producto {
  String id;
  String dueno; // correo del negocio dueño
  String nombre;
  String categoria;
  String unidad;
  String descripcion;
  String proveedor; // correo del proveedor (vacío si no tiene)
  double cantidad;
  double stockMinimo;

  Producto({
    required this.id,
    required this.dueno,
    required this.nombre,
    required this.categoria,
    required this.unidad,
    required this.cantidad,
    required this.stockMinimo,
    this.descripcion = '',
    this.proveedor = '',
  });

  bool get agotado => cantidad <= 0;
  bool get stockBajo => cantidad <= stockMinimo;

  String get estado {
    if (agotado) return 'Agotado';
    if (stockBajo) return 'Stock bajo';
    return 'En stock';
  }
}

// Una entrada o salida de inventario
class Movimiento {
  final String id;
  String dueno;
  String productoNombre;
  String unidad;
  bool esEntrada;
  bool inicial; // true si es el stock con el que se creó el producto
  double cantidad;
  String nota;
  DateTime fecha;

  Movimiento({
    String? id,
    required this.dueno,
    required this.productoNombre,
    required this.unidad,
    required this.esEntrada,
    required this.cantidad,
    required this.nota,
    required this.fecha,
    this.inicial = false,
  }) : id = id ?? nuevoId();
}

// Producto que ofrece un proveedor en su catálogo
class ItemCatalogo {
  String id;
  String proveedor; // correo del proveedor
  String nombre;
  String descripcion;
  String categoria;
  String unidad;
  double precio;
  bool disponible;

  ItemCatalogo({
    required this.id,
    required this.proveedor,
    required this.nombre,
    required this.descripcion,
    required this.categoria,
    required this.unidad,
    required this.precio,
    required this.disponible,
  });
}

// Relación entre un proveedor y un negocio
class Vinculo {
  String proveedor; // correo
  String negocio; // correo
  String estado; // pendiente, activo, inactivo o rechazado
  String notas; // notas privadas del proveedor

  Vinculo({
    required this.proveedor,
    required this.negocio,
    required this.estado,
    this.notas = '',
  });
}

// Negocio que un proveedor registró por correo pero que aún no tiene cuenta
class Invitacion {
  String proveedor; // correo del proveedor
  String correo; // correo del negocio
  String nombre;
  String telefono;
  String direccion;
  String notas;

  Invitacion({
    required this.proveedor,
    required this.correo,
    required this.nombre,
    this.telefono = '',
    this.direccion = '',
    this.notas = '',
  });
}

class ItemPedido {
  String nombre;
  String unidad;
  String categoria;
  double precio;
  double cantidad;

  ItemPedido({
    required this.nombre,
    required this.unidad,
    required this.categoria,
    required this.precio,
    required this.cantidad,
  });

  double get subtotal => precio * cantidad;
}

class Pedido {
  final String id;
  int numero;
  String proveedor; // correo
  String negocio; // correo
  List<ItemPedido> items;
  double total;
  String estado; // nuevo, aceptado, enviado, entregado, rechazado, cancelado
  String direccion;
  String fechaDeseada;
  String notas;
  DateTime fecha;
  bool inventarioActualizado;

  Pedido({
    String? id,
    required this.numero,
    required this.proveedor,
    required this.negocio,
    required this.items,
    required this.total,
    required this.direccion,
    required this.fechaDeseada,
    required this.notas,
    required this.fecha,
    this.estado = 'nuevo',
    this.inventarioActualizado = false,
  }) : id = id ?? nuevoId();

  // Un pedido está "activo" mientras no termine
  bool get activo =>
      estado == 'nuevo' || estado == 'aceptado' || estado == 'enviado';

  // El siguiente estado que le toca (lo cambia el proveedor)
  String? get siguienteEstado {
    if (estado == 'nuevo') return 'aceptado';
    if (estado == 'aceptado') return 'enviado';
    if (estado == 'enviado') return 'entregado';
    return null;
  }
}

// Pago que un negocio hizo a un proveedor
class Abono {
  final String id;
  String proveedor;
  String negocio;
  double monto;
  String nota;
  DateTime fecha;

  Abono({
    String? id,
    required this.proveedor,
    required this.negocio,
    required this.monto,
    required this.nota,
    required this.fecha,
  }) : id = id ?? nuevoId();
}

String etiquetaEstado(String e) {
  switch (e) {
    case 'nuevo':
      return 'Nuevo';
    case 'aceptado':
      return 'Aceptado';
    case 'enviado':
      return 'Enviado';
    case 'entregado':
      return 'Entregado';
    case 'rechazado':
      return 'Rechazado';
    case 'cancelado':
      return 'Cancelado';
    case 'activo':
      return 'Activo';
    case 'pendiente':
      return 'Pendiente';
    case 'inactivo':
      return 'Inactivo';
    default:
      return e;
  }
}

Color colorEstado(String e) {
  switch (e) {
    case 'nuevo':
      return Colors.blue;
    case 'aceptado':
      return Colors.orange;
    case 'enviado':
      return Colors.purple;
    case 'entregado':
    case 'activo':
      return Colors.green;
    default:
      return Colors.grey;
  }
}

// ============================================================
//  PASAR A / DESDE FIRESTORE
//  Firestore guarda "mapas" (llave: valor). Cada modelo sabe convertirse a un
//  mapa (aMapa) y armarse de nuevo desde uno (...DeMapa). Aquí no se importa
//  Firebase para que los modelos se puedan probar sin internet.
//  Las fechas se guardan como milisegundos (un número entero).
// ============================================================

String _txt(Object? v) => v is String ? v : '';
double _num(Object? v) => v is num ? v.toDouble() : 0;
bool _bool(Object? v, [bool defecto = false]) => v is bool ? v : defecto;
DateTime _fechaDe(Object? v) => DateTime.fromMillisecondsSinceEpoch(
    v is num ? v.toInt() : DateTime.now().millisecondsSinceEpoch);
int _ahora() => DateTime.now().millisecondsSinceEpoch;

extension UsuarioNube on Usuario {
  // Datos que pueden ver los demás (colección "usuarios").
  // La contraseña NUNCA se guarda aquí: de eso se encarga Firebase Auth.
  Map<String, dynamic> aMapa() => {
        'nombre': nombre,
        'empresa': empresa,
        'correo': correo,
        'rol': rol,
        'telefono': telefono,
        'direccion': direccion,
        'giro': giro,
        'codigo': codigo,
        'verificado': verificado,
        'activo': activo,
      };

  // Datos para transferencias (colección "cobros"): solo los ven sus clientes.
  Map<String, dynamic> aMapaCobro() => {
        'titular': titular,
        'banco': banco,
        'cuenta': cuenta,
        'instrucciones': instrucciones,
      };

  // Copia los datos públicos de otro usuario sin crear un objeto nuevo
  // (así las pantallas que ya tienen este usuario se actualizan solas).
  void copiarDe(Usuario o) {
    nombre = o.nombre;
    empresa = o.empresa;
    telefono = o.telefono;
    direccion = o.direccion;
    giro = o.giro;
    codigo = o.codigo;
    verificado = o.verificado;
    activo = o.activo;
    rol = o.rol;
  }

  void leerCobro(Map<String, dynamic> m) {
    titular = _txt(m['titular']);
    banco = _txt(m['banco']);
    cuenta = _txt(m['cuenta']);
    instrucciones = _txt(m['instrucciones']);
  }
}

Usuario usuarioDeMapa(Map<String, dynamic> m) => Usuario(
      nombre: _txt(m['nombre']),
      empresa: _txt(m['empresa']),
      correo: _txt(m['correo']),
      password: '',
      rol: _txt(m['rol']).isEmpty ? 'negocio' : _txt(m['rol']),
      telefono: _txt(m['telefono']),
      direccion: _txt(m['direccion']),
      giro: _txt(m['giro']),
      codigo: _txt(m['codigo']),
      verificado: _bool(m['verificado']),
      activo: _bool(m['activo'], true),
    );

extension ProductoNube on Producto {
  Map<String, dynamic> aMapa() => {
        'dueno': dueno,
        'nombre': nombre,
        'categoria': categoria,
        'unidad': unidad,
        'descripcion': descripcion,
        'proveedor': proveedor,
        'cantidad': cantidad,
        'stockMinimo': stockMinimo,
      };

  void copiarDe(Producto o) {
    nombre = o.nombre;
    categoria = o.categoria;
    unidad = o.unidad;
    descripcion = o.descripcion;
    proveedor = o.proveedor;
    cantidad = o.cantidad;
    stockMinimo = o.stockMinimo;
  }
}

Producto productoDeMapa(String id, Map<String, dynamic> m) => Producto(
      id: id,
      dueno: _txt(m['dueno']),
      nombre: _txt(m['nombre']),
      categoria: _txt(m['categoria']),
      unidad: _txt(m['unidad']),
      descripcion: _txt(m['descripcion']),
      proveedor: _txt(m['proveedor']),
      cantidad: _num(m['cantidad']),
      stockMinimo: _num(m['stockMinimo']),
    );

extension MovimientoNube on Movimiento {
  Map<String, dynamic> aMapa() => {
        'dueno': dueno,
        'productoNombre': productoNombre,
        'unidad': unidad,
        'esEntrada': esEntrada,
        'inicial': inicial,
        'cantidad': cantidad,
        'nota': nota,
        'fecha': fecha.millisecondsSinceEpoch,
      };

  void copiarDe(Movimiento o) {
    productoNombre = o.productoNombre;
    unidad = o.unidad;
    esEntrada = o.esEntrada;
    inicial = o.inicial;
    cantidad = o.cantidad;
    nota = o.nota;
    fecha = o.fecha;
  }
}

Movimiento movimientoDeMapa(String id, Map<String, dynamic> m) => Movimiento(
      id: id,
      dueno: _txt(m['dueno']),
      productoNombre: _txt(m['productoNombre']),
      unidad: _txt(m['unidad']),
      esEntrada: _bool(m['esEntrada']),
      inicial: _bool(m['inicial']),
      cantidad: _num(m['cantidad']),
      nota: _txt(m['nota']),
      fecha: _fechaDe(m['fecha']),
    );

extension ItemCatalogoNube on ItemCatalogo {
  Map<String, dynamic> aMapa() => {
        'proveedor': proveedor,
        'nombre': nombre,
        'descripcion': descripcion,
        'categoria': categoria,
        'unidad': unidad,
        'precio': precio,
        'disponible': disponible,
      };

  void copiarDe(ItemCatalogo o) {
    nombre = o.nombre;
    descripcion = o.descripcion;
    categoria = o.categoria;
    unidad = o.unidad;
    precio = o.precio;
    disponible = o.disponible;
  }
}

ItemCatalogo itemCatalogoDeMapa(String id, Map<String, dynamic> m) =>
    ItemCatalogo(
      id: id,
      proveedor: _txt(m['proveedor']),
      nombre: _txt(m['nombre']),
      descripcion: _txt(m['descripcion']),
      categoria: _txt(m['categoria']),
      unidad: _txt(m['unidad']),
      precio: _num(m['precio']),
      disponible: _bool(m['disponible'], true),
    );

extension VinculoNube on Vinculo {
  // Un proveedor y un negocio solo pueden tener UN vínculo: el id lo arma con
  // los dos correos para que nunca se repita.
  String get id => '${proveedor}__$negocio';

  // "actualizado" le avisa al servidor de notificaciones que hubo un cambio.
  Map<String, dynamic> aMapa() => {
        'proveedor': proveedor,
        'negocio': negocio,
        'estado': estado,
        'notas': notas,
        'actualizado': _ahora(),
      };

  void copiarDe(Vinculo o) {
    estado = o.estado;
    notas = o.notas;
  }
}

Vinculo vinculoDeMapa(Map<String, dynamic> m) => Vinculo(
      proveedor: _txt(m['proveedor']),
      negocio: _txt(m['negocio']),
      estado: _txt(m['estado']).isEmpty ? 'pendiente' : _txt(m['estado']),
      notas: _txt(m['notas']),
    );

extension InvitacionNube on Invitacion {
  String get id => '${proveedor}__$correo';

  Map<String, dynamic> aMapa() => {
        'proveedor': proveedor,
        'correo': correo,
        'nombre': nombre,
        'telefono': telefono,
        'direccion': direccion,
        'notas': notas,
      };

  void copiarDe(Invitacion o) {
    nombre = o.nombre;
    telefono = o.telefono;
    direccion = o.direccion;
    notas = o.notas;
  }
}

Invitacion invitacionDeMapa(Map<String, dynamic> m) => Invitacion(
      proveedor: _txt(m['proveedor']),
      correo: _txt(m['correo']),
      nombre: _txt(m['nombre']),
      telefono: _txt(m['telefono']),
      direccion: _txt(m['direccion']),
      notas: _txt(m['notas']),
    );

extension ItemPedidoNube on ItemPedido {
  Map<String, dynamic> aMapa() => {
        'nombre': nombre,
        'unidad': unidad,
        'categoria': categoria,
        'precio': precio,
        'cantidad': cantidad,
      };
}

ItemPedido itemPedidoDeMapa(Map<String, dynamic> m) => ItemPedido(
      nombre: _txt(m['nombre']),
      unidad: _txt(m['unidad']),
      categoria: _txt(m['categoria']),
      precio: _num(m['precio']),
      cantidad: _num(m['cantidad']),
    );

extension PedidoNube on Pedido {
  Map<String, dynamic> aMapa() => {
        'numero': numero,
        'proveedor': proveedor,
        'negocio': negocio,
        'items': items.map((i) => i.aMapa()).toList(),
        'total': total,
        'estado': estado,
        'direccion': direccion,
        'fechaDeseada': fechaDeseada,
        'notas': notas,
        'fecha': fecha.millisecondsSinceEpoch,
        'inventarioActualizado': inventarioActualizado,
        'actualizado': _ahora(),
      };

  void copiarDe(Pedido o) {
    numero = o.numero;
    items = o.items;
    total = o.total;
    estado = o.estado;
    direccion = o.direccion;
    fechaDeseada = o.fechaDeseada;
    notas = o.notas;
    fecha = o.fecha;
    inventarioActualizado = o.inventarioActualizado;
  }
}

Pedido pedidoDeMapa(String id, Map<String, dynamic> m) {
  List<ItemPedido> items = [];
  Object? crudos = m['items'];
  if (crudos is List) {
    for (var e in crudos) {
      if (e is Map) items.add(itemPedidoDeMapa(Map<String, dynamic>.from(e)));
    }
  }
  return Pedido(
    id: id,
    numero: m['numero'] is num ? (m['numero'] as num).toInt() : 0,
    proveedor: _txt(m['proveedor']),
    negocio: _txt(m['negocio']),
    items: items,
    total: _num(m['total']),
    direccion: _txt(m['direccion']),
    fechaDeseada: _txt(m['fechaDeseada']),
    notas: _txt(m['notas']),
    fecha: _fechaDe(m['fecha']),
    estado: _txt(m['estado']).isEmpty ? 'nuevo' : _txt(m['estado']),
    inventarioActualizado: _bool(m['inventarioActualizado']),
  );
}

extension AbonoNube on Abono {
  Map<String, dynamic> aMapa() => {
        'proveedor': proveedor,
        'negocio': negocio,
        'monto': monto,
        'nota': nota,
        'fecha': fecha.millisecondsSinceEpoch,
        'actualizado': _ahora(),
      };

  void copiarDe(Abono o) {
    monto = o.monto;
    nota = o.nota;
    fecha = o.fecha;
  }
}

Abono abonoDeMapa(String id, Map<String, dynamic> m) => Abono(
      id: id,
      proveedor: _txt(m['proveedor']),
      negocio: _txt(m['negocio']),
      monto: _num(m['monto']),
      nota: _txt(m['nota']),
      fecha: _fechaDe(m['fecha']),
    );
