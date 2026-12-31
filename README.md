<p align="center">
  <img src="assets/ventiux_icon.png" width="96" alt="Ventiux" />
</p>

<h1 align="center">Ventiux</h1>

<p align="center">
  Aplicación móvil para gestionar ventas por jornada, inventario de productos, combos, tarjeta de lealtad y reportes en PDF, pensada para funcionar sin conexión con respaldo automático en la nube.
</p>

## Descarga (Android)

Descarga el archivo adecuado desde la [última versión publicada en GitHub Releases](https://github.com/Jonathan-Juarez/ventiux/releases/latest):

| Archivo | Dispositivo recomendado |
| :--- | :--- |
| `app-arm64-v8a-release.apk` | **Android moderno (64 bits)** — recomendado para la mayoría |
| `app-armeabi-v7a-release.apk` | **Android antiguo (32 bits)** |
| `app-x86_64-release.apk` | **Emuladores o tablets x86** |

> Si instalas por primera vez fuera de Play Store, Android te pedirá habilitar *Instalar apps desconocidas* para tu navegador o gestor de archivos.

## Capturas de pantalla

| Productos | Combos | Jornada | Ajustes |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/productos.jpg" width="200" alt="Productos" /> | <img src="docs/screenshots/combos.jpg" width="200" alt="Combos" /> | <img src="docs/screenshots/jornada.jpg" width="200" alt="Jornada" /> | <img src="docs/screenshots/ajustes.jpg" width="200" alt="Ajustes" /> |

## Qué hace

### Productos e inventario
* Búsqueda, vista de detalle (con menú `⋮` para **Editar** o **Eliminar** sin salir) y agregado directo al carrito desde la lista de productos.
* Alta, edición y eliminación de productos con foto recortada en formato cuadrado (`1:1`), **categorías editables** con autocompletado y eliminación, precio de venta, stock actual y costo total de compra para calcular el costo unitario automáticamente.
* Precios por cantidad (paquetes) que se aplican solos al cobrar (por ejemplo, 3 piezas por $50).
* **Tarjeta de lealtad por producto** con meta numérica de piezas para premiar clientes frecuentes.
* Creación de **pedidos** cuando un producto no tiene stock suficiente (`Sin stock` → `Crear pedido`, o `Como pedido` al superar las piezas disponibles).
* Ajuste rápido de stock en dos modos: **Agregar stock** (promedia el costo unitario con la nueva inversión) y **Corregir conteo** (para mermas o errores sin alterar el costo).
* Montos limpios sin `.00` en toda la app y PDFs (muestra centavos solo cuando existen, por ejemplo `$50.10`).
* Exportación del catálogo seleccionado a PDF para compartirlo con clientes.

### Combos
* Creación de combos con 2 o más productos distintos y precio especial, con carrusel manual de las fotos incluidas y vista de detalle con menú `⋮` (**Editar** / **Eliminar**).
* Detección automática en el carrito: si los productos del carrito completan un combo, se aplica el descuento priorizando los combos con más productos distintos, y los sobrantes siguen aprovechando su precio por cantidad.
* Agregado del combo completo al carrito con soporte para registrarlo como **pedido** cuando falta stock de alguno de sus productos.

### Jornadas y cobros
* Organización de ventas por **jornada** (evento o día de venta) con fecha, descripción opcional, descuento porcentual opcional, aviso previo de productos con stock bajo y estado (`Activa` / `Finalizada`).
* **Tarjeta de resumen limpia con 3 desgloses independientes:**
  * **Total cobrado** → abre *Cobrado por método* (`Efectivo`, `Tarjeta` con comisión y neto, `Transferencia`, ganancia extra cobrada por método y sumatoria final).
  * **Ganancia neta** → abre *Detalle de ganancia* (sumatoria clara con inversión y comisiones resaltadas en rojo).
  * **Inversión** → gestiona los gastos manuales y muestra el costo automático de los productos vendidos.
* Cierre de caja con conteo de efectivo físico al finalizar una jornada, calculando diferencia (`Exacto`, `Sobrante` o `Faltante`) y registrándola en el resumen y en el PDF.
* **Comparativa de jornadas:** permite elegir cualquier otra jornada para comparar total cobrado, utilidad neta, inversión y gastos, ticket promedio, tickets y unidades vendidas, descuentos otorgados, desglose por método de pago (`Efectivo`, `Tarjeta`, `Transf.`), producto de mayor utilidad y los 3 más vendidos.
* **Pedidos por surtir:** barra y hoja dedicada que calculan el faltante real por producto comparando pedidos contra stock actual, con botón **Actualizar stock**, etiquetas `Sin stock` / `Faltan X` en cada artículo faltante y bloqueo de **Marcar entregado** hasta contar con inventario suficiente.
* **Cobro guiado y ligero:** entrega (`Entregado` / `Apartado` / `Pedido`), pago (`Contado`, `Abono` o `Pendiente`) en efectivo, tarjeta o transferencia, autocompletado de clientes frecuentes y sección desplegable **`Más opciones`** con **Regalo / cortesía**, **Ganancia extra** y **Nota**.
* **Ganancia extra privada:** se integra al precio visible de los productos en el recibo del cliente (sin mostrarse aparte) y se desglosa únicamente en el detalle interno del ticket, la jornada y el PDF.
* **Comisión de terminal (%)** configurable en Ajustes: se calcula y guarda en cada cobro o abono con tarjeta, reflejándose en el detalle interno del ticket, *Cobrado por método*, *Detalle de ganancia* y el reporte PDF (sin mostrarse al cliente).
* **Transferencia con tarjeta visual, Concepto y QR local:** vista previa en Ajustes, copia rápida con etiqueta exacta (`CLABE` para 18 dígitos / `Tarjeta` para 16) y código QR generado sin internet que incluye monto y concepto.
* **Lealtad y cortesías flexibles:** al canjear sellos (al cobrar o desde el perfil del cliente), el vendedor elige **qué producto y cuántas piezas regalar**. El detalle del ticket distingue `(Regalo · Lealtad)` de `(Regalo)` y muestra explícitamente cuántos sellos se sumaron y cuántos se canjearon en esa venta.
* Calculadora de cambio en efectivo con denominaciones rápidas, seguimiento de apartados y abonos parciales, filtros horizontales de tickets (`Todos`, `Apartados`, `Pedidos`, `Entregados`), edición completa de tickets (respetando productos pagados y regalos) y recibo térmico compartible como imagen.
* Exportación de reporte financiero de la jornada a PDF con visor interno antes de compartir o imprimir.

### Ajustes y respaldos
* Inicio de sesión con Google, **prueba gratuita de 7 días** y gestión de membresía mensual.
* Perfil del negocio (nombre y logo), **tarjeta bancaria con Concepto** y **comisión de terminal (%)** con autoguardado al escribir.
* **Stock mínimo** global para el aviso previo de productos bajos al crear una nueva jornada.
* Gestión de clientes frecuentes (nombre y teléfono opcional) con historial de compras, saldo pendiente y **canje de tarjeta de lealtad** eligiendo producto y cantidad (si hubo un error, eliminar el ticket revierte stock y sellos automáticamente).
* Cambio de tema (`Sistema` / `Claro` / `Oscuro`) con transición circular y opción de **Efecto vidrio** (modo ligero desactivado por defecto para mayor fluidez en equipos antiguos), ambos con persistencia local.
* Navegación adaptativa (barra inferior con deslizamiento horizontal entre secciones sin recargar en móvil, y barra lateral colapsable en pantalla ancha) con confirmación de doble toque para salir en pantallas raíz.
* **Respaldo automático en la nube** configurable (`Apagado`, `Diario`, `Cada 3 días` o `Semanal`) con restauración automática en instalaciones nuevas, además de exportación e importación local en archivo `.zip`.
* Guía inicial interactiva en el primer arranque, disponible en cualquier momento desde Ajustes.
* [Política de privacidad](docs/privacidad.md) · [Términos y condiciones](docs/terminos.md)
