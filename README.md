<p align="center">
  <img src="assets/ventiux_icon.png" width="96" alt="Ventiux" />
</p>

<h1 align="center">Ventiux</h1>

<p align="center">
  Aplicación móvil local para gestionar ventas por jornada, inventario de productos, combos y reportes en PDF sin depender de internet ni servidores externos.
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
* Búsqueda, vista de detalle y agregado directo al carrito desde la lista de productos.
* Alta, edición y eliminación de productos con foto recortada en formato cuadrado (`1:1`), categoría, precio de venta, stock actual y costo total de compra para calcular el costo unitario automáticamente.
* Precios por cantidad (paquetes) que se aplican solos al cobrar (por ejemplo, 3 piezas por $50).
* Creación de **pedidos** cuando un producto no tiene stock suficiente (`Sin stock` → `Crear pedido`, o `Como pedido` al superar las piezas disponibles).
* Ajuste rápido de stock en dos modos: **Agregar stock** (promedia el costo unitario con la nueva inversión) y **Corregir conteo** (para mermas o errores sin alterar el costo).
* Exportación del catálogo seleccionado a PDF para compartirlo con clientes.

### Combos
* Creación de combos con 2 o más productos distintos y precio especial, con carrusel manual de las fotos incluidas y vista de detalle.
* Detección automática en el carrito: si los productos del carrito completan un combo, se aplica el descuento priorizando los combos con más productos distintos, y los sobrantes siguen aprovechando su precio por cantidad.
* Agregado del combo completo al carrito con soporte para registrarlo como **pedido** cuando falta stock de alguno de sus productos.

### Jornadas y cobros
* Organización de ventas por **jornada** (evento o día de venta) con fecha, descripción opcional, descuento porcentual opcional, aviso previo de productos con stock bajo y estado (`Activa` / `Finalizada`).
* Cierre de caja con conteo de efectivo físico al finalizar una jornada, calculando diferencia (`Exacto`, `Sobrante` o `Faltante`) y registrándola en el resumen y en el PDF.
* **Comparativa de jornadas:** permite elegir cualquier otra jornada para comparar total cobrado, utilidad neta, inversión y gastos, ticket promedio, tickets y unidades vendidas, descuentos otorgados, desglose por método de pago (`Efectivo`, `Tarjeta`, `Transf.`), producto de mayor utilidad y los 3 más vendidos.
* **Pedidos por surtir:** barra y hoja dedicada que calculan el faltante real por producto comparando pedidos contra stock actual, con botón **Actualizar stock**, etiquetas `Sin stock` / `Faltan X` en cada artículo faltante y bloqueo de **Marcar entregado** hasta contar con inventario suficiente.
* Cobro flexible con estado de entrega (`Entregado` / `Apartado` / `Pedido`), modo de pago (`Contado`, `Abono` o `Pendiente`) en efectivo, tarjeta o transferencia, y autocompletado de clientes frecuentes.
* Calculadora de cambio en efectivo con denominaciones rápidas y datos bancarios visibles al cobrar por transferencia.
* Seguimiento de apartados y abonos parciales, filtros horizontales de tickets (`Todos`, `Apartados`, `Pedidos`, `Entregados`), cambio rápido a `Entregado`, edición completa de tickets y vista/compartición de recibo.
* Resumen financiero con total cobrado, desglose por método de pago y barra flotante de carrito con margen dinámico.
* Registro de gastos manuales (ingredientes o insumos) sumados automáticamente al costo de los productos vendidos para mostrar la utilidad neta real.
* Exportación de reporte financiero de la jornada a PDF con visor interno antes de compartir o imprimir.

### Notificaciones y recordatorios
* Centro de notificaciones locales con estado visual diferenciado (`Sin leer` / `Leída`), botón **Leer todo** y borrado al deslizar.
* Tres recordatorios automáticos programados en la hora local del dispositivo (sin avisos inmediatos al usar la app ni al abrir la campana):
  * **Respaldo local:** cada 14 días a las 10:00 AM a partir del primer uso con datos reales o del último respaldo exportado.
  * **Pedidos:** diario a la hora en que se creó el pedido (`Pedido por surtir` si falta stock o `Pedido listo para entregar` cuando ya alcanza) hasta entregarlo o eliminarlo.
  * **Saldo pendiente:** cada 3 días exactos desde la fecha y hora original del cobro, actualizando el monto tras cada abono hasta liquidar o eliminar el ticket.

### Ajustes y respaldos
* Datos del negocio (nombre, logo y datos de transferencia) con autoguardado al escribir, reflejados en tickets, cobros y PDFs.
* **Stock mínimo** global para el aviso previo de productos bajos al crear una nueva jornada.
* Gestión de clientes frecuentes (nombre y teléfono opcional) con historial de compras y saldo pendiente por cliente.
* Cambio de tema (`Sistema` / `Claro` / `Oscuro`) con transición circular y opción de **Efecto vidrio** (modo ligero desactivado por defecto para mayor fluidez en equipos antiguos), ambos con persistencia local.
* Navegación adaptativa (barra inferior con deslizamiento horizontal entre secciones sin recargar en móvil, y barra lateral colapsable en pantalla ancha) con confirmación de doble toque para salir en pantallas raíz.
* Exportación e importación de respaldo completo en archivo `.zip` (base de datos e imágenes).
* Guía inicial interactiva de 6 pasos en el primer arranque, disponible en cualquier momento desde Ajustes.
