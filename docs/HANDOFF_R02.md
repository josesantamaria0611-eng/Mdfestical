# MDFESTICAL R02 · Relevo de Codex a Claude

- **Firma editorial** — Codex, responsable de integración y pruebas
- **Fecha** — 4 de diciembre de 2026
- **Base de juego revisada** — `9b563a3` en `feature/r02-visual`
- **Integración** — [PR #2 hacia codex/core](https://github.com/josesantamaria0611-eng/Mdfestical/pull/2)
- **Respaldo de R01** — etiqueta `r01-stable`

Crea una rama de trabajo desde `origin/feature/r02-visual` para conservar la reconstrucción ya integrada. Usa las referencias de *Voyagers of Nera* para estudiar la naturalidad del personaje, el color costero y la lectura de la navegación. Diseña las mallas y el contenido en Blender para MDFESTICAL. La revisión se concentra en la ensenada inicial y su recorrido a pie, bajo el agua y al timón.

## Evidencia del juego

[Video de marcha, natación y timón](review/r02/movimiento.mp4) · 209 fotogramas, 1280 × 720 a 24 FPS, exportados desde Godot. La marcha y la natación usan cámaras de revisión. El timón usa la cámara jugable.

![Capturas de Godot del personaje, el timón, el astillero y el arrecife](review/r02/capturas.jpg)

## Prioridades para Claude

| Orden | Trabajo | Comprobación visual |
| --- | --- | --- |
| 1 | Mejorar anatomía, manos, silueta y vestuario de la cartógrafa. Ajustar contacto de los pies, transferencia de peso, brazada y recuperación. | Ver marcha, carrera, entrada al agua y nado desde el lateral y la cámara jugable. Revisar rodillas, deslizamiento de pies, manos y silueta del pelo. |
| 2 | Dar forma naval a la balsa inicial mediante un casco más continuo, proa y remates coherentes con las piezas colocables. Afinar la postura y el contacto con la rueda. | Revisar desde proa, popa y timón. Colocar y retirar módulos, alternar casco y registrar un giro con el mando visible. |
| 3 | Convertir el astillero en un espacio reconocible con una zona de trabajo, aparejos y materiales de construcción. Mejorar la lectura del editor y del panel junto a la embarcación. | Abrir el panel desde la costa, elegir velas, cascos y emisores, y comparar sus variantes en el juego. Probar una ventana corta y el perfil gráfico bajo. |

La primera revisión corrigió la silueta del cabello y añadió un timón visible. El gesto de caminar todavía se endurece en algunas poses, el casco deja muy marcadas las costuras entre módulos y el astillero físico está pendiente. Revisar primero estas tres áreas antes de ampliar el mapa.

## Archivos y contratos

- `asset_factory/blender_scripts/humanoid.py` genera `game/assets/models/mariner_r02.glb`. `game/player/avatar_visual.gd` consume el rig y los clips. Mantén el origen en los pies y revisa la rotación aplicada por el adaptador antes de cambiar el eje de exportación.
- `asset_factory/blender_scripts/naval_r02.py` genera los modelos navales, incluidos la rueda y el pedestal. `game/sailing/raft.gd` monta los modelos y el casco exterior según los bordes expuestos. Mantén pivotes, celda de 2 × 2 m, quilla obligatoria y colisiones de cubierta.
- `game/interface/fitting_panel.gd` muestra las tres familias de mejoras. `game/sailing/fitting_catalog.gd` define niveles y efectos que ya se persisten y se sincronizan.
- `game/core/main.gd` coordina cámara, puesto de mando, guardado y red. Consulta [contratos de integración](INTEGRATION_CONTRACTS.md) antes de cambiar las interfaces con estos sistemas. Conserva el guardado anterior y prueba host y cliente con la misma compilación.

## Reproducción y verificación

```sh
godot --path game
tools/build-r02-art.sh       # Blender y Python
tools/test.sh                # Importación, GLB, jugabilidad, guardado y ENet
tools/export.sh              # Plantillas Godot y SDK de Android configurados
```

Usa Godot 4.7.2 para reproducir la base. Para regenerar las capturas, ejecuta `tools/visual-review.sh` o `tools/shipyard-review.sh` en una sesión gráfica. El [estado de desarrollo](DEVELOPMENT_STATUS.md) incluye el comando para grabar el recorrido animado.

En `9b563a3` pasaron 96 comprobaciones. Se exportaron Windows, Android y servidor Linux. La firma de depuración del APK se verificó con `apksigner` y el servidor exportado pasó la prueba con un cliente ENet. Quedan pendientes la ejecución en Windows y Android físicos, la evaluación táctil y las mediciones de rendimiento. Publica los nuevos resultados y el video de comparación en tu PR.
