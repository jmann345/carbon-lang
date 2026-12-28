// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   6
//   37
//   5
//   0
//   5
//   -4
//
// Alternatives of a choice hold a tuple, a struct, and a tuple with a struct
// in it; a copy keeps its payload when the original is assigned another
// alternative, and a `match` destructures a payload with nested patterns
// (docs/design/sum_types.md; docs/design/pattern_matching.md).

import Core library "io";

choice Token {
  Position(at: (i32, i32)),
  Size(s: {.w: i32, .h: i32}),
  Pair(p: (i32, {.b: bool, .f: f64})),
  Empty
}

fn Weight(t: Token) -> i32 {
  match (t) {
    case .Position(at: (i32, i32)) => { return at.0 + at.1; }
    case .Size(s: {.w: i32, .h: i32}) => { return s.w * s.h; }
    case .Pair(p: (i32, {.b: bool, .f: f64})) => {
      if (p.1.b) { return p.0; }
      return -p.0;
    }
    case .Empty => { return 0; }
  }
  return -1;
}

fn Nested(t: Token) -> i32 {
  match (t) {
    case .Position((0, y: i32)) => { return y; }
    case .Position((x: i32, _: i32)) => { return -x; }
    default => { return 99; }
  }
  return -1;
}

fn Make(n: i32) -> Token {
  if (n == 0) { return Token.Empty; }
  if (n == 1) { return Token.Position((30, 7)); }
  if (n == 2) { return Token.Size({.w = 2, .h = 3}); }
  return Token.Pair((5, {.b = true, .f = 1.5}));
}

fn Run() -> i32 {
  var b: Token = Make(2);
  var c: Token = b;
  b = Make(1);
  Core.Print(Weight(Make(1)));
  Core.Print(Weight(c));
  Core.Print(Weight(b));
  Core.Print(Weight(Make(3)));
  Core.Print(Weight(Make(0)));
  Core.Print(Nested(Token.Position((0, 5))));
  Core.Print(Nested(Token.Position((4, 5))));
  return 0;
}
