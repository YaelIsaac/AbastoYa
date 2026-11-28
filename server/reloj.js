'use strict';

// Dice si "ahora" es la hora del recordatorio diario en la zona horaria dada.
// hhmm tiene el formato '09:00'. Devuelve el día (AAAA-MM-DD) si ya es la hora,
// o null si todavía no. Así el servidor sabe en qué día mandó el último aviso.
function diaSiEsHora(fecha, zona, hhmm) {
  const partes = new Intl.DateTimeFormat('en-CA', {
    timeZone: zona,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  }).formatToParts(fecha);
  const v = {};
  for (const p of partes) v[p.type] = p.value;
  const hora = `${v.hour}:${v.minute}`;
  return hora === hhmm ? `${v.year}-${v.month}-${v.day}` : null;
}

module.exports = { diaSiEsHora };
