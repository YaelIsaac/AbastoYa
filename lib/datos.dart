import 'package:flutter/foundation.dart';

import 'models/modelos.dart';
import 'servicios/puertos.dart';
import 'theme.dart';

// Con esta línea, las pantallas solo importan datos.dart y ya tienen los modelos.
export 'models/modelos.dart';
export 'servicios/puertos.dart';

// ============================================================
//  DATOS DE LA APP
//  Las pantallas leen estas listas (que viven en memoria) y cada cambio se
//  guarda también en la nube con "almacen" (Firestore). Cuando llegan datos
//  nuevos de la nube, las listas se actualizan solas y "datosCambiaron" avisa
//  a las pantallas para que se redibujen.
// ============================================================

// Tres usuarios de ejemplo para poder probar (contraseña: 123456)
List<Usuario> usuarios = [
  Usuario(
      nombre: 'Administrador',
      empresa: 'AbastoYa',
      correo: 'admin@abasto.com',
      password: '123456',
      rol: 'admin'),
  Usuario(
      nombre: 'Juan Pérez',
      empresa: 'Lácteos del Bajío',
      correo: 'proveedor@abasto.com',
      password: '123456',
      rol: 'proveedor',
      telefono: '4611234567',
      giro: 'Lácteos y abarrotes',
      codigo: 'PROV01',
      verificado: true),
  Usuario(
      nombre: 'María López',
      empresa: 'Mi Negocio',
      correo: 'negocio@abasto.com',
      password: '123456',
      rol: 'negocio',
      telefono: '4617654321',
      direccion: 'Calle Hidalgo 123, Centro'),
];

List<Producto> productos = [];
List<Movimiento> movimientos = [];
List<ItemCatalogo> catalogo = [];
List<Vinculo> vinculos = [];
List<Invitacion> invitaciones = [];
List<Pedido> pedidos = [];
List<Abono> abonos = [];

// Usuario que inició sesión (null si nadie)
Usuario? usuarioActual;

// Quién guarda y quién valida. En la app real son los de Firebase (main.dart los
// cambia); por defecto son versiones locales sin internet, que usan las pruebas.
Almacen almacen = AlmacenLocal();
Autenticacion autenticacion = AutenticacionLocal(usuarios);

// Cambia cada vez que llegan datos nuevos de la nube. Las pantallas lo escuchan
// (ver EscuchaDatos en widgets/escucha_datos.dart) para redibujarse.
final ValueNotifier<int> datosCambiaron = ValueNotifier<int>(0);

// Lo asigna main.dart: muestra una notificación cuando un producto baja del mínimo
void Function(Producto)? alStockBajo;

// ---- Guardar en la nube (una función por colección) ----
void guardarUsuario(Usuario u) => almacen.guardar('usuarios', u.correo, u.aMapa());
void guardarCobro(Usuario u) =>
    almacen.guardar('cobros', u.correo, u.aMapaCobro());
void guardarProducto(Producto p) =>
    almacen.guardar('productos', p.id, p.aMapa());
void guardarMovimiento(Movimiento m) =>
    almacen.guardar('movimientos', m.id, m.aMapa());
void guardarCatalogo(ItemCatalogo i) =>
    almacen.guardar('catalogo', i.id, i.aMapa());
void guardarVinculo(Vinculo v) => almacen.guardar('vinculos', v.id, v.aMapa());
void guardarInvitacion(Invitacion i) =>
    almacen.guardar('invitaciones', i.id, i.aMapa());
void guardarPedido(Pedido p) => almacen.guardar('pedidos', p.id, p.aMapa());
void guardarAbono(Abono a) => almacen.guardar('abonos', a.id, a.aMapa());

// ============================================================
//  USUARIOS Y SESIÓN
// ============================================================

Usuario? buscarUsuario(String correo) {
  for (var u in usuarios) {
    if (u.correo == correo.trim().toLowerCase()) return u;
  }
  return null;
}

// Deja listo todo para el usuario que entró: lo pone como usuario actual y
// empieza a recibir sus datos de la nube.
Future<void> _abrirSesion(Usuario u) async {
  int i = usuarios.indexWhere((x) => x.correo == u.correo);
  if (i < 0) {
    usuarios.add(u);
  } else if (!identical(usuarios[i], u)) {
    usuarios[i] = u;
  }
  usuarioActual = u;
  await almacen.abrirSesion(u);
}

// Devuelve un mensaje de error, o null si todo salió bien
Future<String?> iniciarSesion(String correo, String password) async {
  var (error, u) =
      await autenticacion.entrar(correo.trim().toLowerCase(), password);
  if (error != null || u == null) return error ?? 'No se pudo iniciar sesión.';
  await _abrirSesion(u);
  return null;
}

// Al abrir la app: si ya había una sesión iniciada, la recupera (true) para no
// pedir el correo y la contraseña otra vez.
Future<bool> restaurarSesion() async {
  Usuario? u = await autenticacion.sesionGuardada();
  if (u == null) return false;
  await _abrirSesion(u);
  return true;
}

Future<void> cerrarSesionActual() async {
  Usuario? u = usuarioActual;
  if (u != null) await almacen.cerrarSesion(u);
  await autenticacion.salir();
  usuarioActual = null;
}

Future<String?> registrarUsuario({
  required String rol,
  required String nombre,
  required String empresa,
  required String telefono,
  required String correo,
  required String password,
}) async {
  correo = correo.trim().toLowerCase();
  Usuario perfil = Usuario(
    nombre: nombre.trim(),
    empresa: empresa.trim(),
    correo: correo,
    password: '',
    rol: rol,
    telefono: telefono.trim(),
  );
  var (error, u) = await autenticacion.crearCuenta(perfil, password);
  if (error != null || u == null) return error ?? 'No se pudo crear la cuenta.';

  // Si algún proveedor ya había registrado este correo, se vinculan solos.
  // (Con Firebase esto lo hace almacen_firestore.dart cuando el correo está
  // verificado; aquí aplica para la versión local.)
  if (rol == 'negocio') {
    for (var inv in invitaciones.where((i) => i.correo == correo).toList()) {
      Vinculo v = Vinculo(
          proveedor: inv.proveedor,
          negocio: correo,
          estado: 'activo',
          notas: inv.notas);
      vinculos.add(v);
      guardarVinculo(v);
    }
    invitaciones.removeWhere((i) => i.correo == correo);
  }

  await _abrirSesion(u);
  return null;
}

// Nombre bonito de un usuario a partir de su correo
String nombreDe(String correo) {
  Usuario? u = buscarUsuario(correo);
  return u == null ? correo : u.titulo;
}

// ============================================================
//  INVENTARIO (del negocio que inició sesión)
// ============================================================

List<Producto> misProductos() {
  return productos.where((p) => p.dueno == usuarioActual!.correo).toList();
}

List<Producto> productosBajos() {
  return misProductos().where((p) => p.stockBajo).toList();
}

// Más recientes primero
List<Movimiento> misMovimientos() {
  return movimientos
      .where((m) => m.dueno == usuarioActual!.correo)
      .toList()
      .reversed
      .toList();
}

List<String> categoriasDeInventario() {
  List<String> lista = misProductos().map((p) => p.categoria).toSet().toList();
  lista.sort();
  return lista;
}

// ¿Cuántos productos del inventario están en esa categoría?
int cuantosEnCategoria(String categoria) {
  return misProductos().where((p) => p.categoria == categoria).length;
}

// Busca OTRA categoría del inventario que se llame igual (sin importar
// mayúsculas). Devuelve su nombre tal como está guardado, o null si no hay.
String? categoriaExistente(String nombre, String excepto) {
  for (var c in categoriasDeInventario()) {
    if (c != excepto && c.toLowerCase() == nombre.trim().toLowerCase()) {
      return c;
    }
  }
  return null;
}

// Cambia el nombre de una categoría en TODOS los productos del negocio.
// Sirve para corregir una categoría mal escrita sin editar producto por producto.
// Si el nombre nuevo ya existe (aunque cambien mayúsculas), las categorías se
// fusionan y se respeta cómo está escrita la que ya existía.
String? renombrarCategoria(String actual, String nuevo) {
  nuevo = nuevo.trim();
  if (nuevo.isEmpty) return 'Escribe el nombre de la categoría.';
  nuevo = categoriaExistente(nuevo, actual) ?? nuevo;
  for (var p in misProductos()) {
    if (p.categoria == actual) {
      p.categoria = nuevo;
      guardarProducto(p);
    }
  }
  return null;
}

bool _nombreRepetido(String nombre, Producto? excepto) {
  for (var p in misProductos()) {
    if (p != excepto && p.nombre.toLowerCase() == nombre.toLowerCase()) {
      return true;
    }
  }
  return false;
}

String? agregarProducto({
  required String nombre,
  required String categoria,
  required String unidad,
  required double cantidad,
  required double stockMinimo,
  String descripcion = '',
  String proveedor = '',
}) {
  nombre = nombre.trim();
  if (nombre.isEmpty) return 'Escribe el nombre del producto.';
  if (_nombreRepetido(nombre, null)) {
    return 'Ya existe un producto llamado "$nombre".';
  }
  Producto p = Producto(
    id: nuevoId(),
    dueno: usuarioActual!.correo,
    nombre: nombre,
    categoria: categoria.trim(),
    unidad: unidad.trim(),
    cantidad: cantidad,
    stockMinimo: stockMinimo,
    descripcion: descripcion.trim(),
    proveedor: proveedor,
  );
  productos.add(p);
  guardarProducto(p);
  if (cantidad > 0) {
    Movimiento m = Movimiento(
      dueno: usuarioActual!.correo,
      productoNombre: nombre,
      unidad: unidad.trim(),
      esEntrada: true,
      cantidad: cantidad,
      nota: 'Stock inicial',
      fecha: DateTime.now(),
      inicial: true,
    );
    movimientos.add(m);
    guardarMovimiento(m);
  }
  return null;
}

String? actualizarProducto(
  Producto p, {
  required String nombre,
  required String categoria,
  required String unidad,
  required double stockMinimo,
  String descripcion = '',
  String proveedor = '',
}) {
  nombre = nombre.trim();
  if (nombre.isEmpty) return 'Escribe el nombre del producto.';
  if (_nombreRepetido(nombre, p)) {
    return 'Ya existe un producto llamado "$nombre".';
  }
  p.nombre = nombre;
  p.categoria = categoria.trim();
  p.unidad = unidad.trim();
  p.stockMinimo = stockMinimo;
  p.descripcion = descripcion.trim();
  p.proveedor = proveedor;
  guardarProducto(p);
  return null;
}

void eliminarProducto(Producto p) {
  productos.remove(p);
  almacen.borrar('productos', p.id);
}

String? registrarMovimiento(
    Producto p, bool entrada, double cantidad, String nota) {
  if (cantidad <= 0) return 'La cantidad debe ser mayor que cero.';
  if (!entrada && cantidad > p.cantidad) {
    return 'Solo hay ${fmtNum(p.cantidad)} ${p.unidad} disponibles.';
  }
  bool estabaBien = !p.stockBajo;
  if (entrada) {
    p.cantidad += cantidad;
  } else {
    p.cantidad -= cantidad;
  }
  Movimiento m = Movimiento(
    dueno: p.dueno,
    productoNombre: p.nombre,
    unidad: p.unidad,
    esEntrada: entrada,
    cantidad: cantidad,
    nota: nota.trim(),
    fecha: DateTime.now(),
  );
  movimientos.add(m);
  guardarProducto(p);
  guardarMovimiento(m);
  // si con esta salida el producto acaba de bajar del mínimo, se avisa
  if (estabaBien && p.stockBajo && alStockBajo != null) alStockBajo!(p);
  return null;
}

// Cuando llega un pedido: suma al inventario lo que ya existe (mismo nombre)
// y crea los productos que no existían.
void recibirPedido(Pedido ped) {
  for (var item in ped.items) {
    Producto? existente;
    for (var p in misProductos()) {
      if (p.nombre.toLowerCase() == item.nombre.toLowerCase()) {
        existente = p;
      }
    }
    if (existente != null) {
      registrarMovimiento(existente, true, item.cantidad,
          'Pedido #${ped.numero} - ${nombreDe(ped.proveedor)}');
    } else {
      agregarProducto(
        nombre: item.nombre,
        categoria: item.categoria.isEmpty ? 'General' : item.categoria,
        unidad: item.unidad,
        cantidad: item.cantidad,
        stockMinimo: 0,
        proveedor: ped.proveedor,
      );
    }
  }
  ped.inventarioActualizado = true;
  guardarPedido(ped);
}

// ============================================================
//  PROVEEDORES Y CLIENTES (vínculos)
// ============================================================

// Los proveedores del negocio que inició sesión
List<Vinculo> vinculosDelNegocio() {
  return vinculos.where((v) => v.negocio == usuarioActual!.correo).toList();
}

// Los clientes del proveedor que inició sesión
List<Vinculo> vinculosDelProveedor() {
  return vinculos.where((v) => v.proveedor == usuarioActual!.correo).toList();
}

Vinculo? buscarVinculo(String proveedor, String negocio) {
  for (var v in vinculos) {
    if (v.proveedor == proveedor && v.negocio == negocio) return v;
  }
  return null;
}

// El negocio pide ser cliente de un proveedor
String? solicitarProveedor(Usuario prov) {
  Vinculo? v = buscarVinculo(prov.correo, usuarioActual!.correo);
  if (v != null) {
    if (v.estado == 'activo') return 'Ya trabajas con ${prov.titulo}.';
    if (v.estado == 'pendiente') {
      return 'Ya enviaste una solicitud. Espera la aprobación.';
    }
    return 'El proveedor no aceptó o desactivó tu relación.';
  }
  Vinculo nuevo = Vinculo(
      proveedor: prov.correo,
      negocio: usuarioActual!.correo,
      estado: 'pendiente');
  vinculos.add(nuevo);
  guardarVinculo(nuevo);
  return null;
}

String? solicitarPorCodigo(String codigo) {
  codigo = codigo.trim().toUpperCase();
  for (var u in usuarios) {
    if (u.rol == 'proveedor' && u.codigo == codigo && u.activo) {
      return solicitarProveedor(u);
    }
  }
  return 'No existe ningún proveedor con ese código.';
}

// El proveedor registra un negocio por su correo
String? invitarNegocio({
  required String correo,
  required String nombre,
  String telefono = '',
  String direccion = '',
  String notas = '',
}) {
  correo = correo.trim().toLowerCase();
  String miCorreo = usuarioActual!.correo;
  if (buscarVinculo(miCorreo, correo) != null) {
    return 'Ese negocio ya está en tu lista de clientes.';
  }
  if (invitaciones.any((i) => i.proveedor == miCorreo && i.correo == correo)) {
    return 'Ya registraste ese correo. Espera a que cree su cuenta.';
  }
  Usuario? negocio = buscarUsuario(correo);
  if (negocio != null && negocio.rol == 'negocio') {
    // ya tiene cuenta: queda vinculado de inmediato
    Vinculo v = Vinculo(
        proveedor: miCorreo, negocio: correo, estado: 'activo', notas: notas);
    vinculos.add(v);
    guardarVinculo(v);
  } else {
    // Se guarda como invitación. Cuando ese correo tenga cuenta (y esté
    // verificado), la app del negocio lo vincula solo.
    Invitacion inv = Invitacion(
        proveedor: miCorreo,
        correo: correo,
        nombre: nombre.trim(),
        telefono: telefono.trim(),
        direccion: direccion.trim(),
        notas: notas.trim());
    invitaciones.add(inv);
    guardarInvitacion(inv);
  }
  return null;
}

// Cambios que antes se hacían directo en las pantallas; ahora también se guardan
void cambiarEstadoVinculo(Vinculo v, String estado) {
  v.estado = estado;
  guardarVinculo(v);
}

void guardarNotasVinculo(Vinculo v, String notas) {
  v.notas = notas.trim();
  guardarVinculo(v);
}

// El negocio cancela una solicitud que todavía está pendiente
void cancelarSolicitud(Vinculo v) {
  vinculos.remove(v);
  almacen.borrar('vinculos', v.id);
}

void quitarInvitacion(Invitacion i) {
  invitaciones.remove(i);
  almacen.borrar('invitaciones', i.id);
}

// ============================================================
//  CATÁLOGO (del proveedor)
// ============================================================

List<ItemCatalogo> miCatalogo() {
  List<ItemCatalogo> lista =
      catalogo.where((i) => i.proveedor == usuarioActual!.correo).toList();
  lista.sort((a, b) {
    int c = a.categoria.toLowerCase().compareTo(b.categoria.toLowerCase());
    if (c != 0) return c;
    return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
  });
  return lista;
}

// Catálogo de cualquier proveedor (lo usa el negocio al pedir)
List<ItemCatalogo> catalogoDe(String proveedor) {
  List<ItemCatalogo> lista =
      catalogo.where((i) => i.proveedor == proveedor).toList();
  lista.sort((a, b) {
    int c = a.categoria.toLowerCase().compareTo(b.categoria.toLowerCase());
    if (c != 0) return c;
    return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
  });
  return lista;
}

// ---- Categorías del catálogo (mismo cambio rápido que en el inventario) ----

List<String> categoriasDeCatalogo() {
  List<String> lista = miCatalogo().map((i) => i.categoria).toSet().toList();
  lista.sort();
  return lista;
}

int cuantosEnCategoriaCatalogo(String categoria) {
  return miCatalogo().where((i) => i.categoria == categoria).length;
}

String? categoriaCatalogoExistente(String nombre, String excepto) {
  for (var c in categoriasDeCatalogo()) {
    if (c != excepto && c.toLowerCase() == nombre.trim().toLowerCase()) {
      return c;
    }
  }
  return null;
}

String? renombrarCategoriaCatalogo(String actual, String nuevo) {
  nuevo = nuevo.trim();
  if (nuevo.isEmpty) return 'Escribe el nombre de la categoría.';
  nuevo = categoriaCatalogoExistente(nuevo, actual) ?? nuevo;
  for (var i in miCatalogo()) {
    if (i.categoria == actual) {
      i.categoria = nuevo;
      guardarCatalogo(i);
    }
  }
  return null;
}

String? guardarItemCatalogo(
  ItemCatalogo? item, {
  required String nombre,
  required String descripcion,
  required String categoria,
  required String unidad,
  required double precio,
  required bool disponible,
}) {
  nombre = nombre.trim();
  if (nombre.isEmpty) return 'Escribe el nombre.';
  for (var i in miCatalogo()) {
    if (i != item && i.nombre.toLowerCase() == nombre.toLowerCase()) {
      return 'Ya tienes "$nombre" en tu catálogo.';
    }
  }
  if (item == null) {
    ItemCatalogo nuevo = ItemCatalogo(
      id: nuevoId(),
      proveedor: usuarioActual!.correo,
      nombre: nombre,
      descripcion: descripcion.trim(),
      categoria: categoria.trim(),
      unidad: unidad.trim(),
      precio: precio,
      disponible: disponible,
    );
    catalogo.add(nuevo);
    guardarCatalogo(nuevo);
  } else {
    item.nombre = nombre;
    item.descripcion = descripcion.trim();
    item.categoria = categoria.trim();
    item.unidad = unidad.trim();
    item.precio = precio;
    item.disponible = disponible;
    guardarCatalogo(item);
  }
  return null;
}

void cambiarDisponible(ItemCatalogo item, bool disponible) {
  item.disponible = disponible;
  guardarCatalogo(item);
}

void eliminarItemCatalogo(ItemCatalogo item) {
  catalogo.remove(item);
  almacen.borrar('catalogo', item.id);
}

// ============================================================
//  PEDIDOS Y COBROS
// ============================================================

// Pedidos del usuario que inició sesión (más recientes primero)
List<Pedido> misPedidos() {
  String yo = usuarioActual!.correo;
  bool soyProveedor = usuarioActual!.rol == 'proveedor';
  List<Pedido> lista = pedidos
      .where((p) => soyProveedor ? p.proveedor == yo : p.negocio == yo)
      .toList();
  lista.sort((a, b) => b.fecha.compareTo(a.fecha));
  return lista;
}

// Devuelve un mensaje de error, o null si el pedido salió bien.
// Necesita internet porque el número de pedido lo reparte la nube.
Future<String?> crearPedido(Vinculo v, List<ItemPedido> items, String direccion,
    String fechaDeseada, String notas) async {
  double total = 0;
  for (var i in items) {
    total += i.subtotal;
  }
  int numero;
  try {
    numero = await almacen.siguienteNumeroPedido();
  } catch (e) {
    return 'No se pudo enviar el pedido. Revisa tu conexión a internet.';
  }
  Pedido ped = Pedido(
    numero: numero,
    proveedor: v.proveedor,
    negocio: v.negocio,
    items: items,
    total: total,
    direccion: direccion.trim(),
    fechaDeseada: fechaDeseada.trim(),
    notas: notas.trim(),
    fecha: DateTime.now(),
  );
  pedidos.add(ped);
  guardarPedido(ped);
  return null;
}

// El proveedor avanza el pedido, o el negocio lo cancela
void cambiarEstadoPedido(Pedido p, String estado) {
  p.estado = estado;
  guardarPedido(p);
}

// Pedidos entre el usuario actual y otro usuario (proveedor o negocio)
List<Pedido> pedidosCon(String otro) {
  return misPedidos()
      .where((p) => p.proveedor == otro || p.negocio == otro)
      .toList();
}

List<Abono> abonosCon(String otro) {
  String yo = usuarioActual!.correo;
  List<Abono> lista = abonos
      .where((a) =>
          (a.proveedor == yo && a.negocio == otro) ||
          (a.negocio == yo && a.proveedor == otro))
      .toList();
  lista.sort((a, b) => b.fecha.compareTo(a.fecha));
  return lista;
}

// Lo que se debe con otra persona: pedidos entregados menos abonos
double saldoCon(String otro) {
  double entregado = 0;
  for (var p in pedidosCon(otro)) {
    if (p.estado == 'entregado') entregado += p.total;
  }
  double abonado = 0;
  for (var a in abonosCon(otro)) {
    abonado += a.monto;
  }
  return entregado - abonado;
}

// Saldo de todo: lo que me deben (proveedor) o lo que debo (negocio)
double saldoTotal() {
  String yo = usuarioActual!.correo;
  bool soyProveedor = usuarioActual!.rol == 'proveedor';
  double total = 0;
  for (var v in vinculos) {
    if (soyProveedor && v.proveedor == yo) total += saldoCon(v.negocio);
    if (!soyProveedor && v.negocio == yo) total += saldoCon(v.proveedor);
  }
  return total;
}

String? registrarAbono(String negocio, double monto, String nota) {
  if (monto <= 0) return 'El monto debe ser mayor que cero.';
  Abono a = Abono(
    proveedor: usuarioActual!.correo,
    negocio: negocio,
    monto: monto,
    nota: nota.trim(),
    fecha: DateTime.now(),
  );
  abonos.add(a);
  guardarAbono(a);
  return null;
}

void eliminarAbono(Abono a) {
  abonos.remove(a);
  almacen.borrar('abonos', a.id);
}
