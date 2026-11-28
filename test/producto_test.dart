import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/datos.dart';
import 'package:inventario/theme.dart';

void main() {
  Producto crear(double cantidad, double minimo) => Producto(
        id: '1',
        dueno: 'negocio@abasto.com',
        nombre: 'Queso',
        categoria: 'Ingredientes',
        unidad: 'kg',
        cantidad: cantidad,
        stockMinimo: minimo,
      );

  test('estado del producto', () {
    expect(crear(10, 5).estado, 'En stock');
    expect(crear(5, 5).estado, 'Stock bajo');
    expect(crear(0, 5).estado, 'Agotado');
  });

  test('formato y lectura de números', () {
    expect(fmtNum(2), '2');
    expect(fmtNum(1.5), '1.5');
    expect(parseNum('1,5'), 1.5);
    expect(parseNum('abc'), isNull);
  });

  test('inicio de sesión con usuario de ejemplo', () async {
    expect(await iniciarSesion('negocio@abasto.com', '123456'), isNull);
    expect(await iniciarSesion('negocio@abasto.com', 'mal'), isNotNull);
  });

  group('renombrar categorías', () {
    void agregar(String nombre, String categoria) => agregarProducto(
        nombre: nombre,
        categoria: categoria,
        unidad: 'pzas',
        cantidad: 1,
        stockMinimo: 0);

    setUp(() async {
      productos.clear();
      catalogo.clear();
      await iniciarSesion('negocio@abasto.com', '123456');
    });

    test('corrige la categoría en todos los productos', () {
      agregar('Coca', 'Bebdas');
      agregar('Jugo', 'Bebdas');
      agregar('Harina', 'Ingredientes');

      expect(cuantosEnCategoria('Bebdas'), 2);
      expect(renombrarCategoria('Bebdas', 'Bebidas'), isNull);
      expect(categoriasDeInventario(), ['Bebidas', 'Ingredientes']);
      expect(cuantosEnCategoria('Bebidas'), 2);
    });

    test('si ya existe (aunque cambien mayúsculas) las fusiona', () {
      agregar('Coca', 'bebidas');
      agregar('Jugo', 'Bebidas');

      expect(categoriaExistente('bebidas', 'bebidas'), 'Bebidas');
      expect(renombrarCategoria('bebidas', 'bebidas'), isNull);
      expect(categoriasDeInventario(), ['Bebidas']);
      expect(cuantosEnCategoria('Bebidas'), 2);
    });

    test('con el nombre vacío marca error y no cambia nada', () {
      agregar('Coca', 'Bebidas');
      expect(renombrarCategoria('Bebidas', '   '), isNotNull);
      expect(categoriasDeInventario(), ['Bebidas']);
    });

    test('no toca los productos de otro negocio', () {
      agregar('Coca', 'Bebdas');
      productos.add(Producto(
        id: 'x',
        dueno: 'otro@abasto.com',
        nombre: 'Agua',
        categoria: 'Bebdas',
        unidad: 'pzas',
        cantidad: 1,
        stockMinimo: 0,
      ));

      renombrarCategoria('Bebdas', 'Bebidas');
      expect(productos.firstWhere((p) => p.id == 'x').categoria, 'Bebdas');
    });

    test('también sirve para el catálogo del proveedor', () async {
      await iniciarSesion('proveedor@abasto.com', '123456');
      guardarItemCatalogo(null,
          nombre: 'Leche',
          descripcion: '',
          categoria: 'Lacteos',
          unidad: 'L',
          precio: 20,
          disponible: true);
      guardarItemCatalogo(null,
          nombre: 'Queso',
          descripcion: '',
          categoria: 'Lacteos',
          unidad: 'kg',
          precio: 90,
          disponible: true);

      expect(cuantosEnCategoriaCatalogo('Lacteos'), 2);
      expect(renombrarCategoriaCatalogo('Lacteos', 'Lácteos'), isNull);
      expect(categoriasDeCatalogo(), ['Lácteos']);
    });
  });
}
