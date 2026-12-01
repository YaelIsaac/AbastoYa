'use strict';

// ============================================================
//  CAMBIAR CONTRASEÑA
//  Cambia la contraseña de una cuenta de Firebase Authentication.
//  Uso:   node cambiar_password.js correo@ejemplo.com
//  Te pide la contraseña nueva en la terminal (no se ve al escribirla).
//  También cierra las sesiones abiertas de esa cuenta.
// ============================================================

const fs = require('fs');
const path = require('path');
const readline = require('readline');
const admin = require('firebase-admin');

const correo = (process.argv[2] || '').trim().toLowerCase();
if (!correo) {
  console.error('Uso: node cambiar_password.js correo@ejemplo.com');
  process.exit(1);
}

const ruta =
  process.env.GOOGLE_APPLICATION_CREDENTIALS || path.join(__dirname, 'serviceAccountKey.json');
if (!fs.existsSync(ruta)) {
  console.error(`No encuentro la llave de servicio en: ${ruta}`);
  process.exit(1);
}

// Pregunta en la terminal sin mostrar lo que se escribe
function pedirOculto(pregunta) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({
      input: process.stdin,
      output: process.stdout,
      terminal: true,
    });
    rl._writeToOutput = (texto) => {
      if (texto.includes(pregunta)) process.stdout.write(texto);
      else if (texto.includes('\n') || texto.includes('\r')) process.stdout.write('\n');
    };
    rl.question(pregunta, (respuesta) => {
      rl.close();
      resolve(respuesta);
    });
  });
}

async function main() {
  admin.initializeApp({
    credential: admin.credential.cert(JSON.parse(fs.readFileSync(ruta, 'utf8'))),
  });

  const nueva = await pedirOculto(`Contraseña nueva para ${correo} (mínimo 8 caracteres): `);
  if (nueva.length < 8) {
    console.error('Muy corta: usa al menos 8 caracteres.');
    process.exit(1);
  }
  const repetida = await pedirOculto('Repite la contraseña: ');
  if (nueva !== repetida) {
    console.error('No coinciden. No se cambió nada.');
    process.exit(1);
  }

  const usuario = await admin.auth().getUserByEmail(correo);
  await admin.auth().updateUser(usuario.uid, { password: nueva });
  await admin.auth().revokeRefreshTokens(usuario.uid);
  console.log(`Listo: la contraseña de ${correo} se cambió y se cerraron sus sesiones.`);
}

main().catch((e) => {
  console.error('Error:', e.message);
  process.exit(1);
});
