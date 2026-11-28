'use strict';

// ============================================================
//  MENSAJES
//  Funciones "puras": reciben datos y devuelven el aviso que hay que mandar
//  ({ para, titulo, texto, canal, tipo, id }) o null si no hay que avisar.
//  No usan Firebase, por eso se pueden probar sin internet.
//
//  canal: 'pedidos' o 'stock' (los mismos canales que crea la app).
// ============================================================

const CANAL_PEDIDOS = 'pedidos';
const CANAL_STOCK = 'stock';

function dinero(n) {
  return Number(n || 0).toLocaleString('es-MX', {
    style: 'currency',
    currency: 'MXN',
  });
}

// Avisos por un pedido. "estado" es el estado actual del pedido.
// nombres = { proveedor: 'Lácteos del Bajío', negocio: 'Mi Negocio' }
function avisoDePedido(pedido, estado, nombres) {
  const num = pedido.numero;
  const base = { tipo: 'pedido', id: pedido.id, canal: CANAL_PEDIDOS };
  switch (estado) {
    case 'nuevo':
      return {
        ...base,
        para: pedido.proveedor,
        titulo: `Pedido nuevo #${num}`,
        texto: `${nombres.negocio} te hizo un pedido por ${dinero(pedido.total)}.`,
      };
    case 'aceptado':
      return {
        ...base,
        para: pedido.negocio,
        titulo: `Pedido #${num} aceptado`,
        texto: `${nombres.proveedor} aceptó tu pedido.`,
      };
    case 'enviado':
      return {
        ...base,
        para: pedido.negocio,
        titulo: `Pedido #${num} enviado`,
        texto: `${nombres.proveedor} ya envió tu pedido.`,
      };
    case 'entregado':
      return {
        ...base,
        para: pedido.negocio,
        titulo: `Pedido #${num} entregado`,
        texto: `Tu pedido de ${nombres.proveedor} fue entregado. Recuerda recibirlo en tu inventario.`,
      };
    case 'rechazado':
      return {
        ...base,
        para: pedido.negocio,
        titulo: `Pedido #${num} rechazado`,
        texto: `${nombres.proveedor} no pudo aceptar tu pedido.`,
      };
    case 'cancelado':
      return {
        ...base,
        para: pedido.proveedor,
        titulo: `Pedido #${num} cancelado`,
        texto: `${nombres.negocio} canceló el pedido.`,
      };
    default:
      return null;
  }
}

// Avisos por la relación proveedor - negocio
function avisoDeVinculo(vinculo, estado, nombres) {
  const base = { tipo: 'vinculo', id: vinculo.id, canal: CANAL_PEDIDOS };
  if (estado === 'pendiente') {
    return {
      ...base,
      para: vinculo.proveedor,
      titulo: 'Solicitud de cliente nuevo',
      texto: `${nombres.negocio} quiere ser tu cliente.`,
    };
  }
  if (estado === 'activo') {
    return {
      ...base,
      para: vinculo.negocio,
      titulo: 'Solicitud aceptada',
      texto: `${nombres.proveedor} ya es tu proveedor. ¡Ya puedes hacerle pedidos!`,
    };
  }
  return null; // rechazado / inactivo: no se avisa
}

function avisoDeAbono(abono, nombres) {
  return {
    tipo: 'abono',
    id: abono.id,
    canal: CANAL_PEDIDOS,
    para: abono.negocio,
    titulo: 'Abono registrado',
    texto: `${nombres.proveedor} registró un abono de ${dinero(abono.monto)}.`,
  };
}

// Recordatorio diario: recibe TODOS los productos y devuelve un aviso por
// cada negocio que tenga productos en o por debajo del mínimo.
function avisosDeStockBajo(productos) {
  const porDueno = new Map();
  for (const p of productos) {
    if (!p.dueno) continue;
    if (Number(p.cantidad) <= Number(p.stockMinimo)) {
      if (!porDueno.has(p.dueno)) porDueno.set(p.dueno, []);
      porDueno.get(p.dueno).push(p.nombre);
    }
  }
  const avisos = [];
  for (const [dueno, nombres] of porDueno) {
    const n = nombres.length;
    const lista = nombres.slice(0, 3).join(', ') + (n > 3 ? '...' : '');
    avisos.push({
      tipo: 'stock',
      id: '',
      canal: CANAL_STOCK,
      para: dueno,
      titulo: n === 1 ? '1 producto con stock bajo' : `${n} productos con stock bajo`,
      texto: `Revisa tu inventario: ${lista}.`,
    });
  }
  return avisos;
}

module.exports = {
  CANAL_PEDIDOS,
  CANAL_STOCK,
  dinero,
  avisoDePedido,
  avisoDeVinculo,
  avisoDeAbono,
  avisosDeStockBajo,
};
