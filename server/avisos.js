'use strict';

const {
  avisoDePedido,
  avisoDeVinculo,
  avisoDeAbono,
} = require('./mensajes');

// ============================================================
//  AVISOS
//  Decide si un documento que cambió en Firestore merece un aviso y lo manda.
//
//  Para no avisar dos veces lo mismo (por ejemplo si el servidor se reinicia),
//  cada documento lleva un campo "avisado" con el último estado que ya se
//  avisó. Solo se manda aviso cuando "avisado" es distinto del estado actual.
//
//  Todo llega por "ctx" para poder probarlo con datos falsos:
//    ctx.enviar(aviso)              manda la notificación
//    ctx.marcar(coleccion, id, {})  guarda el campo avisado en el documento
//    ctx.nombreDe(correo)           nombre de la empresa de ese correo
// ============================================================

async function procesarPedido(id, datos, ctx) {
  const estado = datos.estado;
  if (!estado || datos.avisado === estado) return false;

  const nombres = {
    proveedor: await ctx.nombreDe(datos.proveedor),
    negocio: await ctx.nombreDe(datos.negocio),
  };
  const aviso = avisoDePedido({ ...datos, id }, estado, nombres);
  if (aviso) await ctx.enviar(aviso);
  await ctx.marcar('pedidos', id, { avisado: estado });
  return aviso !== null;
}

async function procesarVinculo(id, datos, ctx) {
  const estado = datos.estado;
  if (!estado || datos.avisado === estado) return false;

  const nombres = {
    proveedor: await ctx.nombreDe(datos.proveedor),
    negocio: await ctx.nombreDe(datos.negocio),
  };
  const aviso = avisoDeVinculo({ ...datos, id }, estado, nombres);
  if (aviso) await ctx.enviar(aviso);
  await ctx.marcar('vinculos', id, { avisado: estado });
  return aviso !== null;
}

async function procesarAbono(id, datos, ctx) {
  if (datos.avisado === true) return false;
  const nombres = { proveedor: await ctx.nombreDe(datos.proveedor) };
  await ctx.enviar(avisoDeAbono({ ...datos, id }, nombres));
  await ctx.marcar('abonos', id, { avisado: true });
  return true;
}

module.exports = { procesarPedido, procesarVinculo, procesarAbono };
