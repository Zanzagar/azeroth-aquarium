#!/usr/bin/env python3
"""Write the reference numbers that the Moonbell HD fish are tested against.

The fish of companion/src/renderer/look/moonbell/fish-mesh.js are a port of the art study's art/moonbell-hd/sculpt.py,
which the owner chose (docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25). This script runs the study's
own Python and keeps a few numbers per fish, so the test needs no Python:

  * vertices, triangles: the whole counts;
  * bounds, means: over every vertex, so a mistake between two samples still shows;
  * trianglesSha256: a checksum of the whole triangle list, each corner a 16-bit number, low byte first;
  * samples: SAMPLES vertices spread evenly over the fish, one per line: index, x, y, z (at rest), red, green, blue,
    the normal, and x, y, z in the swimming pose of build_fish.py at PHASE.

sculpt.py makes no normals: Blender added them when the study was exported. vertex_normals() follows Blender's rule for
smooth shading (each face's normal, weighted by the face's angle at the vertex). build_fish.py runs only inside
Blender, so its pose() is read out of the file and run alone.

It works from any folder of the repository. It may not live under companion/, whose sources hold no Python
(companion/test/scripts/make-icon.test.js).

Usage: python3 moonbell-reference.py [--repo FOLDER] [--out FILE]
"""
import argparse, ast, hashlib, json, math, struct, sys
from pathlib import Path

STUDY = Path('art') / 'moonbell-hd'  # in the repository, as is OUT
OUT = Path('companion') / 'test' / 'fixtures' / 'moonbell-fish.json'

ITEMS = [6291, 6643, 13755, 13888, 6308, 6359, 13757, 13890, 13759, 6361, 251524, 8959]  # build_fish.py's order
SAMPLES = 40
PHASE = 3 * math.pi / 4  # one of build_fish.py's eight poses; every moving part is off its rest place in it


def subtract(a, b):
    return [p - q for p, q in zip(a, b)]


def dot(a, b):
    return sum(p * q for p, q in zip(a, b))


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def unit(v):
    length = math.sqrt(dot(v, v))
    return [p / length for p in v] if length else [0.0, 0.0, 0.0]


def face_vector(corners):
    """The face's normal, twice as long as its area: the sum of the triangles fanned out from its first corner."""
    total = [0.0, 0.0, 0.0]
    for b, c in zip(corners[1:], corners[2:]):
        part = cross(subtract(b, corners[0]), subtract(c, corners[0]))
        total = [p + q for p, q in zip(total, part)]
    return total


def vertex_normals(vertices, faces):
    sums = [[0.0, 0.0, 0.0] for _ in vertices]
    for face in faces:
        corners = [vertices[i] for i in face]
        normal = unit(face_vector(corners))
        for k, i in enumerate(face):
            to_previous = unit(subtract(corners[k - 1], corners[k]))
            to_next = unit(subtract(corners[(k + 1) % len(corners)], corners[k]))
            angle = math.acos(max(-1.0, min(1.0, dot(to_previous, to_next))))
            for axis in range(3):
                sums[i][axis] += normal[axis] * angle
    return [unit(v) for v in sums]


def triangle_list(faces):
    """Each face split from its first corner, its outside kept, as Blender's exporter split nearly all of them."""
    return [i for face in faces for j, k in zip(face[1:], face[2:]) for i in (face[0], j, k)]


def study_pose(study):
    """pose(vertices, item, phase) from build_fish.py, without the Blender code around it."""
    tree = ast.parse((study / 'build_fish.py').read_text())
    tree.body = [node for node in tree.body if isinstance(node, ast.FunctionDef) and node.name == 'pose']
    names = {'sin': math.sin, 'cos': math.cos, 'pi': math.pi}
    exec(compile(tree, 'build_fish.py', 'exec'), names)
    return names['pose']


def rounded(values, digits):
    return [round(v, digits) + 0.0 for v in values]  # + 0.0 turns -0.0 into 0.0


def means(rows):
    return [math.fsum(row[axis] for row in rows) / len(rows) for axis in range(3)]


def reference(item, sculpt, pose):
    vertices, faces, colours = sculpt(item)
    normals = vertex_normals(vertices, faces)
    swimming = list(pose(vertices, item, PHASE))
    triangles = triangle_list(faces)
    picked = [int((k + 0.5) * len(vertices) / SAMPLES) for k in range(SAMPLES)]
    return {
        'vertices': len(vertices),
        'triangles': len(triangles) // 3,
        'trianglesSha256': hashlib.sha256(struct.pack(f'<{len(triangles)}H', *triangles)).hexdigest(),
        'bounds': [rounded([limit(v[axis] for v in vertices) for axis in range(3)], 9) for limit in (min, max)],
        'meanPosition': rounded(means(vertices), 10),
        'meanColour': rounded(means(colours), 10),
        'samples': [[i, *rounded(vertices[i], 8), *rounded(colours[i], 8), *rounded(normals[i], 6),
                     *rounded(swimming[i], 8)] for i in picked],
    }


def sha256(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def repository():
    """The nearest folder above this script that holds the study, or None."""
    return next((folder for folder in Path(__file__).resolve().parents if (folder / STUDY).is_dir()), None)


def render(data):
    """JSON with one sample on each line, so a change shows as a readable diff."""
    marks = {}

    def mark(row):
        key = f'@{len(marks)}@'
        marks[f'"{key}"'] = json.dumps(row)
        return key

    for fish in data['fish'].values():
        fish['samples'] = [mark(row) for row in fish['samples']]
        for name in ('bounds', 'meanPosition', 'meanColour'):
            fish[name] = mark(fish[name])
    text = json.dumps(data, indent=1)
    for key, row in marks.items():
        text = text.replace(key, row)
    return text + '\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--repo', type=Path, default=repository(), help='default: the repository this script is in')
    parser.add_argument('--out', type=Path, help=f'default: {OUT} in the repository')
    options = parser.parse_args()
    if options.repo is None:
        parser.error('this script is outside the repository: give --repo')
    study, out = options.repo / STUDY, options.out or options.repo / OUT
    sys.dont_write_bytecode = True  # leave no __pycache__ in art/
    sys.path.insert(0, str(study))
    from sculpt import sculpt
    pose = study_pose(study)
    data = {
        'madeBy': 'moonbell-reference.py',
        'sources': {name: sha256(study / name) for name in ('sculpt.py', 'build_fish.py')},
        'phase': PHASE,
        'fish': {str(item): reference(item, sculpt, pose) for item in ITEMS},
    }
    out.write_text(render(data))
    total = [sum(fish[key] for fish in data['fish'].values()) for key in ('vertices', 'triangles')]
    print(f'{out}: {len(ITEMS)} fish, {total[0]} vertices, {total[1]} triangles')


if __name__ == '__main__':
    main()
