"""Check the 20 stress meshes and the tied holes using exact integer geometry.

Use check_geometry(cases(), output.splitlines()) for the full fixture stream.
The polygon rows include disjoint holes and have no Steiner points.

Small input examples for check_row, including two different valid diagonals:

>>> square = [[(0, 0), (2, 0), (2, 2), (0, 2)]]
>>> check_row("square", square, "6 0 1 2 0 2 3")
>>> check_row("square", square, "6 0 1 3 1 2 3")
>>> check_row("square", square, "6 0 1 2 0 2 -1")
Traceback (most recent call last):
...
ValueError: square: index -1 outside [0, 4)
>>> check_row("square", square, "6 0 2 1 0 2 3")
Traceback (most recent call last):
...
ValueError: square: triangle 1 has nonpositive area
>>> check_row("square", square, "6 0 1 2 0 1 2")
Traceback (most recent call last):
...
ValueError: square: repeated directed edge
>>> check_row("trap", [[(0, 0), (4, 0), (2, 2), (0, 2)]], "6 0 1 2 0 1 3")
Traceback (most recent call last):
...
ValueError: trap: doubled area 16, expected 12
"""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""


def signed_area2(ring):
    """Return the signed doubled area, including the closing edge."""
    return sum(
        ring[i - 1][0] * y - ring[i - 1][1] * x for i, (x, y) in enumerate(ring)
    )


def check_row(label, rings, line):
    """Check one count-prefixed row against the polygon's flattened vertices."""
    points = []
    boundary = set()
    expected_area2 = 0
    for i, ring in enumerate(rings):
        area2 = signed_area2(ring)
        expected_area2 += abs(area2) if i == 0 else -abs(area2)
        ids = list(range(len(points), len(points) + len(ring)))
        points.extend(ring)
        # Orient each boundary so the filled region lies to its left.
        if (area2 > 0) != (i == 0):
            ids.reverse()
        boundary.update(zip(ids, ids[1:] + ids[:1]))

    triangles = len(points) + 2 * (len(rings) - 1) - 2
    try:
        values = list(map(int, line.split()))
    except ValueError as error:
        raise ValueError(f"{label}: invalid index row") from error
    if not values or values[0] != len(values) - 1 or values[0] != 3 * triangles:
        raise ValueError(f"{label}: expected {triangles} complete triangles")
    indices = values[1:]
    for index in indices:
        if not 0 <= index < len(points):
            raise ValueError(
                f"{label}: index {index} outside [0, {len(points)})"
            )

    edges = set()
    total = 0
    for i in range(0, len(indices), 3):
        a, b, c = indices[i : i + 3]
        area2 = signed_area2([points[a], points[b], points[c]])
        if area2 <= 0:
            raise ValueError(
                f"{label}: triangle {i // 3 + 1} has nonpositive area"
            )
        total += area2
        edges.update(((a, b), (b, c), (c, a)))
    if total != expected_area2:
        raise ValueError(
            f"{label}: doubled area {total}, expected {expected_area2}"
        )
    if len(edges) != len(indices):
        raise ValueError(f"{label}: repeated directed edge")
    exposed = {(a, b) for a, b in edges if (b, a) not in edges}
    if exposed != boundary:
        raise ValueError(
            f"{label}: unpaired edges differ from the input boundary"
        )


def check_geometry(shapes, lines):
    """Check matching output rows for the integer shapes."""
    checked = 0
    for (label, rings), line in zip(shapes, lines, strict=True):
        # The first 236 shapes use floats, even at integer coordinates.
        if not all(
            isinstance(x, int)
            for ring in rings
            for point in ring
            for x in point
        ):
            continue
        check_row(label, rings, line)
        checked += 1
    if checked != 21:
        raise ValueError(f"expected 21 integer polygons, checked {checked}")
    return checked
