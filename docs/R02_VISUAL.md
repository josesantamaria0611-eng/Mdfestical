# R02 · Reconstrucción visual

R01 se preserva en la etiqueta `r01-stable` (7665e04). El trabajo se integra en `feature/r02-visual`, sobre el commit probado de `codex/core`. La física, el editor, el inventario, ENet y el formato de guardado de R01 conservan sus puntos de entrada. El nombre interno de Godot conserva la ruta de datos de R01. Las parejas cliente/host deben usar la misma compilación.

## Auditoría del motor

R01 usaba Compatibility, sombras direccionales de corta distancia, cielo procedural, espuma aproximada y tres perfiles. El avatar se renderizaba con un GLB estático y las ruinas dependían de cajas con colisión. El visor era 1280 × 720 como tamaño base. La cámara sigue siendo de tercera persona con prueba de oclusión.

R02 solicita Forward+ en escritorio y Mobile en Android, con Compatibility disponible en escritorio mediante `--rendering-method gl_compatibility`. Hay cuatro perfiles con distinta resolución geométrica del agua, alcance de cámara y sombras, y densidad decorativa. Alto y Ultra habilitan efectos compatibles con Forward+. Ultra puede usar niebla volumétrica. El menú conserva la exposición elegida. El shader comparte los parámetros espectrales de ola con el cálculo de flotabilidad. Forward+ tiene refracción a partir de color y profundidad de escena. Compatibility usa una aproximación de reflejo del cielo y absorción sin lectores de pantalla.

Este entorno dispone de OpenGL por software y se preparó Mesa lavapipe en un directorio temporal para probar Vulkan. No ofrece GPU física ni un teléfono Android. Las capturas por software verifican funcionamiento visual, no representan una cifra de rendimiento en hardware real.

## Referencia y decisiones

Las referencias iniciales priorizan cascos curvos, aparejos y materiales diferenciados. La referencia posterior de *Voyagers of Nera* orienta la luz diurna, el agua turquesa, el contraste entre vegetación y piedra, flores de marea coral y ámbar, e identidad fantástica de las ruinas. MDFESTICAL usa sus propios diseños, relieves y modelos. La Cartógrafa, los árboles de viento salino, los farallones, las flores, el aparejo y los relieves se diseñan y generan en el propio repositorio.

| Área | R02 disponible | Diferencia visible o pendiente |
| --- | --- | --- |
| Personaje | Malla anatómica dibujada en secciones, dedos articulados, cara esculpida, mechones, chaqueta y botas originales, 53 articulaciones y diez clips | El vestuario requiere patronaje y simulación de telas. Escalada y combate tienen clips de arte y no tienen integración jugable |
| Barcos | Balsa con cubierta propia, tracas de borde que se ajustan al plano, cámara al timón, y balsa, velero, fragata y galeón en la galería. Jarcia, marcos, velas, cascos interpolados, quilla y colisiones de piso | Los tres cascos grandes son referencias. Falta integrarlos como catálogos de construcción y validar una ruta peatonal completa por cada cubierta |
| Océano | Cinco ondas direccionales, gradientes dinámicos, espuma, estela, absorción y refracción en la ruta compatible | Falta validar reflejos avanzados, rendimiento y olas en hardware real |
| Isla | Los farallones de las Puertas de Ámbar, roca estratificada, arena húmeda, árboles de copa profunda y flora coral de costa | Sigue siendo una isla acotada. Faltan cuevas y cascadas transitables, y una pasada adicional de vegetación |
| Arrecife | Esponjas tubulares, algas animadas, coral de abanico, partículas, fauna articulada, caústicas aproximadas y niebla por profundidad | El pez tropical y la mantarraya tienen animación y recorridos decorativos. Tiburón, tortuga, ballena, leviatán y guardián siguen pendientes |
| Templos | Columnas acanaladas, piedra mapeada, cámaras iluminadas y relieves luminosos propios sobre la planta jugable | Los dos recintos conservan una distribución pequeña. Quedan arquitectura modular más extensa y nuevas cámaras |

### Comparación con la galería oficial

- La [escena de navegación en aguas bajas](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2686630/193174121ad6129559e3cb8e08048daba412a0d3/ss_193174121ad6129559e3cb8e08048daba412a0d3.1920x1080.jpg) combina embarcaciones esbeltas, arena cálida y macizos altos. En MDFESTICAL esto se traduce en tracas que siguen el contorno de una balsa construible y en un acceso a la ensenada enmarcado por farallones propios.
- La [costa de coral](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/2686630/e844edd808dcdc92f829f8a5b4ef29dc2446caa4/ss_e844edd808dcdc92f829f8a5b4ef29dc2446caa4.1920x1080.jpg) concentra el anaranjado sobre roca clara y reserva azul oscuro para el canal. MDFESTICAL agrupa coral cobrizo y alterna turquesa de bajío con azul de mar abierto.
- Los personajes de la referencia tienen vestuario por capas y siluetas expresivas. La Cartógrafa usa una silueta propia con chaqueta corta, pañuelo azafrán, botas y animación articulada. Sigue pendiente el pulido de las poses, la densidad de vestuario y el movimiento secundario.

## Producción y revisión

```bash
tools/probe-art-stack.py
tools/build-r02-art.sh
tools/test.sh
R02_RENDERER=gl_compatibility tools/visual-review.sh
```

La producción verificada utiliza Blender 4.3, Python y NumPy. Las mallas, esqueleto, vestuario, materiales y animaciones del personaje se producen en `humanoid.py` a partir de parámetros originales. El juego está empaquetado con los GLB y no descarga herramientas durante la ejecución. Godot importa tangentes y LOD automáticos y comprime las texturas embebidas como Basis Universal. Las palmeras se agrupan con MultiMesh. Los materiales generados incluyen mapas de color y normal, además de rugosidad según el material.

| Herramienta | Estado en esta entrega |
| --- | --- |
| Blender, Python, MakeHuman/MPFB | Blender y Python ejecutan los generadores. MakeHuman queda como formato de intercambio opcional. El juego compila sin sus datos |
| Geometry Nodes, MB-Lab | Entrada por archivo Blender mediante el adaptador de intercambio. Los árboles que producen instancias requieren que el autor las realice antes de exportar. MB-Lab no está instalado |
| ComfyUI, Hunyuan3D, TRELLIS | Adaptación por GLTF/GLB/OBJ del resultado de fuentes auditadas. Modelos y servicios no instalados. La reconstrucción de alta resolución se debe ejecutar en un equipo compatible y revisar antes de integrar |
| Material Maker | Entrega por texturas PBR conectadas en Blender. No está instalado en Cloud |
| Poly Haven y ambientCG | Entrada por GLB/BLEND con declaración de procedencia y licencia. No se descargaron recursos de estos catálogos para la escena R02 |

El adaptador `asset_factory/blender_scripts/import_exchange.py` recibe `--input`, `--output` y un JSON `--provenance` con `source` y `license`. Usa `CC0-1.0` para catálogos públicos con licencia verificada u `Original-MDFESTICAL` para recursos propios. Este registro se conserva junto al GLB. El adaptador no identifica licencias por inferencia.

El visor guarda 16 imágenes de escenas Godot en `builds/revision-visual-r02/`: personaje por ambos lados, costa, isla, océano, ambos templos, arrecife, fauna, cuatro barcos y el interior de referencia del galeón, una vista general de las Puertas de Ámbar y la cámara jugable al timón. Las capturas usan cámaras de control, incluida una vista del galeón en seco para inspeccionar su bodega. Las pruebas headless del juego y ENet se ejecutan por separado.

## Primera zona de personalización jugable

El [Astillero de las Puertas de Ámbar](R02_ASTILLERO.md) concentra la revisión en la pasarela, la balsa y su campo de pruebas. Las tres familias de piezas tienen variantes visibles y efectos sobre el manejo de la embarcación.

## Recorrido interno de R02

La Cartógrafa usa un ciclo con fases diferenciadas de apoyo y vuelo del pie, cadencia ligada a la velocidad y salto ligado al estado físico. La proa decorativa sigue el extremo de la quilla al ampliar o retirar tablones. La tela de las tres velas ondea con una deformación visual independiente del movimiento del casco.

`tools/visual-review.sh builds/recorrido-r02 --gameplay` captura una partida de revisión con la cámara del jugador y el HUD. Las posiciones de partida de cada toma se preparan mediante el guion. El retrato final usa una cámara de revisión dentro de la misma escena.
