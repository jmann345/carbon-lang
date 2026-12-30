// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   7
//
// An empty row has no Cell to copy. A C++ copy must preserve the i32
// beside it. A destructor on the row itself must also leave that sibling
// visible, and must run once for the row created in Run.

import Core library "io";
import Cpp;

class Cell {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 1}; }
  }
}

alias Data = (array(Cell, 0), i32);
class View { adapt Data; }

fn Pack(n: i32) -> Data { return ((), n); }
fn Make(n: i32) -> View { return Pack(n) as View; }
fn Read(p: View*) -> i32 { return (*p as Data).1; }

class Item { var n: i32; }
alias Owned = array(Item, 0);
impl Owned as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(7); }
}

class Owner { adapt (Owned, i32); }

inline Cpp '''c++
inline int CopyFailed(int n) {
  using T = Carbon::View;
  if constexpr (__is_empty(T) || !__is_trivially_copyable(T) ||
                sizeof(T) < sizeof(int) || alignof(T) < alignof(int)) {
    return 1;
  }
  T source = Carbon::Make(n);
  T copy = source;
  return Carbon::Read(&copy) != n;
}

inline int OwnerEmpty() { return __is_empty(Carbon::Owner); }
''';

fn Run() {
  Core.Print(Cpp.CopyFailed(19));
  Core.Print(Cpp.OwnerEmpty());
  var unused row: Owned = ();
}
