#!/usr/bin/env python3
# tests/make_glb.py: writes tests/cube.glb, a cube from -1 to 1 (8 vertices, 12 triangles, 16-bit indices) with one material (red): the test of Gltf::to_stack compares it with the same cube read from an .obj
import json, struct, os
V = [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]
F = [(0,1,2),(0,2,3),(4,6,5),(4,7,6),(0,4,5),(0,5,1),(3,2,6),(3,6,7),(0,3,7),(0,7,4),(1,5,6),(1,6,2)]
pos = b''.join(struct.pack('<fff', *v) for v in V)
idx = b''.join(struct.pack('<H', i) for t in F for i in t)
idx += b'\0' * ((4 - len(idx) % 4) % 4)
binch = pos + idx
doc = {"asset": {"version": "2.0"}, "buffers": [{"byteLength": len(binch)}],
       "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": len(pos)}, {"buffer": 0, "byteOffset": len(pos), "byteLength": len(F) * 6}],
       "accessors": [{"bufferView": 0, "componentType": 5126, "count": 8, "type": "VEC3"}, {"bufferView": 1, "componentType": 5123, "count": 36, "type": "SCALAR"}],
       "materials": [{"pbrMetallicRoughness": {"baseColorFactor": [0.8, 0.2, 0.2, 1.0]}}],
       "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "indices": 1, "material": 0}]}]}
j = json.dumps(doc, separators=(',', ':')).encode()
j += b' ' * ((4 - len(j) % 4) % 4)
out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(binch)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(binch), 0x004E4942) + binch
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cube.glb'), 'wb').write(out)
print('tests/cube.glb', len(out), 'bytes')
