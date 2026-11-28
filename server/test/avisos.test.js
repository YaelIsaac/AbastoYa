'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { procesarPedido, procesarVinculo, procesarAbono } = require('../avisos');

function crearCtx() {
  const ctx = {
    enviados: [],
    marcas: [],
    async nombreDe(correo) {
      return `Nombre de ${correo}`;
    },
    async enviar(aviso) {
      ctx.enviados.push(aviso);
    },
    async marcar(coleccion, id, campos) {
      ctx.marcas.push({ coleccion, id, campos });
    },
  };
  return ctx;
}

const pedido = (extra = {}) => ({
  numero: 3,
  proveedor: 'p@x.com',
  negocio: 'n@x.com',
  total: 100,
  estado: 'nuevo',
  ...extra,
});

test('un pedido nuevo manda aviso y se marca como avisado', async () => {
  const ctx = crearCtx();
  assert.strictEqual(await procesarPedido('p1', pedido(), ctx), true);
  assert.strictEqual(ctx.enviados.length, 1);
  assert.strictEqual(ctx.enviados[0].para, 'p@x.com');
  assert.deepStrictEqual(ctx.marcas, [
    { coleccion: 'pedidos', id: 'p1', campos: { avisado: 'nuevo' } },
  ]);
});

test('si el estado ya estaba avisado no se repite (reinicio del servidor)', async () => {
  const ctx = crearCtx();
  assert.strictEqual(await procesarPedido('p1', pedido({ avisado: 'nuevo' }), ctx), false);
  assert.strictEqual(ctx.enviados.length, 0);
  assert.strictEqual(ctx.marcas.length, 0);
});

test('cuando cambia el estado vuelve a avisar', async () => {
  const ctx = crearCtx();
  await procesarPedido('p1', pedido({ estado: 'aceptado', avisado: 'nuevo' }), ctx);
  assert.strictEqual(ctx.enviados.length, 1);
  assert.strictEqual(ctx.enviados[0].para, 'n@x.com');
});

test('los nombres salen del perfil de cada correo', async () => {
  const ctx = crearCtx();
  await procesarPedido('p1', pedido(), ctx);
  assert.match(ctx.enviados[0].texto, /Nombre de n@x\.com/);
});

test('solicitud pendiente avisa al proveedor; rechazada solo se marca', async () => {
  const ctx = crearCtx();
  const v = { proveedor: 'p@x.com', negocio: 'n@x.com' };
  await procesarVinculo('v1', { ...v, estado: 'pendiente' }, ctx);
  assert.strictEqual(ctx.enviados.length, 1);
  assert.strictEqual(await procesarVinculo('v1', { ...v, estado: 'rechazado', avisado: 'pendiente' }, ctx), false);
  assert.strictEqual(ctx.enviados.length, 1);
  assert.deepStrictEqual(ctx.marcas[1].campos, { avisado: 'rechazado' });
});

test('un abono avisa una sola vez', async () => {
  const ctx = crearCtx();
  const datos = { proveedor: 'p@x.com', negocio: 'n@x.com', monto: 50 };
  assert.strictEqual(await procesarAbono('a1', datos, ctx), true);
  assert.strictEqual(await procesarAbono('a1', { ...datos, avisado: true }, ctx), false);
  assert.strictEqual(ctx.enviados.length, 1);
});
