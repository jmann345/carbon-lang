// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: RUN-FAIL an assignment from a literal that reads the variable reads elements already overwritten
// EXPECT-EXIT: 42
//
// An assigned literal is evaluated before the variable that it reads changes,
// so one assignment swaps two values (docs/design/assignment.md, "Tuples,
// structs, choice types, and data classes"): each pair becomes 2, 1. The last
// assignment has a call in the nested tuple; `line.n` becomes 3.

class Point { var x: i32; var y: i32; }
class Line { var start: (i32, Point); var n: i32; }

fn MakePoint(x: i32) -> Point { return {.x = x, .y = 2}; }

fn Run() -> i32 {
  var p: Point = {.x = 1, .y = 2};
  p = {.x = p.y, .y = p.x};
  var a: array(i32, 2) = (1, 2);
  a = (a[1], a[0]);
  var line: Line = {.start = (5, {.x = 3, .y = 4}), .n = 1};
  line = {.start = (line.n, MakePoint(line.n)), .n = line.start.1.x};
  return (10 * p.x + p.y) + (10 * a[0] + a[1]) + 100 * (line.n - 3);
}
