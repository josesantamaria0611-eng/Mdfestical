# MDFESTICAL

Videojuego original de exploración marítima, construcción naval y supervivencia fantástica en Godot 4. El desarrollo de R01 se integra mediante pull requests.

## Jugar

Abre `game/project.godot` con Godot 4.7.2 y pulsa F5 para arrancar el proyecto. También puedes ejecutar:

```bash
godot --headless --path game --editor --import --quit
godot --path game
```

Inicia una partida, recoge cedro en la playa y acércate a la balsa al este. Toma el timón y activa el astillero. Mira hacia una celda contigua y coloca tablones. Leva el ancla, navega hacia el arrecife al este, vuelve a fondear y deja el timón para bucear. Recoge la perla luminosa y guarda en la bitácora. Los templos están en la colina y en el lecho marino al este.

| Acción | Teclado y ratón | Mando |
| --- | --- | --- |
| Movimiento y cámara | WASD y ratón | Sticks izquierdo y derecho |
| Saltar / subir / bajar | Espacio / Espacio / Ctrl | A / A / B |
| Usar / timón / ancla | E / F / H | X / Y / botón superior derecho |
| Astillero / añadir / quitar | B / Q / R | botón superior izquierdo / cruceta arriba / abajo |
| Guardar / menú | F5 / Esc | Back / Start |

Android tiene joystick táctil, giro arrastrando a la derecha y botones de acción. Windows y Android utilizan el mismo proyecto y protocolo.

## Verificar y compilar

- `tools/test.sh` importa en Godot, valida GLB, ejecuta la prueba jugable y abre una sesión ENet por loopback. Usa una carpeta temporal para evitar modificar partidas.
- `tools/export.sh` exporta los tres perfiles con plantillas Godot 4.7.2. Android requiere JDK 21, SDK Android con platform-tools, build-tools y una clave de depuración configurada en Godot.
- Los builds de CI se publican como artefacto de la ejecución en GitHub Actions.
- Para reconstruir arte y revisar vistas consulta [el estándar](docs/ASSET_STANDARDS.md). Para operar un servidor consulta [multijugador](docs/MULTIPLAYER.md).

## Reconstrucción visual R02

El punto de control R01 está en la etiqueta `r01-stable`. Consulta [R02 · Reconstrucción visual](docs/R02_VISUAL.md) para los perfiles, la procedencia de los modelos, las evidencias y las diferencias con las referencias artísticas. Los binarios de R02 se exportan a `builds/r02/`.
