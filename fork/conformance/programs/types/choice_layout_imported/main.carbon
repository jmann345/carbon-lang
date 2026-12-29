// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   108
//   50
//   -9
//   51
//   -8
//   52
//   -7
//
// Only the client knows Token. Slot(i32) and Slot(Token) have identical
// physical arm sizes. The concrete Frame and Slot each drop their own copy.

import Core library "io";
import Atlas library "frames";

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

alias Cell = Atlas.Slot(Token);
alias Outer = Atlas.Frame(Cell);

fn Run() {
  var unused ready: Atlas.Ready = Atlas.Blank();
  var source: Token = Make(7);
  var cell: Cell = Cell.Full(source);
  var frame: Outer = Outer.Item(cell);
  Core.Print(50);
  frame = Outer.Empty;
  Core.Print(51);
  cell = Cell.Empty;
  Core.Print(52);
}
