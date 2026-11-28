'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { crearEnviador } = require('../enviador');

// Firestore falso con la colección tokens
function dbFalso(tokens) {
  const borrados = [];
  return {
    borrados,
    collection(nombre) {
      assert.strictEqual(nombre, 'tokens');
      return {
        where(campo, op, valor) {
          const filtrados = tokens.filter((t) => t[campo] === valor);
          return {
            async get() {
              return {
                empty: filtrados.length === 0,
                docs: filtrados.map((t) => ({ id: t.token })),
              };
            },
          };
        },
        doc(id) {
          return {
            async delete() {
              borrados.push(id);
            },
          };
        },
      };
    },
  };
}

const log = { log() {} };
const aviso = { para: 'a@x.com', titulo: 'Hola', texto: 'Texto', canal: 'pedidos', tipo: 'pedido', id: 'p1' };

test('manda el aviso a todos los celulares del correo', async () => {
  const db = dbFalso([
    { token: 't1', correo: 'a@x.com' },
    { token: 't2', correo: 'a@x.com' },
    { token: 't3', correo: 'otro@x.com' },
  ]);
  let enviado;
  const messaging = {
    async sendEachForMulticast(m) {
      enviado = m;
      return { successCount: m.tokens.length, responses: m.tokens.map(() => ({ success: true })) };
    },
  };
  const r = await crearEnviador(db, messaging, log)(aviso);
  assert.deepStrictEqual(enviado.tokens, ['t1', 't2']);
  assert.strictEqual(enviado.notification.title, 'Hola');
  assert.strictEqual(enviado.android.notification.channelId, 'pedidos');
  assert.strictEqual(r.enviados, 2);
});

test('si no hay celulares registrados no manda nada', async () => {
  const db = dbFalso([]);
  const messaging = {
    async sendEachForMulticast() {
      throw new Error('no debía llamarse');
    },
  };
  const r = await crearEnviador(db, messaging, log)(aviso);
  assert.strictEqual(r.enviados, 0);
});

test('borra los tokens que Firebase dice que ya no existen', async () => {
  const db = dbFalso([
    { token: 'bueno', correo: 'a@x.com' },
    { token: 'muerto', correo: 'a@x.com' },
    { token: 'fallo-raro', correo: 'a@x.com' },
  ]);
  const messaging = {
    async sendEachForMulticast() {
      return {
        successCount: 1,
        responses: [
          { success: true },
          { success: false, error: { code: 'messaging/registration-token-not-registered' } },
          { success: false, error: { code: 'messaging/internal-error' } },
        ],
      };
    },
  };
  await crearEnviador(db, messaging, log)(aviso);
  assert.deepStrictEqual(db.borrados, ['muerto']);
});
