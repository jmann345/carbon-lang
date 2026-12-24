// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

import Cpp;

fn Start() -> i32 { return 1; }

var num: i32 = Start();
let ref view: const i32 = num;

// C++ code of this file meets the `const` view first.
inline Cpp '''c++
inline int ReadView() { return Carbon::view; }

template <const int* P> inline int CountUses() {
  static int uses = 0;
  return ++uses;
}
inline int CountInApiFile() { return CountUses<&Carbon::view>(); }
''';

fn ReadView() -> i32 { return Cpp.ReadView(); }
fn CountInApiFile() -> i32 { return Cpp.CountInApiFile(); }
fn CountInImplFile() -> i32;
fn Increment() { num = num + 1; }
