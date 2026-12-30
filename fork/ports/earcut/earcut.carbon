// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// ISC License
//
// Copyright (c) 2015, Mapbox
//
// Permission to use, copy, modify, and/or distribute this software for any purpose
// with or without fee is hereby granted, provided that the above copyright notice
// and this permission notice appear in all copies.
//
// THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH
// REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND
// FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,
// INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS
// OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER
// TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF
// THIS SOFTWARE.

// Carbon port of Mapbox Earcut v2.2.4 for double coordinates.
library "earcut";

import Cpp library "bridge.h";

alias Node = Cpp.Node;

class State {
  var data: Cpp.Mesh*;
  var nil: Node*;
}

fn Area(p: Node*, q: Node*, r: Node*) -> f64;
fn Equals(p1: Node*, p2: Node*) -> bool;
fn PointInTriangle(ax: f64, ay: f64, bx: f64, by: f64,
                   cx: f64, cy: f64, px: f64, py: f64) -> bool;
fn Intersects(p1: Node*, q1: Node*, p2: Node*, q2: Node*) -> bool;
fn OnSegment(p: Node*, q: Node*, r: Node*) -> bool;
fn Sign(value: f64) -> i32;
fn IntersectsPolygon(a: Node*, b: Node*) -> bool;
fn LocallyInside(a: Node*, b: Node*) -> bool;
fn MiddleInside(a: Node*, b: Node*) -> bool;
fn IsValidDiagonal(a: Node*, b: Node*) -> bool;
fn EarcutLinked(s: State*, ear: Node*, pass: i32) -> bool;
fn CureLocalIntersections(s: State*, start: Node*) -> Node*;
fn SplitEarcut(s: State*, start: Node*) -> bool;
fn EliminateHoles(s: State*, outer_node: Node*) -> Node*;
fn EliminateHole(s: State*, hole: Node*, outer_node: Node*) -> Node*;
fn FindHoleBridge(s: State*, hole: Node*, outer_node: Node*) -> Node*;
fn SectorContainsSector(m: Node*, p: Node*) -> bool;
fn GetLeftmost(start: Node*) -> Node*;

fn Min(a: f64, b: f64) -> f64 {
  return if b < a then b else a;
}

fn Max(a: f64, b: f64) -> f64 {
  return if a < b then b else a;
}

fn Abs(value: f64) -> f64 {
  return if value < 0.0 then -value else value;
}

fn Infinity() -> f64 {
  return Cpp.PositiveInfinity();
}

fn Push(s: State*, a: Node*, b: Node*, c: Node*) {
  s->data->indices.push_back(a->i);
  s->data->indices.push_back(b->i);
  s->data->indices.push_back(c->i);
}

fn NewNode(data: Cpp.Mesh*, i: i32, x: f64, y: f64) -> Node* {
  // Copy the sentinel for three nil links and a clear steiner flag.
  // Appending to the deque preserves pointers to earlier nodes.
  data->arena.push_back(data->nil);
  let p: Node* = &data->arena.back();
  p->i = i;
  p->x = x;
  p->y = y;
  return p;
}

fn InsertNode(s: State*, i: i32, last: Node*) -> Node* {
  let x: f64 = s->data->points.at(i as u64).x;
  let y: f64 = s->data->points.at(i as u64).y;
  let p: Node* = NewNode(s->data, i, x, y);
  if (last == s->nil) {
    p->prev = p;
    p->next = p;
  } else {
    p->next = last->next;
    p->prev = last;
    last->next->prev = p;
    last->next = p;
  }
  return p;
}

fn RemoveNode(p: Node*) {
  // Callers still follow p's own links after removal.
  p->next->prev = p->prev;
  p->prev->next = p->next;
}

fn LinkedList(s: State*, ring: i32, clockwise: bool) -> Node* {
  let first: i32 = s->data->offsets.at(ring as u64);
  let limit: i32 = s->data->offsets.at((ring + 1) as u64);
  if (first == limit) {
    return s->nil;
  }

  // Accumulate the closing edge first, in the original input order.
  var sum: f64 = 0.0;
  var i: i32 = first;
  var previous: i32 = limit - 1;
  while (i < limit) {
    let previous_x: f64 = s->data->points.at(previous as u64).x;
    let x: f64 = s->data->points.at(i as u64).x;
    let y: f64 = s->data->points.at(i as u64).y;
    let previous_y: f64 = s->data->points.at(previous as u64).y;
    sum = sum + ((previous_x - x) * (y + previous_y));
    previous = i;
    i += 1;
  }

  var last: Node* = s->nil;
  if (clockwise == (sum > 0.0)) {
    i = first;
    while (i < limit) {
      last = InsertNode(s, i, last);
      i += 1;
    }
  } else {
    i = limit;
    while (i > first) {
      i -= 1;
      last = InsertNode(s, i, last);
    }
  }

  // Remove just one repeated closing point. A singleton still links to
  // itself so it can serve as a Steiner point when used as a hole.
  if ((last != s->nil) and Equals(last, last->next)) {
    RemoveNode(last);
    last = last->next;
  }
  return last;
}

fn FilterPoints(s: State*, start: Node*, end: Node*) -> Node* {
  if (start == s->nil) {
    return s->nil;
  }
  var stop: Node* = if end == s->nil then start else end;
  var p: Node* = start;
  while (true) {
    if ((not p->steiner) and
        (Equals(p, p->next) or (Area(p->prev, p, p->next) == 0.0))) {
      RemoveNode(p);
      p = p->prev;
      stop = p;
      if (p == p->next) {
        break;
      }
      // Recheck the predecessor even though it is now the stopping point.
    } else {
      p = p->next;
      if (p == stop) {
        break;
      }
    }
  }
  return stop;
}

fn SplitPolygon(s: State*, a: Node*, b: Node*) -> Node* {
  // The other side of the bridge needs fresh links but the same indices.
  let a_copy: Node* = NewNode(s->data, a->i, a->x, a->y);
  let b_copy: Node* = NewNode(s->data, b->i, b->x, b->y);
  let after_a: Node* = a->next;
  let before_b: Node* = b->prev;

  a->next = b;
  b->prev = a;
  a_copy->next = after_a;
  after_a->prev = a_copy;
  b_copy->next = a_copy;
  a_copy->prev = b_copy;
  before_b->next = b_copy;
  b_copy->prev = before_b;
  return b_copy;
}

fn IsEar(ear: Node*) -> bool {
  let a: Node* = ear->prev;
  let b: Node* = ear;
  let c: Node* = ear->next;
  if (Area(a, b, c) >= 0.0) { return false; }

  var p: Node* = c->next;
  while (p != a) {
    if (PointInTriangle(a->x, a->y, b->x, b->y, c->x, c->y, p->x, p->y)
        and Area(p->prev, p, p->next) >= 0.0) {
      return false;
    }
    p = p->next;
  }
  return true;
}

fn EarcutLinked(s: State*, ear: Node*, pass: i32) -> bool {
  if (ear == s->nil) { return true; }

  var current: Node* = ear;
  var stop: Node* = ear;
  while (current->prev != current->next) {
    let prev: Node* = current->prev;
    let next: Node* = current->next;
    if (IsEar(current)) {
      Push(s, prev, current, next);
      RemoveNode(current);

      // Skip one vertex after each cut to reduce sliver triangles.
      current = next->next;
      stop = current;
      continue;
    }

    current = next;
    if (current == stop) {
      // A full circuit found no ear. Retry the remaining ring in stages.
      if (pass == 0) {
        return EarcutLinked(s, FilterPoints(s, current, s->nil), 1);
      } else if (pass == 1) {
        let filtered: Node* = FilterPoints(s, current, s->nil);
        return EarcutLinked(s, CureLocalIntersections(s, filtered), 2);
      }
      return SplitEarcut(s, current);
    }
  }
  return true;
}

fn CureLocalIntersections(s: State*, start: Node*) -> Node* {
  var p: Node* = start;
  var stop: Node* = start;
  while (true) {
    let a: Node* = p->prev;
    let b: Node* = p->next->next;
    if (not Equals(a, b) and Intersects(a, p, p->next, b)
        and LocallyInside(a, b) and LocallyInside(b, a)) {
      Push(s, a, p, b);
      RemoveNode(p);
      RemoveNode(p->next);
      p = b;
      stop = b;
    }
    p = p->next;
    if (p == stop) { break; }
  }
  return FilterPoints(s, p, s->nil);
}

fn SplitEarcut(s: State*, start: Node*) -> bool {
  var a: Node* = start;
  while (true) {
    var b: Node* = a->next->next;
    while (b != a->prev) {
      if (a->i != b->i and IsValidDiagonal(a, b)) {
        let c: Node* = SplitPolygon(s, a, b);
        // Filter both cuts before either half is triangulated.
        let first: Node* = FilterPoints(s, a, a->next);
        let second: Node* = FilterPoints(s, c, c->next);
        // Keep indices from both halves even if the first one stalls.
        let first_complete: bool = EarcutLinked(s, first, 0);
        let second_complete: bool = EarcutLinked(s, second, 0);
        return first_complete and second_complete;
      }
      b = b->next;
    }
    a = a->next;
    if (a == start) { break; }
  }
  return false;
}

fn SortHolesByX(s: State*, list: Node*) -> Node* {
  if (list == s->nil) {
    return list;
  }
  var head: Node* = list;
  var width: i32 = 1;
  while (true) {
    var left: Node* = head;
    head = s->nil;
    var tail: Node* = s->nil;
    var merges: i32 = 0;
    while (left != s->nil) {
      ++merges;
      var right: Node* = left;
      var left_size: i32 = 0;
      while ((left_size < width) and (right != s->nil)) {
        right = right->next_z;
        ++left_size;
      }

      var right_size: i32 = width;
      while ((left_size > 0) or ((right_size > 0) and (right != s->nil))) {
        // Save the successor before appending. Take the left run on ties.
        var picked: Node*;
        if ((left_size > 0) and
            ((right_size == 0) or (right == s->nil) or (left->x <= right->x))) {
          picked = left;
          left = left->next_z;
          --left_size;
        } else {
          picked = right;
          right = right->next_z;
          --right_size;
        }
        if (tail == s->nil) {
          head = picked;
        } else {
          tail->next_z = picked;
        }
        tail = picked;
      }
      left = right;
    }
    tail->next_z = s->nil;
    if (merges == 1) {
      return head;
    }
    width *= 2;
  }
}

fn EliminateHoles(s: State*, outer_node: Node*) -> Node* {
  let ring_count: i32 = Cpp.Count(s->data);
  var head: Node* = s->nil;
  var tail: Node* = s->nil;
  var ring: i32 = 1;
  while (ring < ring_count) {
    let first: Node* = LinkedList(s, ring, false);
    if (first != s->nil) {
      if (first == first->next) {
        first->steiner = true;
      }
      // Append one fresh representative per ring. New nodes have nil z links.
      let hole: Node* = GetLeftmost(first);
      if (tail == s->nil) {
        head = hole;
      } else {
        tail->next_z = hole;
      }
      tail = hole;
    }
    ring += 1;
  }

  var current: Node* = SortHolesByX(s, head);
  var outer: Node* = outer_node;
  while (current != s->nil) {
    // Save the next hole and detach this one from the queue before
    // joining it to the outer ring.
    let next: Node* = current->next_z;
    current->next_z = s->nil;
    outer = EliminateHole(s, current, outer);
    current = next;
  }
  return outer;
}

fn EliminateHole(s: State*, hole: Node*, outer_node: Node*) -> Node* {
  let bridge: Node* = FindHoleBridge(s, hole, outer_node);
  if (bridge == s->nil) {
    return outer_node;
  }

  // Filtering the reverse cut can change the neighbors of the forward cut.
  let reverse: Node* = SplitPolygon(s, bridge, hole);
  FilterPoints(s, reverse, reverse->next);
  return FilterPoints(s, bridge, bridge->next);
}

// David Eberly's leftward ray search for a bridge to the outer ring.
fn FindHoleBridge(s: State*, hole: Node*, outer_node: Node*) -> Node* {
  var p: Node* = outer_node;
  let hx: f64 = hole->x;
  let hy: f64 = hole->y;
  var qx: f64 = -(Infinity());
  var candidate: Node* = s->nil;

  // Keep the nearest crossing. On a vertical edge choose its second vertex.
  while (true) {
    let next_vertex: Node* = p->next;
    if (hy <= p->y and hy >= next_vertex->y and next_vertex->y != p->y) {
      let scaled: f64 = (hy - p->y) * (next_vertex->x - p->x);
      let x: f64 = p->x + (scaled / (next_vertex->y - p->y));
      if (x <= hx and x > qx) {
        qx = x;
        candidate = if p->x < next_vertex->x then p else next_vertex;
        if (x == hx) {
          return candidate;
        }
      }
    }
    p = next_vertex;
    if (p == outer_node) {
      break;
    }
  }

  if (candidate == s->nil) {
    return s->nil;
  }

  // The triangle and the stopping point stay fixed as the candidate changes.
  let stop: Node* = candidate;
  var min_tangent: f64 = Infinity();
  p = candidate;
  let mx: f64 = candidate->x;
  let my: f64 = candidate->y;
  while (true) {
    if (hx >= p->x and p->x >= mx and hx != p->x and
        PointInTriangle(if hy < my then hx else qx, hy, mx, my,
                        if hy < my then qx else hx, hy, p->x, p->y)) {
      let tangent: f64 = Abs(hy - p->y) / (hx - p->x);
      if (LocallyInside(p, hole) and
          (tangent < min_tangent or
           (tangent == min_tangent and
            (p->x > candidate->x or SectorContainsSector(candidate, p))))) {
        candidate = p;
        min_tangent = tangent;
      }
    }
    p = p->next;
    if (p == stop) {
      break;
    }
  }
  return candidate;
}

fn SectorContainsSector(m: Node*, p: Node*) -> bool {
  return Area(m->prev, m, p->prev) < 0.0 and Area(p->next, m, m->next) < 0.0;
}

fn GetLeftmost(start: Node*) -> Node* {
  var p: Node* = start;
  var leftmost: Node* = start;
  while (true) {
    if (p->x < leftmost->x or (p->x == leftmost->x and p->y < leftmost->y)) {
      leftmost = p;
    }
    p = p->next;
    if (p == start) {
      break;
    }
  }
  return leftmost;
}

fn PointInTriangle(ax: f64, ay: f64, bx: f64, by: f64,
                   cx: f64, cy: f64, px: f64, py: f64) -> bool {
  return ((cx - px) * (ay - py)) >= ((ax - px) * (cy - py)) and
         ((ax - px) * (by - py)) >= ((bx - px) * (ay - py)) and
         ((bx - px) * (cy - py)) >= ((cx - px) * (by - py));
}

fn IsValidDiagonal(a: Node*, b: Node*) -> bool {
  if (a->next->i == b->i or a->prev->i == b->i or IntersectsPolygon(a, b)) {
    return false;
  }

  // A visible diagonal must not create opposite-facing sectors.
  if (LocallyInside(a, b) and LocallyInside(b, a) and MiddleInside(a, b) and
      (Area(a->prev, a, b->prev) != 0.0 or Area(a, b->prev, b) != 0.0)) {
    return true;
  }

  // A zero-length diagonal can join two reflex vertices.
  return Equals(a, b) and Area(a->prev, a, a->next) > 0.0 and
         Area(b->prev, b, b->next) > 0.0;
}

fn Area(p: Node*, q: Node*, r: Node*) -> f64 {
  return ((q->y - p->y) * (r->x - q->x)) - ((q->x - p->x) * (r->y - q->y));
}

fn Equals(p1: Node*, p2: Node*) -> bool {
  return p1->x == p2->x and p1->y == p2->y;
}

fn Intersects(p1: Node*, q1: Node*, p2: Node*, q2: Node*) -> bool {
  let o1: i32 = Sign(Area(p1, q1, p2));
  let o2: i32 = Sign(Area(p1, q1, q2));
  let o3: i32 = Sign(Area(p2, q2, p1));
  let o4: i32 = Sign(Area(p2, q2, q1));
  if (o1 != o2 and o3 != o4) {
    return true;
  }

  // Include endpoints and partial or complete collinear overlap.
  return (o1 == 0 and OnSegment(p1, p2, q1)) or
         (o2 == 0 and OnSegment(p1, q2, q1)) or
         (o3 == 0 and OnSegment(p2, p1, q2)) or
         (o4 == 0 and OnSegment(p2, q1, q2));
}

fn OnSegment(p: Node*, q: Node*, r: Node*) -> bool {
  return q->x <= Max(p->x, r->x) and q->x >= Min(p->x, r->x) and
         q->y <= Max(p->y, r->y) and q->y >= Min(p->y, r->y);
}

fn Sign(value: f64) -> i32 {
  let positive: i32 = if 0.0 < value then 1 else 0;
  let negative: i32 = if value < 0.0 then 1 else 0;
  return positive - negative;
}

fn IntersectsPolygon(a: Node*, b: Node*) -> bool {
  var p: Node* = a;
  while (true) {
    // Splitting can create multiple nodes for the same input vertex.
    if (p->i != a->i and p->next->i != a->i and
        p->i != b->i and p->next->i != b->i and
        Intersects(p, p->next, a, b)) {
      return true;
    }
    p = p->next;
    if (p == a) {
      break;
    }
  }
  return false;
}

fn LocallyInside(a: Node*, b: Node*) -> bool {
  if (Area(a->prev, a, a->next) < 0.0) {
    return Area(a, b, a->next) >= 0.0 and Area(a, a->prev, b) >= 0.0;
  }
  return Area(a, b, a->prev) < 0.0 or Area(a, a->next, b) < 0.0;
}

fn MiddleInside(a: Node*, b: Node*) -> bool {
  var p: Node* = a;
  var inside: bool = false;
  let px: f64 = (a->x + b->x) / 2.0;
  let py: f64 = (a->y + b->y) / 2.0;
  while (true) {
    if (((p->y > py) != (p->next->y > py)) and p->next->y != p->y) {
      let offset: f64 = ((p->next->x - p->x) * (py - p->y)) /
                        (p->next->y - p->y);
      if (px < (offset + p->x)) {
        inside = not inside;
      }
    }
    p = p->next;
    if (p == a) {
      break;
    }
  }
  return inside;
}

fn Triangulate(data: Cpp.Mesh*) -> bool {
  let rings: i32 = Cpp.Count(data);
  if (rings == 0) {
    return true;
  }
  var state: State = {.data = data, .nil = Cpp.Nil(data)};
  let s: State* = &state;
  var outer: Node* = LinkedList(s, 0, true);
  if (outer == s->nil or outer->prev == outer->next) {
    return true;
  }
  if (rings > 1) {
    outer = EliminateHoles(s, outer);
  }

  return EarcutLinked(s, outer, 0);
}

// Read one polygon into a fresh mesh. Return 1 for a complete record, 0
// at EOF and -1 on bad input. Only completed rings add an ending offset.
fn ReadPolygon(mesh: Cpp.Mesh*) -> i32 {
  if (Cpp.AtEndOfInput()) { return 0; }
  var rings: i32 = 0;
  if (not Cpp.ReadInteger(&rings) or rings < 0) { return -1; }
  let max_index: i32 = 2147483647;
  var total: i32 = 0;
  mesh->offsets.push_back(total);
  var ring: i32 = 0;
  while (ring < rings) {
    var count: i32 = 0;
    if (not Cpp.ReadInteger(&count) or count < 0 or
        count > (max_index - total)) {
      return -1;
    }
    var i: i32 = 0;
    while (i < count) {
      var sample: Cpp.Sample;
      if (not Cpp.ReadNumber(&sample.x) or not Cpp.ReadNumber(&sample.y) or
          not Cpp.std.isfinite(sample.x) or not Cpp.std.isfinite(sample.y)) {
        return -1;
      }
      mesh->points.push_back(sample);
      ++i;
    }
    total += count;
    mesh->offsets.push_back(total);
    ++ring;
  }
  return 1;
}

fn Earcut() -> i32 {
  while (true) {
    // Construct the mesh in place because its sentinel points to itself.
    var data: Cpp.Mesh;
    let status: i32 = ReadPolygon(&data);
    if (status != 1) {
      return if status == 0 and Cpp.FlushOutput() then 0 else 2;
    }
    if (not Triangulate(&data)) {
      return 2;
    }
    Cpp.Write(&data);
  }
}
