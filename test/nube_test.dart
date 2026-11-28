import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/datos.dart';

// Almacén falso: en vez de mandar los datos a Firestore, los anota en una
// lista para poder revisar qué se guardó. Así se prueba sin internet.
class AlmacenEspia extends AlmacenLocal {
  final List<String> guardados = [];
  final List<String> borrados = [];
  bool fallaNumero = false;

  @override
  void guardar(String coleccion, String id, Map<String, dynamic> datos) {
    guardados.add('$coleccion/$id');
  }

  @override
  void borrar(String coleccion, String id) {
    borrados.add('$coleccion/$id');
  }

  @override
  Future<int> siguienteNumeroPedido() async {
    if (fallaNumero) throw Exception('sin internet');
    return super.siguienteNumeroPedido();
  }
}

void main() {
  late AlmacenEspia espia;

  setUp(() async {
    espia = AlmacenEspia();
    almacen = espia;
    productos.clear();
    movimientos.clear();
    catalogo.clear();
    vinculos.clear();
    invitaciones.clear();
    pedidos.clear();
    abonos.clear();
    await iniciarSesion('negocio@abasto.com', '123456');
  });

  tearDown(() {
    almacen = AlmacenLocal();
  });

  group('modelos <-> mapas de Firestore', () {
    test('un producto va y vuelve igual', () {
      var p = Producto(
          id: 'a1',
          dueno: 'negocio@abasto.com',
          nombre: 'Queso',
          categoria: 'Lácteos',
          unidad: 'kg',
          cantidad: 2.5,
          stockMinimo: 1);
      var otro = productoDeMapa('a1', p.aMapa());
      expect(otro.nombre, 'Queso');
      expect(otro.cantidad, 2.5);
      expect(otro.categoria, 'Lácteos');
    });

    test('un pedido conserva sus artículos y la fecha', () {
      var ped = Pedido(
        numero: 7,
        proveedor: 'proveedor@abasto.com',
        negocio: 'negocio@abasto.com',
        items: [
          ItemPedido(
              nombre: 'Leche',
              unidad: 'L',
              categoria: 'Lácteos',
              precio: 20,
              cantidad: 3)
        ],
        total: 60,
        direccion: 'Calle 1',
        fechaDeseada: 'mañana',
        notas: '',
        fecha: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      var otro = pedidoDeMapa(ped.id, ped.aMapa());
      expect(otro.numero, 7);
      expect(otro.items.length, 1);
      expect(otro.items.first.subtotal, 60);
      expect(otro.fecha.millisecondsSinceEpoch, 1700000000000);
      expect(otro.estado, 'nuevo');
    });

    test('los ids nuevos no se repiten', () {
      var ids = List.generate(500, (_) => nuevoId());
      expect(ids.toSet().length, 500);
    });

    test('el perfil público nunca lleva la contraseña', () {
      var u = usuarios.firstWhere((x) => x.correo == 'negocio@abasto.com');
      expect(u.aMapa().containsKey('password'), isFalse);
      expect(u.aMapa().containsKey('contrasena'), isFalse);
    });
  });

  group('cada cambio se guarda en la nube', () {
    test('agregar un producto guarda el producto y su movimiento inicial', () {
      agregarProducto(
          nombre: 'Coca',
          categoria: 'Bebidas',
          unidad: 'pzas',
          cantidad: 5,
          stockMinimo: 1);
      expect(espia.guardados.where((g) => g.startsWith('productos/')).length, 1);
      expect(
          espia.guardados.where((g) => g.startsWith('movimientos/')).length, 1);
    });

    test('renombrar una categoría guarda cada producto cambiado', () {
      agregarProducto(
          nombre: 'Coca',
          categoria: 'Bebdas',
          unidad: 'pzas',
          cantidad: 1,
          stockMinimo: 0);
      agregarProducto(
          nombre: 'Jugo',
          categoria: 'Bebdas',
          unidad: 'pzas',
          cantidad: 1,
          stockMinimo: 0);
      agregarProducto(
          nombre: 'Harina',
          categoria: 'Ingredientes',
          unidad: 'kg',
          cantidad: 1,
          stockMinimo: 0);
      espia.guardados.clear();

      renombrarCategoria('Bebdas', 'Bebidas');
      // solo los 2 de "Bebdas", no la harina
      expect(espia.guardados.where((g) => g.startsWith('productos/')).length, 2);
    });

    test('eliminar un producto lo borra de la nube', () {
      agregarProducto(
          nombre: 'Coca',
          categoria: 'Bebidas',
          unidad: 'pzas',
          cantidad: 1,
          stockMinimo: 0);
      var p = productos.first;
      eliminarProducto(p);
      expect(espia.borrados, ['productos/${p.id}']);
    });

    test('una salida que deja el producto bajo el mínimo avisa una sola vez',
        () {
      agregarProducto(
          nombre: 'Coca',
          categoria: 'Bebidas',
          unidad: 'pzas',
          cantidad: 10,
          stockMinimo: 5);
      var avisos = <String>[];
      alStockBajo = (p) => avisos.add(p.nombre);

      registrarMovimiento(productos.first, false, 3, ''); // quedan 7: sin aviso
      registrarMovimiento(productos.first, false, 3, ''); // quedan 4: avisa
      registrarMovimiento(productos.first, false, 1, ''); // ya estaba bajo: no repite

      alStockBajo = null;
      expect(avisos, ['Coca']);
    });
  });

  group('pedidos', () {
    Vinculo vinculo() => Vinculo(
        proveedor: 'proveedor@abasto.com',
        negocio: 'negocio@abasto.com',
        estado: 'activo');

    List<ItemPedido> items() => [
          ItemPedido(
              nombre: 'Leche',
              unidad: 'L',
              categoria: 'Lácteos',
              precio: 20,
              cantidad: 2)
        ];

    test('crear un pedido le pone número y lo guarda', () async {
      var error = await crearPedido(vinculo(), items(), 'Calle 1', '', '');
      expect(error, isNull);
      expect(pedidos.length, 1);
      expect(pedidos.first.numero, 1);
      expect(pedidos.first.total, 40);
      expect(espia.guardados.where((g) => g.startsWith('pedidos/')).length, 1);
    });

    test('sin internet el pedido NO se crea y avisa', () async {
      espia.fallaNumero = true;
      var error = await crearPedido(vinculo(), items(), 'Calle 1', '', '');
      expect(error, isNotNull);
      expect(pedidos, isEmpty);
    });

    test('cambiar el estado se guarda', () async {
      await crearPedido(vinculo(), items(), 'Calle 1', '', '');
      espia.guardados.clear();
      cambiarEstadoPedido(pedidos.first, 'aceptado');
      expect(pedidos.first.estado, 'aceptado');
      expect(espia.guardados, ['pedidos/${pedidos.first.id}']);
    });
  });

  group('vínculos', () {
    test('el id del vínculo junta proveedor y negocio (no se repite)', () {
      var v = Vinculo(
          proveedor: 'p@x.com', negocio: 'n@x.com', estado: 'pendiente');
      expect(v.id, 'p@x.com__n@x.com');
    });

    test('cancelar una solicitud la borra de la nube', () {
      var v = Vinculo(
          proveedor: 'proveedor@abasto.com',
          negocio: 'negocio@abasto.com',
          estado: 'pendiente');
      vinculos.add(v);
      cancelarSolicitud(v);
      expect(vinculos, isEmpty);
      expect(espia.borrados, [
        'vinculos/proveedor@abasto.com__negocio@abasto.com',
      ]);
    });
  });
}
