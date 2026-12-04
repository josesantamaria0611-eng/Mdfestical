"""Check GLB framing, embedded buffer bounds, and usable mesh attributes."""
import json
from pathlib import Path
import struct
import sys


def validate(path):
    data = path.read_bytes()
    signature, version, total = struct.unpack_from("<4sII", data)
    assert (signature, version, total) == (b"glTF", 2, len(data)), path
    size, tag = struct.unpack_from("<I4s", data, 12)
    assert tag == b"JSON" and size % 4 == 0, path
    gltf = json.loads(data[20:20 + size])
    binary_size, tag = struct.unpack_from("<I4s", data, 20 + size)
    assert tag == b"BIN\0" and 28 + size + binary_size == total, path
    buffers = gltf["buffers"]
    assert len(buffers) == 1 and "uri" not in buffers[0]
    for view in gltf["bufferViews"]:
        assert view.get("byteOffset", 0) + view["byteLength"] <= buffers[0]["byteLength"] <= binary_size
    assert gltf["scenes"] and gltf["meshes"], path
    for mesh in gltf["meshes"]:
        for part in mesh["primitives"]:
            required = {"POSITION"} if "-colonly" in mesh.get("name", "") else {"POSITION", "NORMAL", "TEXCOORD_0"}
            assert required <= part["attributes"].keys(), mesh
            assert gltf["accessors"][part["indices"]]["count"] >= 3, mesh
    print(f"PASS {path.name}: {len(gltf['meshes'])} meshes")


for filename in sys.argv[1:]:
    validate(Path(filename))
