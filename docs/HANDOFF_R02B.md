# MDFESTICAL R02b · Ensenada jugable: movimiento, casco y astillero

- **Rama** — `claude/r02-ensenada-movimiento`, creada desde `0ebaef4` (`feature/r02-visual`)
- **Integración** — PR hacia `feature/r02-visual`, vinculado al [PR #2](https://github.com/josesantamaria0611-eng/Mdfestical/pull/2)
- **Motor y herramientas** — Godot 4.7.2 estable, Blender 4.5.3 LTS (módulo `bpy`), ffmpeg
- **Referencia de dirección artística** — *Voyagers of Nera*: lectura del personaje, color costero y navegación. Todos los modelos son originales y se generan con los scripts de Blender del repositorio.

## Evidencia

Las dos grabaciones usan el mismo guion (`game/tests/gameplay_review.gd`) y **solo la cámara jugable**: marcha con entrada analógica, carrera, nado en superficie, buceo, timón con giro a estribor y babor, y paso por el astillero.

- [Comparación lado a lado, antes (9b563a3) y después](review/r02b/comparacion.mp4) · 525 fotogramas, 24 FPS
- [Recorrido completo después](review/r02b/recorrido_despues.mp4) · 1280 × 720

![Recorrido después, un fotograma por segundo](review/r02b/recorrido_hoja.jpg)
![Poses generadas en Blender: marcha, trote, carrera, braza, crol, flotación y timón](review/r02b/poses_blender.jpg)
![Cabeza, flequillo y trenza](review/r02b/cabeza_y_trenza.jpg)
![Casco continuo (inicial, en L y reforzado) y astillero físico](review/r02b/casco_y_astillero.jpg)

## Qué cambió

### 1. Cartógrafa: marcha, carrera y nado (`asset_factory/blender_scripts/humanoid.py`, `game/player/avatar_visual.gd`)

| Problema en 9b563a3 | Cambio |
| --- | --- |
| Los pies resbalaban: la carrera recorría ~2,1 m/s de suelo mientras el cuerpo avanzaba a 5,6 m/s | Cada ciclo se genera desde una huella fija en el suelo. `speed_scale = velocidad / velocidad nominal` (marcha 1,12, trote 2,22, carrera 4,78 m/s). Deslizamiento medido del pie de apoyo a velocidad nominal: 0,019 m en carrera y 0,034 m en marcha (prueba automática). |
| Pie plano y rodillas rígidas | Rodadura talón → planta → metatarso con pivote real en talón o metatarso, flexión de dedos en el despegue y rodilla resuelta por IK de dos huesos. |
| Sin transferencia de peso | La pelvis baja en el contacto, se desplaza hacia la pierna de apoyo, rota con la zancada y cae del lado en vuelo. El tronco contrarrota y la cabeza estabiliza la mirada. |
| Solo «walk» y «run» | Nuevo `jog` para el mando analógico. El cambio de clip conserva la fase del paso. |
| En superficie nadaba en vertical | Nuevos `crawl` (crol con rotación del cuerpo, patada alterna y respiración lateral) y `tread` (flotación con remada de manos y patada de batidora). El torso queda a ras del agua. |
| Brazada poco legible | `swim` y `dive` son una braza subacuática: tracción con codos altos, recobro, patada de rana y deslizamiento. |
| Dedos rectos y abiertos | Mano relajada con flexión progresiva (más en meñique que en índice), puño en carrera y agarre en el timón. Dedos un 20 % más gruesos. |
| Pelo como un casquete | Flequillo con raya lateral que sigue el cráneo, mechones en las sienes y trenza baja con lazo de azafrán sobre tres huesos (`hair_01..03_braid`) con movimiento secundario. |

### 2. Timón y cámara de navegación

- La postura del timón adelanta el cuerpo 10 cm, abre la base y flexiona las rodillas.
- Dos `TwoBoneIK3D` llevan las muñecas al aro a las 10 y las 2. Los objetivos se recalculan sobre la rueda cada fotograma, así que las manos acompañan el giro. La rueda pertenece al grupo `helm_wheel`.
- Cámara (`game/core/main.gd`): tras 1,4 s sin mover la vista vuelve suavemente a popa, se aleja con la velocidad (hasta 1,5 m) y amortigua el cabeceo de la balsa.

### 3. Casco modular continuo (`naval_r02.py`, `game/sailing/raft.gd`)

- Las tracas ya no se abomban ni se levantan en los extremos de cada módulo. Cada familia de casco (inicial, reforzado 1 y 2) exporta cuatro piezas: tramo central, prolongación recta hacia cada lado (`_run_a`, `_run_b`) y codillo curvo (`_corner`).
- `Raft.update_joins` decide por celda: si el módulo vecino continúa el borde, la traca sigue recta hasta el límite; si la esquina es convexa, la cierra un codillo. Cada esquina la crea un solo borde.
- Los tablones de cubierta son rectos hasta el borde de la celda, sin curvatura en los extremos.
- Se mantienen la celda de 2 × 2 m, los pivotes, la quilla obligatoria, las colisiones de cubierta y el diccionario `hull_trim` que usan las pruebas.

### 4. Astillero físico (`naval_r02.py`, `game/world/island.gd`)

Cinco piezas nuevas con colisión `-colonly`, colocadas sobre el terreno:

- `shipyard_slipway_r02`: grada inclinada sobre pilotes que entra al agua, casco en obra (quilla, roda, codaste, nueve cuadernas y tres tracas por banda) sobre la cuna, andamio lateral transitable y cabria con motón, retenida y tablones izados.
- `shipyard_bench_r02`: banco de carpintero con mazo, serrucho, cepillo, azuela, carta enrollada, virutas y farol con luz.
- `shipyard_lumber_r02`: pila de tablones con rastreles y pila de troncos. El cedro del astillero (`yard_cedar`) aparece ahora sobre esta pila.
- `shipyard_sawhorse_r02`: caballetes con una tabla a medio serrar.
- `shipyard_rigging_r02`: barriles de brea, adujadas de cabo, olla de brea sobre trípode, vela plegada y percha de remos.

Las palmeras, rocas y matorrales generados dejan libre el patio (radio de 4,3 m alrededor de (18; 9,6)).

## Pruebas

`tools/test.sh` pasa completo con Godot 4.7.2 (120 comprobaciones PASS, 0 FAIL; en `9b563a3` eran 96): validación GLB, importación, `smoke`, `art_contracts`, `shipyard` y la prueba ENet host/cliente. Pruebas nuevas en `art_contracts.gd`:

- clips `jog`, `crawl` y `tread`; huesos de trenza y de dedos del pie;
- selección de marcha según la velocidad;
- IK del timón inactiva lejos de la rueda;
- deslizamiento del pie de apoyo menor de 12 cm en marcha y carrera;
- codillos y prolongaciones del casco en la balsa inicial y en una ampliación en L;
- colisiones del astillero.

No cambian la física, la construcción, la navegación, el buceo, el multijugador ni el formato de guardado. Las únicas modificaciones en `game/core/main.gd` son de cámara.

## Herramientas de revisión

```sh
# Recorrido con la cámara jugable (sesión gráfica)
godot --path game --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 24 \
  --write-movie /tmp/recorrido.avi --script res://tests/gameplay_review.gd
# Vistas del casco y del astillero
godot --path game --rendering-method gl_compatibility --script res://tests/hull_review.gd -- --output=/tmp/casco
# Hoja de poses en Blender (Cycles CPU)
blender --background --python asset_factory/review/pose_sheet.py -- \
  --glb game/assets/models/mariner_r02.glb --out /tmp/poses --clips walk:0,0.3 run:0 swim:0.3 --views side
```

En este entorno Blender se ejecutó como módulo `bpy` 4.5.3 con un envoltorio compatible con `tools/build-r02-art.sh`. Los GLB de barcos, velas, cañones, timón, proa y muelle no cambiaron y se conservan los de `9b563a3`.

## Pendiente

1. **Revisión en dispositivo.** El IK del timón y el crol están probados en Compatibility (Linux, llvmpipe). Falta verlos en Forward+ (Windows) y Mobile (Android) físicos, y medir el coste de los dos `TwoBoneIK3D`.
2. **Pies en pendiente.** La huella es correcta en suelo plano. En cuestas y escalones falta un IK de pies contra el terreno (raycast por pie) para que no floten ni se hundan.
3. **Transiciones.** Faltan clips de arranque, frenada y giro brusco, y la entrada al agua (zambullida). Hoy se cubren con fundidos de 0,18 a 0,3 s.
4. **Cara.** El rostro sigue siendo poco expresivo: faltan pestañas, color de labios y huesos o formas para parpadeo y gestos.
5. **Manos.** Los dedos son tubos sobre una palma pequeña. Falta modelar nudillos, uñas y un pulgar con mejor oposición.
6. **Casco.** Las esquinas cóncavas de las formas en L cierran por solape de tracas y no con un codillo interior. La proa no se adapta a cascos anchos (más de una celda en la fila delantera).
7. **Astillero.** El panel `fitting_panel` aún se abre junto a la balsa. Falta un punto de interacción en el banco y que el casco en obra muestre la mejora que se fabrica.
8. **Cámara.** Validar el retorno automático a popa con mando y en pantalla táctil, y decidir si se puede desactivar en las opciones.
