# Propuesta: fusionar MDFESTICAL y VEYRAKHEN en un solo juego

Estado: **propuesta, sin ejecutar**. Hace falta decidir los puntos de la última sección antes de mover código entre repositorios. AGENTS.md limita el trabajo de cada repositorio a su propio contenido, así que la fusión necesita una decisión explícita del propietario.

## Lo que aporta cada proyecto

| Área | MDFESTICAL (este repositorio) | VEYRAKHEN |
| --- | --- | --- |
| Motor | Godot 4.7.2, GDScript tipado, contratos de integración | Godot 4.6.3. Necesita `config/features = "4.0"` para no romper los modificadores de esqueleto |
| Mundo | Isla y ensenada, océano espectral con flotación coherente, cáusticas, arrecife y templos | Mundo abierto por regiones, biomas, bosques, aldea, dojo y terreno con texturas triplanares (Poly Haven, CC0) |
| Navegación | Balsa modular por celdas, astillero, mejoras persistentes, cañón de bruma, buceo y oxígeno | Barco básico (`boat_art.gd`, `navigation.gd`) |
| Personajes | Cartógrafa original de Blender: locomoción con huella fija, braza, crol e IK de timón | 52 clips UAL (CC0), avatar con estilo toon y contorno, NPC y director de vida |
| Combate y criaturas | Sin combate | `combat.gd`, `enemy.gd` con repertorio por especie, 18 especies (Ultimate Monsters, CC0) y proyectiles |
| Sistemas de partida | Inventario mínimo, guardado v1 y ENet autoritativo con prueba host/cliente | Inventario, economía, mapa, cooperativo, audio, interfaz de fantasía oscura (Cinzel y Alegreya Sans, OFL) |
| Entrega | Exportación Windows, Android (firma de depuración) y servidor Linux | APK firmado con clave propia (debe conservarse para actualizar sin perder partidas), ZIP de Windows y 2.001 pruebas |

## Plan recomendado

1. **Base: MDFESTICAL en Godot 4.7.2.** Tiene contratos, pruebas de red y un flujo Blender reproducible. VEYRAKHEN se porta por módulos detrás de interfaces pequeñas: `combat`, `creatures`, `inventory/economy`, `npc`, `map`, `audio` y `ui_style`.
2. **Primero, el personaje.** Unificar la cartógrafa y el avatar de VEYRAKHEN en un solo esqueleto. Reasignar los 52 clips UAL a los huesos de `humanoid.py`, o cambiar el rig a uno compatible con UAL. La locomoción con huella fija y el IK del timón ya existen aquí; el combate y las acciones de VEYRAKHEN se añaden como capas.
3. **Segundo, el mar como bioma.** La ensenada, la balsa modular y el buceo se convierten en la región costera del mundo de VEYRAKHEN. Las regiones de tierra (bosque, aldea, dojo) se cargan por streaming.
4. **Tercero, criaturas y combate.** Se portan `creature_kits.gd` y la IA de `enemy.gd`, y se añade una criatura de arrecife siguiendo la directriz 4 de R01.
5. **Guardado y red.** Guardado v2 con migración desde v1 de MDFESTICAL y desde las ranuras `aetheria_r101_slotN.json`, sin cambiar esa ruta. Protocolo ENet único con prueba host/cliente.
6. **Entrega.** Una sola compilación por plataforma. El nombre del paquete Android y la clave de firma deben decidirse antes del primer APK combinado.

Cada paso deja el juego compilable, con `tools/test.sh` en verde y su video de revisión.

## Decisiones pendientes del propietario

- ¿Cuál es el nombre del juego combinado y qué repositorio queda como principal?
- ¿Qué paquete Android y qué clave de firma se conservan? Con la clave de VEYRAKHEN, el APK nuevo se instala encima del actual y las partidas se conservan.
- ¿Se mantiene la división Codex/Claude de AGENTS.md en el repositorio combinado?
