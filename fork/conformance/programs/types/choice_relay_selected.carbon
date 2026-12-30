// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the caller loses the selected temporary passed to Wrap
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   50
//   -4
//   -5
//   60
//   106
//   50
//   -6
//   -7
//   80
//
// Only the selected arm produces a Token. Wrap must still be able to
// copy it. The source dies after the marker and before the local packet.

import Core library "io";

class Token {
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

fn Make(n: i32) -> Token { return (n + 0) as Token; }

choice Packet { Full(value: Token), Empty }

fn Wrap(x: Token) -> Packet { return Packet.Full(x); }

fn Pick(b: bool) {
  var unused p: Packet = Wrap(if b then Make(4) else Make(6));
  Core.Print(50);
}

fn Run() {
  Pick(true);
  Core.Print(60);
  Pick(false);
  Core.Print(80);
}
