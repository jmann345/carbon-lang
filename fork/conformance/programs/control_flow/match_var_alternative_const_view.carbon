// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   71
//   10
//   71
//   30
//   4
//   7
//
// Adding const preserves a reference to a field of the copied choice.
// The custom copy changes the tag. A built-in copy and a const binding
// leave the exhaustive match on a reference stable.

import Core library "io";

choice Box { Entry(data: (i32, bool), extra: i32), Missing(code: i32) }

impl Box as Core.Copy {
  fn Op(self) -> Box {
    Core.Print(71);
    match (self) {
      case .Missing(_: i32) => { return Box.Entry((8, true), 2); }
      case .Entry(_: (i32, bool), _: i32) => { return Box.Missing(0); }
    }
  }
}

fn Get(ref value: const i32) -> i32 { return value; }

fn Read(box: Box) -> i32 {
  match (box) {
    case var .Entry((n: const i32, true), k: i32) => {
      return Get(ref n) + k;
    }
    default => { return 30; }
  }
}

choice Plain { Pair(n: i32, key: bool), Missing }

fn Stable(ref box: Plain) -> i32 {
  match (box) {
    case var .Pair(n: const i32, true) => { return n; }
    case .Pair(m: i32, false) => { return m + 1; }
    case .Missing => { return 0; }
  }
}

fn Run() {
  Core.Print(Read(Box.Missing(0)));
  Core.Print(Read(Box.Entry((5, true), 1)));
  var first: Plain = Plain.Pair(4, true);
  var second: Plain = Plain.Pair(6, false);
  Core.Print(Stable(ref first));
  Core.Print(Stable(ref second));
}
