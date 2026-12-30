// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the selected by-copy source loses its destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   1
//   101
//   -1
//   211
//   -11
//   109
//   219
//   -19
//   3
//   103
//   -3
//   213
//   -13
//   4
//   204
//   -4
//   -9
//
// The return type becomes known at the end of Pick or at the declaration of
// result in PickOrKeep. In either case the return copy reads its source before
// that source is destroyed. The caller owns the named source and each result.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + (self as i32));
      return ((self as i32) + 10) as Self;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Make(id: i32) -> Token {
  Core.Print(id);
  return (id + 0) as Token;
}

fn Pick(fresh: bool, named: Token) -> auto {
  return if fresh then Make(1) else named;
}

fn PickOrKeep(early: bool, first: bool) -> auto {
  if (early) {
    return if first then Make(2) else Make(3);
  }
  returned var result: Token = Make(4);
  return var;
}

fn Check(fresh: bool, named: Token) {
  var result: Token = Pick(fresh, named);
  Core.Print(200 + (result as i32));
}

fn CheckOrKeep(early: bool, first: bool) {
  var result: Token = PickOrKeep(early, first);
  Core.Print(200 + (result as i32));
}

fn Run() {
  var named: Token = Make(9);
  Check(true, named);
  Check(false, named);
  CheckOrKeep(true, false);
  CheckOrKeep(false, true);
}
