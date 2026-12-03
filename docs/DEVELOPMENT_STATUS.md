# Estado R01

| Estado | Alcance |
| --- | --- |
| Implementado | Menú, semilla, isla, explorador en tercera persona, cámara orbital, entrada por teclado/ratón/mando/táctil, costa, arrecife, dos templos, inventario, recolección, balsa, editor básico, navegación, buceo, salud, aire, brújula y guardado |
| Verificación automatizada | Importación Godot, validación de once GLB, escena inicial, movimiento, abordaje, conectividad de piezas, navegación, buceo y oxígeno, cámara de cada templo, guardado y carga, dos procesos ENet |
| Provisional | Silueta del explorador sin esqueleto, estructura de cámaras y marcadores con geometría básica, iluminación y física simplificadas, cámara y HUD sin ajuste en dispositivos físicos |
| Pendiente de verificación física | Instalación en Android ARM64, ejecución en Windows, mandos, tacto, rendimiento objetivo, LAN entre dispositivos e Internet |
| Pendiente de desarrollo | Streaming de regiones, más biomas, autenticación, guardado multijugador por usuario, combate, criaturas y progresión |

Los tests de templos llevan al avatar desde el exterior hasta la cámara, comprueban el bloqueo, abren la puerta y recogen el artefacto. Las pruebas de red usan loopback y dos procesos Godot.

La entrega incluye presets para Windows x86-64, Android ARM64 y servidor Linux x86-64. Android usa una firma de depuración y exige Android 7 (API 24) como mínimo según el manifiesto generado. GitHub Actions vuelve a generar los recursos, prueba el juego y publica los binarios como artefactos.


## Revisión artística

La ensenada incorpora un arco de caliza propio, rocas costeras, agua con transición por profundidad, nubes y espuma. La balsa lleva una vela de lona, mástil, obenques y veta procedural en la cubierta. El templo sumergido está rodeado de abanicos de coral, algas, rocas y peces decorativos. La luz de superficie dibuja cáusticas aproximadas en el lecho. Las capturas se renderizan en Godot.
