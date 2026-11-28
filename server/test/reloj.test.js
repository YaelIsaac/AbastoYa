'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { diaSiEsHora } = require('../reloj');

test('a las 09:00 de México devuelve el día', () => {
  // 15:00 UTC = 09:00 en Ciudad de México (UTC-6, sin horario de verano)
  const f = new Date('2026-03-10T15:00:30Z');
  assert.strictEqual(diaSiEsHora(f, 'America/Mexico_City', '09:00'), '2026-03-10');
});

test('en otra hora devuelve null', () => {
  const f = new Date('2026-03-10T16:00:00Z');
  assert.strictEqual(diaSiEsHora(f, 'America/Mexico_City', '09:00'), null);
});

test('respeta la zona horaria (el día puede ser distinto al de UTC)', () => {
  // 03:30 UTC del día 11 = 21:30 del día 10 en México
  const f = new Date('2026-03-11T03:30:00Z');
  assert.strictEqual(diaSiEsHora(f, 'America/Mexico_City', '21:30'), '2026-03-10');
});
