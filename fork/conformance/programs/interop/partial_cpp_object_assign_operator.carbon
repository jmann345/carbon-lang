// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   1
//   2
//   3
//   4
//   3
//   4
//   5
//   6
//   7
//   7
//
// An assignment to an object of type `partial Cpp.Pair` calls the `operator=` of
// `Pair`, as one to a `Cpp.Pair` does (docs/design/assignment.md). So the right
// operand can read the object that is assigned to.

import Core library "io";
import Cpp inline '''c++
struct Part {
  int n;
  explicit Part(int n) : n(n) {}
  Part(const Part& p) : n(p.n) {}
  Part& operator=(const Part& p) { n = p.n; return *this; }
};
struct Pair {
  Part x, y;
  Pair(int a, int b) : x(a), y(b) {}
  Pair(const Pair& p) = default;
  Pair(const Pair& p, int) : x(p.y), y(p.x) {}  // Swaps the parts.
  Pair& operator=(const Pair& p) = default;
  Pair& operator=(int n) { x.n = n; y.n = n; return *this; }
  ~Pair() {}
};
''';

fn Make(x: i32, y: i32) -> partial Cpp.Pair { return Cpp.Pair.Pair(x, y); }

fn Swapped(p: partial Cpp.Pair) -> partial Cpp.Pair {
  return Cpp.Pair.Pair(p unsafe as Cpp.Pair, 0);
}

fn Print(p: partial Cpp.Pair) {
  Core.Print(p.x.n);
  Core.Print(p.y.n);
}

fn Assign[template T: type, template U: type](to: T*, value: U*) {
  *to = *value;
}

fn Run() {
  var p: partial Cpp.Pair = Make(1, 2);
  p = Swapped(p);
  Print(p);

  let to: partial Cpp.Pair* = &p;
  *to = Swapped(*to);
  Print(p);

  // From a `partial` object to one of the class, and back.
  var complete: Cpp.Pair = Cpp.Pair.Pair(0, 0);
  let other: const (partial Cpp.Pair) = Make(3, 4);
  complete = other;
  Print(complete);
  p = complete;
  Print(p);

  var last: partial Cpp.Pair = Make(5, 6);
  Assign(&p, &last);
  Print(p);
  p = 7;
  Print(p);
}
