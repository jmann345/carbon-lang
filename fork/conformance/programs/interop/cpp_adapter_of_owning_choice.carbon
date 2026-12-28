// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes an adapter of a choice that owns its payload for an empty class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// C++ copies an object of a class that adapts a choice with a class as payload.

import Core library "io";
import Cpp;

class Item {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}
choice Slot { Some(item: Item), None }
class Adapter { extend adapt Slot; }

fn Make(n: i32) -> Adapter { return Slot.Some({.n = n}) as Adapter; }
fn Get(p: Adapter*) -> i32 {
  match (*p as Slot) {
    case .Some(item: Item) => { return item.n; }
    case .None => { return -1; }
  }
  return -2;
}

inline Cpp '''c++
inline int CopyAndGet() {
  Carbon::Adapter adapter = Carbon::Make(7);
  int noise[8] = {1, 2, 3, 4, 5, 6, 7, 8};
  Carbon::Adapter copy = adapter;
  return Carbon::Get(&copy) + 0 * noise[3];
}
''';

fn Run() { Core.Print(Cpp.CopyAndGet()); }
