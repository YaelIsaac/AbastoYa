'use strict';

// ============================================================
//  ENVIADOR
//  Manda un aviso a todos los celulares donde ese correo tiene la sesión
//  abierta (cada celular dejó su token en la colección "tokens").
//  Si Firebase dice que un token ya no sirve (se desinstaló la app), lo borra.
// ============================================================

const TOKENS_MUERTOS = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

// "db" es Firestore del Admin SDK y "messaging" es admin.messaging()
function crearEnviador(db, messaging, log = console) {
  return async function enviar(aviso) {
    const snap = await db.collection('tokens').where('correo', '==', aviso.para).get();
    if (snap.empty) return { enviados: 0 };

    const tokens = snap.docs.map((d) => d.id);
    const respuesta = await messaging.sendEachForMulticast({
      tokens,
      notification: { title: aviso.titulo, body: aviso.texto },
      data: { tipo: String(aviso.tipo || ''), id: String(aviso.id || '') },
      android: {
        priority: 'high',
        notification: { channelId: aviso.canal },
      },
    });

    // limpiar tokens que ya no existen
    const borrar = [];
    respuesta.responses.forEach((r, i) => {
      if (!r.success && r.error && TOKENS_MUERTOS.has(r.error.code)) {
        borrar.push(tokens[i]);
      }
    });
    await Promise.all(borrar.map((t) => db.collection('tokens').doc(t).delete()));
    if (borrar.length) log.log(`Tokens borrados: ${borrar.length}`);

    return { enviados: respuesta.successCount };
  };
}

module.exports = { crearEnviador, TOKENS_MUERTOS };
