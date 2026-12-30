// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Core library "io";
import Cpp;

class First { var n: i32; }
class Second { var n: i32; }
class Owner(T: type) { var item: T; }

impl Owner(First) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.item.n); }
}
impl Owner(Second) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.item.n); }
}

fn MakeFirst() -> Owner(First) { return {.item = {.n = 1}}; }
fn MakeSecond() -> Owner(Second) { return {.item = {.n = 2}}; }
fn MakePlain() -> Owner(i32) { return {.item = 3}; }

inline Cpp '''c++
inline void UseHere() {
  auto first = Carbon::MakeFirst();
  auto second = Carbon::MakeSecond();
}
''';

fn UseFromLibrary() { Cpp.UseHere(); }
