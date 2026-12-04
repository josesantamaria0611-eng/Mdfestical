# Contratos de integración

| Contrato | Convención |
| --- | --- |
| GLB publicables | `game/assets/models/`. Los nombres `palm.glb`, `coral.glb`, `plank.glb` y `explorer.glb` se precargan y conservan |
| Explorador | Pies en el origen, altura visual aproximada 1,9 m, frente local hacia -Z en Godot |
| Decoración costera y coral | Origen en la base y escala de importación 1. El pez mira hacia -Z |
| Aparejo | `voyager_rig.glb` se coloca en la quilla y comparte su origen. La vela y los obenques actuales son visuales |
| Tablones | Centro de la celda en el origen, celda de 2 × 2 m y espesor físico de 0,25 m |
| Cuadrícula | Coordenadas enteras X/Z entre -4 y 4. Quilla obligatoria en (0,0). Cada pieza debe conectarse por sus bordes |
| Semilla | Entero utilizado en geometría y distribución de decoración. Estado de recursos por identificador estable |
| Inventario | Claves de R01 `wood`, `pearl`, `relic`. Valores enteros sin signo |
| Guardado | Versión 1. Mantener lectura compatible o añadir migración con prueba |
| Casco modular | Cada familia exporta `<nombre>.glb` (tramo central ±0,55 m), `_run_a`/`_run_b` (prolongación hasta el borde de la celda) y `_corner` (codillo convexo). El borde expuesto mira a +X del modelo; `Raft.update_joins` elige las piezas por celda |
| Cartógrafa | Clips `idle`, `walk`, `jog`, `run`, `jump`, `swim`, `dive`, `crawl`, `tread`, `helm`, `interact`, `climb` y `combat`. Las velocidades nominales de `GAIT_SPEED` en `avatar_visual.gd` deben coincidir con `GAITS` en `humanoid.py` |
| Timón | La rueda pertenece al grupo `helm_wheel`. Agarre a ±0,231 m y +0,134 m del buje en el plano del aro |
| Astillero | Piezas `shipyard_*_r02.glb` con origen en el suelo y colisiones `-colonly`. Patio libre de vegetación generada alrededor de `World.YARD_CENTER` |
| Red | Protocolo R01 con la misma compilación en cada extremo. Los cambios de RPC, estados y recursos requieren actualizar el cliente y el host |

Las escenas consumen GLB empaquetados. Revisa colisiones, pivotes y nombres en el PR antes de reemplazar un recurso. Cambios a la geometría de templos deben conservar los accesos y el alcance de interacción.
