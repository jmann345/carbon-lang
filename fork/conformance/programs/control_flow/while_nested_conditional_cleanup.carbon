// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   90
//   -11
//   114
//   -16
//   -14
//   90
//   115
//   -15
//   91
//   -13
//   217
//   -17
//   90
//   -11
//   114
//   -16
//   -14
//   90
//   115
//   -16
//   -15
//   218
//   -18
//   90
//   -21
//   124
//   -26
//   -24
//   90
//   125
//   -25
//   91
//   -23
//   227
//   -27
//   90
//   -21
//   124
//   -26
//   -24
//   90
//   125
//   -26
//   -25
//   228
//   -28
//
// Gate prints before the condition's temporary dies, even on the final
// false test. After continue the next test skips the right operand of or.
// Both continue and break end the inner bindings in reverse order and
// leave kept alive. Only the first pass reaches the false test.
//
// The ordinary function uses Item(10). The checked generic repeats the
// same loop with a dependent type, instantiated here as Item(20).

import Core library "io";

class Item(Tag: i32) {
  var n: i32;
  fn Read(self) -> i32 { return Tag + self.n; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(Tag + self.n)); }
  }
}

fn Make(generic Tag: i32, n: i32) -> Item(Tag) { return {.n = n}; }

fn Gate(b: bool) -> bool {
  if (b) { Core.Print(90); } else { Core.Print(91); }
  return b;
}

fn Ordinary() {
  var pass: i32 = 0;
  while (pass < 2) {
    ++pass;
    let kept: i32 =
        if pass == 1 then Make(10, 7).Read() else Make(10, 8).Read();
    var i: i32 = 0;
    while ((i < 3) and
           Gate((i == 1) or (Make(10, 1 + i).Read() < 13))) {
      ++i;
      let a: i32 = if i == 1 then Make(10, 4).Read() else Make(10, 5).Read();
      let b: bool = ((i == 1) or (pass == 2)) and (Make(10, 6).Read() > 0);
      Core.Print(100 + a);
      if (i == 1) { continue; }
      if (b) { break; }
    }
    Core.Print(200 + kept);
  }
}

fn Checked(generic Tag: i32) {
  var pass: i32 = 0;
  while (pass < 2) {
    ++pass;
    let kept: i32 =
        if pass == 1 then Make(Tag, 7).Read() else Make(Tag, 8).Read();
    var i: i32 = 0;
    while ((i < 3) and
           Gate((i == 1) or (Make(Tag, 1 + i).Read() < (Tag + 3)))) {
      ++i;
      let a: i32 = if i == 1 then Make(Tag, 4).Read() else Make(Tag, 5).Read();
      let b: bool = ((i == 1) or (pass == 2)) and (Make(Tag, 6).Read() > 0);
      Core.Print(100 + a);
      if (i == 1) { continue; }
      if (b) { break; }
    }
    Core.Print(200 + kept);
  }
}

fn Run() -> i32 {
  Ordinary();
  Checked(20);
  return 0;
}
