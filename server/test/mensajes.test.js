'use strict';
const test = require('node:test');
const assert = require('node:assert');
const {
  avisoDePedido,
  avisoDeVinculo,
  avisoDeAbono,
  avisosDeStockBajo,
} = require('../mensajes');

const nombres = { proveedor: 'Lácteos del Bajío', negocio: 'Mi Negocio' };
const pedido = {
  id: 'p1',
  numero: 7,
  proveedor: 'prov@x.com',
  negocio: 'neg@x.com',
  total: 1234.5,
};

test('pedido nuevo avisa al proveedor', () => {
  const a = avisoDePedido(pedido, 'nuevo', nombres);
  assert.strictEqual(a.para, 'prov@x.com');
  assert.match(a.titulo, /Pedido nuevo #7/);
  assert.match(a.texto, /Mi Negocio/);
  assert.match(a.texto, /1,234\.50/);
  assert.strictEqual(a.canal, 'pedidos');
});

test('aceptado, enviado, entregado y rechazado avisan al negocio', () => {
  for (const estado of ['aceptado', 'enviado', 'entregado', 'rechazado']) {
    const a = avisoDePedido(pedido, estado, nombres);
    assert.strictEqual(a.para, 'neg@x.com', estado);
    assert.match(a.titulo, /#7/);
  }
});

test('pedido cancelado avisa al proveedor', () => {
  const a = avisoDePedido(pedido, 'cancelado', nombres);
  assert.strictEqual(a.para, 'prov@x.com');
  assert.match(a.titulo, /cancelado/);
});

test('un estado desconocido no avisa', () => {
  assert.strictEqual(avisoDePedido(pedido, 'raro', nombres), null);
});

test('solicitud nueva avisa al proveedor y aceptada al negocio', () => {
  const v = { id: 'v', proveedor: 'prov@x.com', negocio: 'neg@x.com' };
  const nueva = avisoDeVinculo(v, 'pendiente', nombres);
  assert.strictEqual(nueva.para, 'prov@x.com');
  assert.match(nueva.titulo, /Solicitud de cliente nuevo/);
  const ok = avisoDeVinculo(v, 'activo', nombres);
  assert.strictEqual(ok.para, 'neg@x.com');
  assert.match(ok.titulo, /Solicitud aceptada/);
});

test('rechazar o desactivar una relación no manda aviso', () => {
  const v = { id: 'v', proveedor: 'a', negocio: 'b' };
  assert.strictEqual(avisoDeVinculo(v, 'rechazado', nombres), null);
  assert.strictEqual(avisoDeVinculo(v, 'inactivo', nombres), null);
});

test('abono avisa al negocio con el monto', () => {
  const a = avisoDeAbono({ id: 'a', negocio: 'neg@x.com', monto: 500 }, nombres);
  assert.strictEqual(a.para, 'neg@x.com');
  assert.match(a.texto, /500/);
});

test('stock bajo: un aviso por negocio, solo con productos en el mínimo o menos', () => {
  const avisos = avisosDeStockBajo([
    { dueno: 'a@x.com', nombre: 'Leche', cantidad: 1, stockMinimo: 2 },
    { dueno: 'a@x.com', nombre: 'Queso', cantidad: 2, stockMinimo: 2 },
    { dueno: 'a@x.com', nombre: 'Crema', cantidad: 9, stockMinimo: 2 },
    { dueno: 'b@x.com', nombre: 'Pan', cantidad: 10, stockMinimo: 2 },
  ]);
  assert.strictEqual(avisos.length, 1);
  assert.strictEqual(avisos[0].para, 'a@x.com');
  assert.match(avisos[0].titulo, /2 productos/);
  assert.strictEqual(avisos[0].canal, 'stock');
});

test('stock bajo: con más de 3 productos se acorta la lista', () => {
  const productos = ['A', 'B', 'C', 'D', 'E'].map((n) => ({
    dueno: 'a@x.com',
    nombre: n,
    cantidad: 0,
    stockMinimo: 1,
  }));
  const [aviso] = avisosDeStockBajo(productos);
  assert.match(aviso.texto, /A, B, C\.\.\./);
  assert.match(aviso.titulo, /5 productos/);
});
