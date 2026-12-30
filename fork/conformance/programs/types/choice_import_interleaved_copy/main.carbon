// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   105
//   108
//   3
//   6
//   9
//   50
//   108
//   105
//   108
//   9
//   6
//   9
//   60
//   -9
//   -6
//   -9
//   -9
//   -6
//   -3
//   -8
//   -5
//   -2
//
// The two deferred positions surround a checked copy. All three use the
// same concrete type. Reusing one borrow twice still creates two owners.

import Core library "io";
import library "trio";

class Tag {
  adapt i32;

  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + (self as i32));
      return ((self as i32) + 1) as Self;
    }
  }

  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Make(n: i32) -> Tag { return (n + 0) as Tag; }

alias Packet = Trio(Tag, Tag);

fn Show(p: Packet) {
  match (p) {
    case .Full(left: Tag, key: Tag, right: Tag) => {
      Core.Print(left as i32);
      Core.Print(key as i32);
      Core.Print(right as i32);
    }
    case .Empty => { Core.Print(0); }
  }
}

fn Run() {
  var a: Tag = Make(2);
  var b: Tag = Make(5);
  var c: Tag = Make(8);
  var first: Packet = Build(a, b, c);
  Show(first);
  Core.Print(50);
  var repeated: Packet = Build(c, b, c);
  Show(repeated);
  Core.Print(60);
}
