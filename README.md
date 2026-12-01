# AbastoYa

App móvil hecha con Flutter para que **los negocios lleven su inventario y pidan a sus proveedores**,
y para que **los proveedores administren su catálogo, clientes, pedidos y cobros**.
Proyecto de la materia Desarrollo de Aplicaciones Móviles, Universidad Tecnológica del Norte de Guanajuato (UTNG).

## Qué hace

| Rol | Funciones |
|---|---|
| **Negocio** | Inventario con categorías y stock mínimo, entradas y salidas, avisos de stock bajo, solicitar proveedores (por código o buscador), hacer pedidos del catálogo, recibir pedidos al inventario, reportes |
| **Proveedor** | Catálogo con precios, clientes (solicitudes, invitaciones por correo), pedidos (aceptar, enviar, entregar), abonos y saldo por cliente, datos para transferencias, reportes |
| **Administrador** | Resumen de la plataforma, verificar proveedores y suspender o reactivar cuentas |

Detalles útiles:

- **Corregir categorías:** mantén pulsada una categoría (en inventario o en el catálogo) para renombrarla; se cambia en todos sus productos y, si ya existe una con ese nombre, se fusionan.
- **Notificaciones push** aunque la app esté cerrada (pedido nuevo, pedido aceptado/enviado/entregado, solicitud, abono...) y aviso local cuando un producto baja de su mínimo.
- Los datos se guardan en la nube y se actualizan en tiempo real entre celulares.

## Tecnologías

Flutter (Material 3) · Firebase Authentication · Cloud Firestore · Firebase Cloud Messaging ·
`flutter_local_notifications` · servidor de avisos en Node.js (`server/`).
Todo funciona en el plan gratuito de Firebase (Spark), sin tarjeta.

## Instalar la app (APK de prueba, Android)

1. Descarga `AbastoYa-v1.0.0.apk` desde la sección **Releases** de este repositorio.
2. Ábrelo en tu celular. Android pedirá permitir instalar apps de esta fuente (es normal en APK que no vienen de Play Store); acepta solo si confías en quien te lo compartió.
3. Abre AbastoYa y pulsa **Crear cuenta** (como negocio o como proveedor). Para probar pedidos necesitas las dos:
   un proveedor (al registrarse recibe un código, por ejemplo `PROV02`) y un negocio que lo solicite con ese código.
   Las cuentas de administrador y de ejemplo no se publican.
4. Acepta el permiso de notificaciones.

Requiere Android con Google Play Services e internet. **Para recibir notificaciones push el servidor de avisos debe estar encendido** (ver más abajo); el resto de la app funciona sin él.

## Correr el proyecto desde el código

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Este repositorio incluye la configuración de cliente de Firebase de este proyecto
(`android/app/google-services.json` y `lib/firebase_options.dart`). Esos archivos identifican el proyecto,
no son contraseñas: lo que protege los datos son las reglas de `firestore.rules`.
Si quieres usar **tu propio** proyecto de Firebase: crea uno nuevo, ejecuta `flutterfire configure`,
activa Authentication (correo y contraseña) y Firestore, y sube las reglas con
`firebase deploy --only firestore:rules`.

### Servidor de notificaciones

Está en [`server/`](server/README.md). Necesita una llave de servicio de Firebase que **nunca** se sube al repositorio
(`server/serviceAccountKey.json` está en el `.gitignore`).

```bash
cd server
npm install
node semilla.js --ejemplo   # crea cuentas de ejemplo (una sola vez; después cambia sus contraseñas)
npm start
```

## Generar el APK de publicación

```bash
flutter build apk --release
```

El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.
Para firmarlo con tu propia llave crea `android/key.properties` (no se sube a GitHub):

```
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=C:/ruta/segura/upload-keystore.jks
```

Sin ese archivo, el APK release se firma con la llave de depuración (sirve para pruebas, no para una tienda).

## Seguridad y privacidad

- Las contraseñas las guarda Firebase Authentication; la app y el servidor nunca las ven.
- `firestore.rules` limita qué puede leer y escribir cada rol.
- El `.gitignore` excluye `serviceAccountKey.json`, `key.properties`, `*.jks`, `*.keystore` y `.env`.
- Qué datos recopila la app y para qué: ver [la ficha de distribución](docs/FICHA_DISTRIBUCION.md).

## Estructura

```
lib/            código de la app (screens, models, servicios, widgets)
lib/servicios/  Firestore, Firebase Auth y notificaciones
server/         servidor de notificaciones push (Node.js) y pruebas
test/           pruebas de la app
docs/           ficha de distribución y evidencias
firestore.rules reglas de seguridad de la base de datos
```
