// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   3
//   2
//
// The constructor writes to seed. Copying the Box constructs a Pair
// with a true key and copies its first field through a local snapshot.
// That field writes true to the original key. The two distinct ids
// must both be readable in their respective matches.

import Core library "io";

class Trigger {
  var id: i32;
  var flag: bool*;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(10 + self.id);
      let sink: bool* = self.flag;
      *sink = true;
      return {.id = self.id + 1, .flag = sink};
    }
  }
}

choice Box { Pair(first: Trigger, key: bool), Missing(code: i32) }

impl Box as Core.Copy {
  fn Op(self) -> Box {
    match (self) {
      case .Pair(t: Trigger, _: bool) => {
        // Do not read self after the write through t.flag.
        var local: Trigger = {.id = t.id, .flag = t.flag};
        return Box.Pair(local, true);
      }
      case .Missing(_: i32) => { return Box.Missing(0); }
    }
  }
}

fn Run() {
  var seed: bool = false;
  var source: Trigger = {.id = 1, .flag = &seed};
  var box: Box = Box.Pair(source, false);
  if (let .Pair(ref first: Trigger, ref key: bool) = box) {
    first.flag = &key;
  }
  match (box) {
    case var .Pair(x: Trigger, true) => { Core.Print(x.id); }
    default => { Core.Print(90); }
  }
  match (box) {
    case .Pair(y: Trigger, true) => { Core.Print(y.id); }
    default => { Core.Print(99); }
  }
}
