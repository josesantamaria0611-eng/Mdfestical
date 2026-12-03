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
| Red | Protocolo R01 con la misma compilación en cada extremo. Los cambios de RPC, estados y recursos requieren actualizar el cliente y el host |

Las escenas consumen GLB empaquetados. Revisa colisiones, pivotes y nombres en el PR antes de reemplazar un recurso. Cambios a la geometría de templos deben conservar los accesos y el alcance de interacción.
