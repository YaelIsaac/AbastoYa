'use strict';

// ============================================================
//  SEMILLA
//  Crea en Firebase las 3 cuentas de ejemplo que antes estaban escritas en el
//  código (contraseña 123456) para poder probar la app:
//     admin@abasto.com   proveedor@abasto.com   negocio@abasto.com
//  La contraseña inicial sale de la variable SEMILLA_PASSWORD (si no existe usa
//  una de prueba). DESPUÉS de crearlas cambia las contraseñas con
//  node cambiar_password.js correo@ejemplo.com
//  Se corre UNA vez:   node semilla.js
//  Con datos de ejemplo (relación activa y 3 productos de catálogo):
//                      node semilla.js --ejemplo
//  Si ya existen, no las duplica.
// ============================================================

const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const ruta =
  process.env.GOOGLE_APPLICATION_CREDENTIALS || path.join(__dirname, 'serviceAccountKey.json');
if (!fs.existsSync(ruta)) {
  console.error(`No encuentro la llave de servicio en: ${ruta}`);
  process.exit(1);
}
admin.initializeApp({ credential: admin.credential.cert(JSON.parse(fs.readFileSync(ruta, 'utf8'))) });
const db = admin.firestore();

const PASSWORD = process.env.SEMILLA_PASSWORD || '123456';

const CUENTAS = [
  {
    correo: 'admin@abasto.com',
    nombre: 'Administrador',
    empresa: 'AbastoYa',
    rol: 'admin',
    telefono: '',
    direccion: '',
    giro: '',
    codigo: '',
    verificado: false,
    activo: true,
  },
  {
    correo: 'proveedor@abasto.com',
    nombre: 'Juan Pérez',
    empresa: 'Lácteos del Bajío',
    rol: 'proveedor',
    telefono: '4611234567',
    direccion: '',
    giro: 'Lácteos y abarrotes',
    codigo: 'PROV01',
    verificado: true,
    activo: true,
  },
  {
    correo: 'negocio@abasto.com',
    nombre: 'María López',
    empresa: 'Mi Negocio',
    rol: 'negocio',
    telefono: '4617654321',
    direccion: 'Calle Hidalgo 123, Centro',
    giro: '',
    codigo: '',
    verificado: false,
    activo: true,
  },
];

async function crearCuenta(c) {
  try {
    await admin.auth().getUserByEmail(c.correo);
    console.log(`Ya existía en Auth: ${c.correo}`);
  } catch (e) {
    if (e.code !== 'auth/user-not-found') throw e;
    // emailVerified: true para que las cuentas de ejemplo puedan aceptar invitaciones
    await admin.auth().createUser({ email: c.correo, password: PASSWORD, emailVerified: true });
    console.log(`Creada en Auth: ${c.correo}`);
  }
  await db.collection('usuarios').doc(c.correo).set(c, { merge: true });
}

async function main() {
  for (const c of CUENTAS) await crearCuenta(c);

  // PROV01 ya está usado, el siguiente proveedor que se registre será PROV02
  const contador = db.collection('contadores').doc('proveedores');
  const actual = (await contador.get()).data();
  if (!actual || actual.valor < 1) await contador.set({ valor: 1 });

  if (process.argv.includes('--ejemplo')) {
    const prov = 'proveedor@abasto.com';
    const neg = 'negocio@abasto.com';
    await db.collection('vinculos').doc(`${prov}__${neg}`).set(
      {
        proveedor: prov,
        negocio: neg,
        estado: 'activo',
        notas: '',
        actualizado: Date.now(),
        avisado: 'activo', // para que el servidor no mande aviso por esto
      },
      { merge: true }
    );
    await db.collection('cobros').doc(prov).set(
      { titular: 'Juan Pérez', banco: 'BBVA', cuenta: '0123456789', instrucciones: 'Pon tu nombre en el concepto' },
      { merge: true }
    );
    const items = [
      ['demo-leche', 'Leche entera', 'Lácteos', 'L', 24],
      ['demo-queso', 'Queso panela', 'Lácteos', 'kg', 120],
      ['demo-crema', 'Crema', 'Lácteos', 'L', 45],
    ];
    for (const [id, nombre, categoria, unidad, precio] of items) {
      await db.collection('catalogo').doc(id).set(
        { proveedor: prov, nombre, descripcion: '', categoria, unidad, precio, disponible: true },
        { merge: true }
      );
    }
    console.log('Datos de ejemplo creados (relación activa + 3 productos de catálogo).');
  }
  console.log('Listo.');
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
