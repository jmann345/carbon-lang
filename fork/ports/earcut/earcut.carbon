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

fn Push(s: State*, a: Node*, b: Node*, c: Node*) {
  s->data->indices.push_back(a->i);
  s->data->indices.push_back(b->i);
  s->data->indices.push_back(c->i);
}

fn InsertNode(s: State*, i: i32, last: Node*) -> Node* {
  let x: f64 = s->data->points.at(i as u64).x;
  let y: f64 = s->data->points.at(i as u64).y;
  let p: Node* = Cpp.New(s->data, i, x, y);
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
  // itself after removal.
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
    if (Equals(p, p->next) or (Area(p->prev, p, p->next) == 0.0)) {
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
      // Remove repeated or collinear points and try once more.
      if (pass == 0) {
        return EarcutLinked(s, FilterPoints(s, current, s->nil), 1);
      }
      // A partial triangulation must never leave the arena.
      return false;
    }
  }
  return true;
}

fn PointInTriangle(ax: f64, ay: f64, bx: f64, by: f64,
                   cx: f64, cy: f64, px: f64, py: f64) -> bool {
  return ((cx - px) * (ay - py)) >= ((ax - px) * (cy - py)) and
         ((ax - px) * (by - py)) >= ((bx - px) * (ay - py)) and
         ((bx - px) * (cy - py)) >= ((cx - px) * (by - py));
}

fn Area(p: Node*, q: Node*, r: Node*) -> f64 {
  return ((q->y - p->y) * (r->x - q->x)) - ((q->x - p->x) * (r->y - q->y));
}

fn Equals(p1: Node*, p2: Node*) -> bool {
  return p1->x == p2->x and p1->y == p2->y;
}

fn Triangulate(data: Cpp.Mesh*) -> bool {
  let rings: i32 = Cpp.Count(data);
  if (rings == 0) {
    return true;
  }
  var state: State = {.data = data, .nil = Cpp.Nil(data)};
  let s: State* = &state;
  let outer: Node* = LinkedList(s, 0, true);
  if (outer == s->nil or outer->prev == outer->next) {
    return true;
  }

  return EarcutLinked(s, outer, 0);
}

fn Earcut() -> i32 {
  while (true) {
    let data: Cpp.Mesh* = Cpp.Create();
    let status: i32 = Cpp.Read(data);
    if (status != 1) {
      Cpp.Release(data);
      return if status == 0 then 0 else 2;
    }
    if (Cpp.Count(data) > 1 or not Triangulate(data)) {
      Cpp.Release(data);
      return 2;
    }
    Cpp.Write(data);
    Cpp.Release(data);
  }
}
