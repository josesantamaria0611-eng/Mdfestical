# Astillero de las Puertas de Ámbar

El primer banco de pruebas jugable concentra la personalización y la revisión artística en una balsa, un muelle cubierto y tres boyas de práctica. El código geométrico de las velas, cascos, emisores y taller está en `asset_factory/blender_scripts/naval_r02.py`. La exposición, las cámaras y los modelos del reportaje se ejecutan en Godot. El conjunto es una iteración artística de R02 en un espacio reducido.

## Construcción y personalización

- Recoge cedro en la playa o el alijo de una sola recogida junto al taller. Amplía o recorta la cubierta con el editor modular de R01.
- Fondea y acércate al barco. Pulsa **J** o **Astillero** en los controles táctiles para fabricar o instalar piezas. Mando con el clic del stick derecho. Los ajustes de cada categoría deben desbloquearse por orden. Recambiar una variante que ya posees es gratis.
- **Velas**. La lona de jade añade un 19 % de empuje y la vela tormenta un 37 %. Cada una cambia la forma y el color del aparejo.
- **Cascos**. Las tracas esmaltadas y el casco acorazado reducen el balanceo por ola en un 19 % y un 36 % respectivamente, a cambio de más resistencia. La borda se recalcula en los lados expuestos tras añadir o quitar una celda.
- **Cañones fantásticos**. El emisor de bruma y el emisor astral lanzan pulsos al tomar el timón y pulsar **G**, **Bruma** o el clic del stick izquierdo. El primero necesita dos golpes por boya. El segundo tiene más alcance y completa el blanco con uno. La primera boya queda aproximadamente frente a la orientación inicial de la balsa. Para las demás, gira y apunta con el barco.
- El anfitrión guarda las piezas desbloqueadas, los ajustes instalados, el cedro y los blancos completados. Conserva la compatibilidad de lectura con guardados que carezcan de estos campos.

La interacción se procesa en el anfitrión, con comprobaciones de proximidad, ancla, nivel y coste. Los clientes reciben el equipamiento y las acciones de la pista mediante el protocolo de instantáneas de MDFESTICAL. Es una pista de prueba de efectos y puntería en el juego. Los navíos grandes continúan como diseños de referencia y el combate entre barcos queda pendiente.

## Verificación

```bash
tools/test.sh
tools/shipyard-review.sh
```

El segundo comando requiere una pantalla real o virtual. Muestra el taller, el barco equipado, un detalle de su emisor, el panel de personalización, la vista al timón y el pulso emitido. Las capturas se guardan en `builds/revision-astillero/`.
