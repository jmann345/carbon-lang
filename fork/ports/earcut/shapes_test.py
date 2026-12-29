"""Deterministic polygon inputs for differential tests of the Earcut port."""

__copyright__ = """
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""

TIED_LABEL = "equal x coordinates"


def cases():
    """Yield 257 (label, rings) pairs in replay order, outer ring first."""
    # Keep the original binary64 spelling for the 236 generated cases.
    # The 20 stress cases and the tied case have integer coordinates.
    for label, rings in generated_cases():
        yield label, [[(float(x), float(y)) for x, y in ring] for ring in rings]
    yield from stress_cases()

    # Equal leftmost x permits different hole orders across C++ libraries.
    # Check 104 positively oriented triangles, area 60*108 - 17*4*3 = 6276,
    # and the input boundary after cancelling opposite interior edges.
    holes = [box(10, 3 + 6 * i, 4, 3) for i in range(17)]
    yield TIED_LABEL, [box(0, 0, 60, 108), *holes]


def box(x, y, w, h):
    return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]


def reverse(ring):
    """Change traversal without changing the first point."""
    return ring[:1] + ring[:0:-1]


def both(label, outer, *holes):
    yield label + " forward", [outer, *holes]
    yield label + " reversed", [reverse(outer), *map(reverse, holes)]


def radial(n, style):
    """Positive radii in increasing angle, using rational quadrant samples."""
    ring = []
    for i in range(n):
        quadrant, k = divmod(4 * i, n)
        a, b, d = n * n - k * k, 2 * n * k, n * n + k * k
        for _ in range(quadrant):
            a, b = -b, a
        if style == "round":
            radius = 192
        elif style == "star":
            radius = 104 if i % 2 else 192
        elif style == "ruffled":
            radius = 112 + ((37 * i * i + 71 * i + 17 * n) % 89)
        else:
            raise ValueError(style)
        ring.append((radius * a / d, radius * b / d))
    return ring


def outlines():
    tiny = 2.0**-38
    square = box(0, 0, 12, 12)
    yield "triangle", [(0, 0), (7, 0), (2, 5)]
    yield "square", square
    yield "negative trapezoid", [(-8, -7), (-1, -6), (-3, -2), (-6, -2)]
    yield "arrow", [(0, 0), (10, 5), (0, 10), (3, 5)]
    yield "ell", [(0, 0), (9, 0), (9, 3), (4, 3), (4, 8), (0, 8)]
    yield (
        "open courtyard",
        [
            (0, 0),
            (16, 0),
            (16, 14),
            (12, 14),
            (12, 4),
            (3, 4),
            (3, 14),
            (0, 14),
        ],
    )
    yield (
        "narrow neck",
        [
            (0, 0),
            (6, 0),
            (6, 3),
            (9, 3),
            (9, 0),
            (15, 0),
            (15, 8),
            (9, 8),
            (9, 4),
            (6, 4),
            (6, 8),
            (0, 8),
        ],
    )
    yield (
        "staircase",
        [(0, 0), (9, 0), (9, 2), (7, 2), (7, 4), (5, 4), (5, 6), (0, 6)],
    )
    yield (
        "comb",
        [
            (0, 0),
            (9, 0),
            (9, 8),
            (8, 8),
            (8, 1),
            (7, 1),
            (7, 8),
            (5, 8),
            (5, 1),
            (4, 1),
            (4, 8),
            (2, 8),
            (2, 1),
            (1, 1),
            (1, 8),
            (0, 8),
        ],
    )
    yield "vertex on diagonal", [(0, 0), (8, 0), (8, 8), (4, 4), (0, 8)]
    yield "adjacent duplicate", square[:2] + square[1:]
    yield "repeated closure", square + [square[0], square[0]]
    yield (
        "collinear edge runs",
        (
            [(x, 0) for x in range(12)]
            + [(12, y) for y in range(12)]
            + [(x, 12) for x in range(12, 0, -1)]
            + [(0, y) for y in range(12, 0, -1)]
        ),
    )
    yield "collinear across seam", [(6, 0), (12, 0), (12, 9), (0, 9), (0, 0)]
    yield "one ulp apart", [(0, 0), (1, 0), (1 + 2.0**-52, 0), (2, 1), (0, 1)]
    for side, delta in [("above", tiny), ("below", -tiny)]:
        yield (
            "near sloped edge " + side,
            [(0, 0), (3, 2 + delta), (6, 4), (0, 8)],
        )
    yield (
        "thin slit",
        [
            (0, 0),
            (8, 0),
            (8, 8),
            (4 + tiny, 8),
            (4 + tiny, 1),
            (4, 1),
            (4, 8),
            (0, 8),
        ],
    )


def courtyards():
    outer = box(0, 0, 120, 100)
    yield "rectangular hole", outer, [box(15, 25, 43, 25)]
    yield "triangular hole", outer, [[(34, 23), (76, 51), (31, 64)]]
    yield (
        "concave hole",
        outer,
        [[(20, 20), (80, 20), (80, 35), (40, 35), (40, 70), (20, 70)]],
    )
    yield "unsorted holes", outer, [box(x, 30, 20, 33) for x in (85, 8, 47)]
    yield "tied leftmost x", outer, [box(18, y, 27, 13) for y in (76, 8, 42)]
    yield (
        "closed hole with duplicate",
        outer,
        [
            [
                (10, 10),
                (20, 10),
                (30, 10),
                (30, 10),
                (30, 50),
                (10, 50),
                (10, 10),
            ]
        ],
    )
    yield "steiner and square", outer, [[(74, 34)], box(18, 12, 19, 19)]
    yield (
        "staggered grid",
        outer,
        [
            box(4 + 22 * col + row, 4 + 22 * row, 11, 12)
            for row in range(4)
            for col in range(4, -1, -1)
        ],
    )
    yield (
        "separate wings",
        [
            (0, 0),
            (120, 0),
            (120, 100),
            (80, 100),
            (80, 40),
            (40, 40),
            (40, 100),
            (0, 100),
        ],
        [box(90, 58, 16, 22), box(10, 58, 16, 22), box(44, 10, 32, 17)],
    )


def threshold_cases():
    # Exactly the same 79 distinct vertices on both sides of the hash cutoff.
    ring = radial(79, "ruffled")
    ring = ring[17:] + ring[:17]
    for n in (79, 80, 81):
        padded = ring + ring[:1] * (n - 79)
        yield from both(f"raw count {n} same outline", padded)
        yield from both(
            f"raw count {n} one hole",
            radial(n - 4, "round"),
            box(-15, -15, 30, 30),
        )
        yield from both(
            f"raw count {n} two holes",
            radial(n - 7, "star"),
            box(22, -9, 18, 18),
            [(-50, -8), (-24, -6), (-39, 15)],
        )
    for n in (80, 81):
        yield from both(
            f"outer count {n} followed by holes",
            radial(n, "round"),
            box(24, 3, 16, 16),
            box(-60, -30, 27, 33),
        )


def scale_cases():
    frames = [
        ("small centered", 2.0**-20, 2.0**-20, 0.0, 0.0),
        ("street lon lat", 0.00001, 0.00001, -122.4194, 37.7749),
        ("projected metres", 0.25, 0.25, 432100.125, 5123400.875),
        ("large negative offset", 384.0, 384.0, -12400000.0, -5600000.0),
        ("flat east west", 1.0, 2.0**-18, 0.0, 0.0),
        ("flat north south", 2.0**-18, 1.0, 0.0, 0.0),
    ]
    for n, style in [(17, "ruffled"), (80, "round"), (127, "star")]:
        for label, sx, sy, dx, dy in frames:
            ring = [(sx * x + dx, sy * y + dy) for x, y in radial(n, style)]
            yield from both(f"{label} {style} {n}", ring)


def generated_cases():
    for label, ring in outlines():
        yield from both(label, ring)
    for label, outer, holes in courtyards():
        yield from both(label + " original holes", outer, *holes)
        yield from both(label + " flipped holes", outer, *map(reverse, holes))
    sizes = (5, 7, 13, 23, 32, 63, 79, 80, 81, 82, 127, 128, 129, 173, 249, 250)
    for n in sizes:
        for style in ("round", "star", "ruffled"):
            yield from both(f"{style} {n}", radial(n, style))
    yield from threshold_cases()
    yield from scale_cases()
    for n in (79, 80, 81, 129, 250):
        # Strictly increasing x. Many different vertices land in one grid cell.
        end = n - 3
        top = [(i**4 / end**4, (3 + i % 2) * 2.0**-20) for i in range(end + 1)]
        yield from both(f"crowded but distinct {n}", top + [(1, 0), (0, 0)])


def opened_frames(n):
    """List the nested C-shaped holes from smallest to largest."""
    side = 16 * n + 48
    rings = [box(0, 0, side, side)]
    for i in reversed(range(n)):
        left, right = 7 + 7 * i, side - 12 - 5 * i
        bottom, top = 11 + 6 * i, side - 13 - 9 * i
        rings.append(
            [
                (left, bottom),
                (right, bottom),
                (right, bottom + 2),
                (left + 2, bottom + 2),
                (left + 2, top - 2),
                (right, top - 2),
                (right, top),
                (left, top),
            ]
        )
    return f"{n} nested open frames", rings


def offsets():
    # After column zero a ray left crosses the preceding column's hole.
    cols, rows = 19, 14
    outer = box(0, 0, 64 * (cols + 1), 80 * rows + 64)
    holes = [
        box(32 + 64 * col + row, 32 + 80 * row + col, 29, 37)
        for row in reversed(range(rows))
        for col in reversed(range(cols))
    ]
    return "offset grid", [outer, *holes]


def island(i):
    # Each disconnected island gets a separate input record.
    x, y = 13 * i, 17 * i
    w, h = 580 - 32 * i, 512 - 36 * i
    rings = [box(x, y, w, h)]
    if i < 10:
        rings.append(box(x + 5, y + 9, w - 14, h - 16))
    return f"island level {i}", rings


def switchbacks(n):
    """Alternating deep cuts leave one winding passage."""
    width, height = 512, 8 * n
    right, left = [], []
    for i in range(n):
        gap = 5 + 7 * i % 11
        y = 8 * i + 3
        edge, tip = (0, width - gap) if i % 2 else (width, gap)
        side = left if i % 2 else right
        side.extend([(edge, y), (tip, y), (tip, y + 2), (edge, y + 2)])
    ring = [
        (0, 0),
        (width, 0),
        *right,
        (width, height),
        (0, height),
        *reversed(left),
    ]
    return f"{n} switchbacks", [ring]


def saws(n):
    lower, upper = [], []
    for i in range(n):
        low, high = 2 + (17 * i) % 11, 2 + (23 * i) % 15
        lower.extend([(8 * i, 0), (8 * i + 4, low)])
        upper.extend([(8 * i, 32), (8 * i + 4, 32 - high)])
    ring = [*lower, (8 * n, 0), (8 * n, 32), *reversed(upper)]
    return f"{n} opposing tooth pairs", [ring]


def stretch(shape, sx, sy):
    # Preserve exact binary64 coordinates while changing aspect ratio,
    # starting points, winding and hole order.
    label, source = shape
    rings = []
    for i, ring in enumerate(source):
        moved = [(sx * x - 2**36, sy * y + 2**35) for x, y in ring]
        if i % 3 != 1:
            moved.reverse()
        cut = (5 * i + 1) % len(moved)
        rings.append(moved[cut:] + moved[:cut])
    rings[1:] = rings[2::2] + rings[1::2]
    return f"{label} scaled {sx} x {sy}", rings


def stress_cases():
    # Alternate large meshes with small islands, then repeat the first
    # input to expose any state left over from intervening calls.
    first = opened_frames(128)
    grid = offsets()
    shapes = (
        first,
        opened_frames(9),
        opened_frames(10),
        grid,
        switchbacks(511),
        stretch(grid, 1, 2**17),
        saws(511),
        stretch(first, 2**17, 1),
    )
    for i, shape in enumerate(shapes):
        yield shape
        yield island(i)
    for i in range(len(shapes), 11):
        yield island(i)
    label, rings = opened_frames(128)
    yield label + " repeated", rings
