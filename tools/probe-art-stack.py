#!/usr/bin/env python3
"""Report observed DCC executables without pretending optional engines are installed."""
from pathlib import Path
from shutil import which

for tool in ("blender", "python3", "godot", "makehuman", "material-maker", "comfy", "nvidia-smi", "vulkaninfo"):
    print(f"{tool}: {which(tool) or 'sin ejecutable en PATH'}")
print("Dispositivos render:", ", ".join(str(node) for node in Path("/dev/dri").glob("renderD*")) or "ninguno")
print("MB-Lab, Geometry Nodes, ComfyUI, Hunyuan3D y TRELLIS requieren comprobar el entorno explícito de cada instalación.")
