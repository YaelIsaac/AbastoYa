'use strict';

// ============================================================
//  SERVIDOR DE NOTIFICACIONES DE ABASTOYA
//  Se queda "escuchando" Firestore. Cuando alguien crea o cambia un pedido,
//  una solicitud de cliente o un abono, busca los celulares del destinatario
//  (colección tokens) y le manda la notificación push con Firebase Cloud
//  Messaging. Así llega aunque la app esté cerrada.
//  Además, una vez al día recuerda los productos con stock bajo.
//
//  Cómo correrlo: ver server/README.md
// ============================================================

const fs = require('fs');
const http = require('http');
const path = require('path');
const admin = require('firebase-admin');

const { crearEnviador } = require('./enviador');
const { procesarPedido, procesarVinculo, procesarAbono } = require('./avisos');
const { avisosDeStockBajo } = require('./mensajes');
const { diaSiEsHora } = require('./reloj');

const PUERTO = Number(process.env.PORT || 8080);
const ZONA = process.env.ZONA_HORARIA || 'America/Mexico_City';
const HORA_RECORDATORIO = process.env.HORA_RECORDATORIO || '09:00';

function credencial() {
  // En un hosting se puede pasar el JSON completo en una variable de entorno
  if (process.env.FIREBASE_SERVICE_ACCOUNT) {
    return admin.credential.cert(JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT));
  }
  const ruta =
    process.env.GOOGLE_APPLICATION_CREDENTIALS ||
    path.join(__dirname, 'serviceAccountKey.json');
  if (!fs.existsSync(ruta)) {
    console.error(
      `No encuentro la llave de servicio en: ${ruta}\n` +
        'Descárgala en Firebase > Configuración del proyecto > Cuentas de servicio\n' +
        'y guárdala como server/serviceAccountKey.json (NUNCA la subas a GitHub).'
    );
    process.exit(1);
  }
  return admin.credential.cert(JSON.parse(fs.readFileSync(ruta, 'utf8')));
}

admin.initializeApp({ credential: credencial() });
const db = admin.firestore();
const enviarPush = crearEnviador(db, admin.messaging());

// ---- nombre de empresa de un correo (con memoria de 1 minuto) ----
const memoria = new Map();
async function nombreDe(correo) {
  const guardado = memoria.get(correo);
  if (guardado && Date.now() - guardado.cuando < 60000) return guardado.nombre;
  let nombre = correo;
  try {
    const doc = await db.collection('usuarios').doc(correo).get();
    const d = doc.data();
    if (d) nombre = d.empresa || d.nombre || correo;
  } catch (e) {
    console.error('No se pudo leer el usuario', correo, e.message);
  }
  memoria.set(correo, { nombre, cuando: Date.now() });
  return nombre;
}

const ctx = {
  nombreDe,
  async enviar(aviso) {
    const r = await enviarPush(aviso);
    console.log(`Aviso "${aviso.titulo}" para ${aviso.para} -> ${r.enviados} celular(es)`);
  },
  async marcar(coleccion, id, campos) {
    await db.collection(coleccion).doc(id).update(campos);
  },
};

// Los cambios se atienden de uno en uno para no mezclar avisos
let cola = Promise.resolve();
function encolar(trabajo, que) {
  cola = cola.then(trabajo).catch((e) => console.error(`Error en ${que}:`, e.message));
}

function escuchar(coleccion, procesar) {
  db.collection(coleccion).onSnapshot(
    (snap) => {
      for (const cambio of snap.docChanges()) {
        if (cambio.type === 'removed') continue;
        const id = cambio.doc.id;
        const datos = cambio.doc.data();
        encolar(() => procesar(id, datos, ctx), `${coleccion}/${id}`);
      }
    },
    (e) => console.error(`No se pudo escuchar ${coleccion}:`, e.message)
  );
  console.log(`Escuchando ${coleccion}...`);
}

escuchar('pedidos', procesarPedido);
escuchar('vinculos', procesarVinculo);
escuchar('abonos', procesarAbono);

// ---- recordatorio diario de stock bajo ----
let ultimoDia = null;
async function recordatorioDeStock() {
  const snap = await db.collection('productos').get();
  const productos = snap.docs.map((d) => d.data());
  const avisos = avisosDeStockBajo(productos);
  for (const aviso of avisos) await ctx.enviar(aviso);
  console.log(`Recordatorio de stock: ${avisos.length} negocio(s)`);
}

setInterval(() => {
  const dia = diaSiEsHora(new Date(), ZONA, HORA_RECORDATORIO);
  if (dia && dia !== ultimoDia) {
    ultimoDia = dia;
    encolar(recordatorioDeStock, 'recordatorio de stock');
  }
}, 30000);

// ---- /salud: sirve para comprobar que el servidor está vivo ----
http
  .createServer((req, res) => {
    if (req.url === '/salud') {
      res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('ok');
    } else {
      res.writeHead(404);
      res.end();
    }
  })
  .listen(PUERTO, () => console.log(`Servidor listo. Puerto ${PUERTO} (/salud)`));

process.on('unhandledRejection', (e) => console.error('Error sin atender:', e));
