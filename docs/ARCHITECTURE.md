# Arquitectura R01

Godot carga `game/core/main.tscn`. La sesión crea el mundo a partir de la semilla y añade el océano, la balsa, los avatares, la cámara y la interfaz. El mismo proyecto arranca en un proceso dedicado mediante `-- --dedicated`.

| Área | Responsabilidad |
| --- | --- |
| `world/island.gd` | Altura reproducible, malla con colisión, decoración sembrada, templos y recursos |
| `ocean/` | Olas sincronizadas entre shader y muestreo de altura |
| `sailing/raft.gd` | Cuadrícula modular, conectividad con quilla, flotación amortiguada, inclinación y propulsión |
| `player/explorer.gd` | Movimiento con colisión, natación, oxígeno, salud e inventario inicial |
| `interface/controls.gd` | HUD, joystick virtual y acciones táctiles |
| `save_system/slot.gd` | Ranura local versionada con escritura temporal y renombrado |
| `multiplayer/session.gd` | Transporte ENet y ciclo de vida de host/cliente |
| `asset_factory/` | Generación de mallas, vistas de revisión y validación GLB |

Los metros, segundos y grados de brújula son unidades de la simulación. El modelo naval promedia la altura del agua bajo los módulos. La distribución de masa aproxima la escora, y el número de piezas afecta al calado y a la aceleración. El mundo R01 es una zona acotada con geometría cargada al inicio.
