# Servidor de notificaciones de AbastoYa

Este programa (Node.js) se queda escuchando Firestore. Cuando pasa algo
importante manda una notificación push con Firebase Cloud Messaging (FCM), y
llega **aunque la app esté cerrada**:

| Pasa esto | Le avisa a |
|---|---|
| Pedido nuevo | Proveedor |
| Solicitud de cliente nuevo | Proveedor |
| Pedido cancelado por el negocio | Proveedor |
| Pedido aceptado / enviado / entregado | Negocio |
| Pedido rechazado | Negocio |
| Solicitud aceptada | Negocio |
| Abono registrado | Negocio |
| Recordatorio diario de stock bajo (9:00) | Negocio |

> El aviso de "stock bajo" al registrar una salida lo genera la propia app
> (notificación local); el servidor solo manda el recordatorio de cada día.

## Archivos

- `servidor.js`: arranca todo (escucha pedidos, vínculos y abonos, y el recordatorio diario).
- `avisos.js`: decide si un cambio merece aviso y evita avisar dos veces (campo `avisado`).
- `mensajes.js`: los textos de cada notificación.
- `enviador.js`: busca los celulares del destinatario (colección `tokens`) y manda el push.
- `reloj.js`: calcula la hora del recordatorio diario.
- `semilla.js`: crea las 3 cuentas de ejemplo en Firebase (se corre una vez).
- `test/`: pruebas (`npm test`), no necesitan internet.

## Cómo correrlo

1. Instalar: `cd server` y `npm install`.
2. En Firebase: **Configuración del proyecto → Cuentas de servicio → Generar nueva clave privada**.
   Guarda el archivo como `server/serviceAccountKey.json`.
   **Esa llave es como la contraseña de todo tu proyecto: no la subas a GitHub
   ni la compartas.** Ya está en el `.gitignore`.
3. Crear las cuentas de ejemplo (una sola vez): `node semilla.js`
   (o `node semilla.js --ejemplo` para que además haya una relación y un catálogo de prueba).
4. Arrancar: `npm start`. Para ver que está vivo: <http://localhost:8080/salud>.

Variables opcionales: `PORT`, `ZONA_HORARIA` (por defecto `America/Mexico_City`),
`HORA_RECORDATORIO` (por defecto `09:00`), `GOOGLE_APPLICATION_CREDENTIALS`
(otra ruta para la llave) o `FIREBASE_SERVICE_ACCOUNT` (el JSON completo, para hostings).

## Cosas que hay que saber

- **El servidor tiene que estar encendido** para que lleguen los avisos. Si está
  apagado no se pierde nada: al volver a arrancar manda los que faltaron.
- Corre **una sola copia** a la vez; si no, los avisos se duplican.
- Es gratis porque no usa Cloud Functions (esas piden tarjeta). A cambio, lo
  tienes que dejar corriendo tú: tu computadora, o un celular viejo con Termux.
