# Ficha de distribución: AbastoYa

**Versión distribuida:** 1.0.0 (compilación 1)
**Ruta de distribución:** GitHub Releases (APK para Android)
**Enlace de descarga:** https://github.com/YaelIsaac/AbastoYa/releases

## Título
AbastoYa

## Descripción corta
Controla el inventario de tu negocio y haz pedidos a tus proveedores desde el celular, con avisos en tiempo real.

## Descripción larga
AbastoYa conecta a negocios con sus proveedores.

Si tienes un negocio, registra tus productos por categoría, lleva entradas y salidas de inventario, define un stock mínimo y recibe un aviso cuando algo se esté acabando. Elige a tus proveedores, haz pedidos desde su catálogo y, cuando llegan, pásalos a tu inventario con un toque.

Si eres proveedor, publica tu catálogo con precios, atiende las solicitudes de tus clientes, acepta y entrega pedidos, registra los abonos y consulta cuánto te debe cada cliente. También puedes guardar tus datos para recibir transferencias.

Las notificaciones te avisan de un pedido nuevo, de que tu pedido fue aceptado, enviado o entregado, de una solicitud nueva o de un abono, aunque la app esté cerrada. Los datos se guardan en la nube y se actualizan entre celulares.

Requisitos: Android con Google Play Services e internet.

## Categoría
Negocios / Productividad

## Capturas
Agregar en `docs/distribucion/capturas/` capturas reales de: inicio de sesión, inventario, renombrar categoría, nuevo pedido, notificación de pedido nuevo, pedido del proveedor y abono.
Usar solo las cuentas de ejemplo; no mostrar datos de personas reales.

## Ícono
`docs/distribucion/icono-512.png`

## Nota de privacidad
**Qué datos recopila:** nombre, nombre del negocio o empresa, correo electrónico, teléfono, dirección del negocio (opcional), los productos e inventario que registras, tus pedidos, abonos y movimientos, y un identificador de tu celular para enviarte notificaciones.

**Para qué:** crear tu cuenta, identificarte, mostrar tu inventario y tus pedidos, y comunicar a negocios y proveedores entre sí.

**Quién puede verlos:** los proveedores registrados pueden ver el nombre, empresa, teléfono, dirección y correo de los negocios, y los negocios los de los proveedores. Los pedidos, abonos y datos de cobro solo los ven las dos partes involucradas (los datos de cobro, solo clientes con relación activa). El administrador puede ver el resumen de la plataforma.

**Dónde se guardan:** en Google Firebase (Authentication y Firestore). La contraseña la maneja Firebase Authentication y la app no puede verla. Esta es una versión de prueba escolar.

**Cómo pedir que se borren tus datos:** escribe al contacto de abajo.

**Contacto:** [escribe aquí tu correo institucional o del proyecto]

## Notas de versión (v1.0.0)
- Primera versión de prueba.
- Inventario con categorías editables, pedidos entre negocios y proveedores, abonos, reportes y administración de cuentas.
- Notificaciones push (requieren el servidor de avisos encendido).

**Limitaciones conocidas:** hacer un pedido requiere internet; los avisos push dependen del servidor de avisos; solo Android; el APK no viene de una tienda, por eso Android pide permiso para instalarlo.
