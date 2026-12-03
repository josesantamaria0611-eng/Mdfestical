# Estándar de recursos

Los GLB de R01 se generan mediante código procedural propio. Los modelos exportados incluyen mallas con UV y normales de vértice, colores de material PBR y pivotes de integración. No requieren fuentes externas ni IA.

```bash
blender -b -t 2 --python-exit-code 1 --python asset_factory/blender_scripts/generate.py -- \
  --output game/assets/models --seed 41 --previews asset_factory/previews
python3 asset_factory/validators/glb.py game/assets/models/*.glb
```

El eje vertical de Blender es Z y el de Godot es Y. Una unidad representa un metro. Para piezas estructurales y avatares conserva el pivote de integración y registra dimensiones, materiales y fuentes. El renderizador produce cinco vistas PNG por nombre. Las vistas quedan fuera de Git y pueden adjuntarse a cada PR.

Los GLB emplean materiales PBR estáticos. Godot añade vetas de madera, sedimentos y cáusticas mediante shaders. El juego asigna colisiones a terreno, avatar, cubierta y templo. El generador aún requiere LOD explícitos, colisiones GLB, texturas procedurales horneadas, mapas normales y animación esquelética.
