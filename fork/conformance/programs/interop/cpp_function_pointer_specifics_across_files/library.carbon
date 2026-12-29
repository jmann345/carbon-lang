// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp inline '''c++
using IntFn = int (*)(int);
inline int Twice(int n) { return 2 * n; }
inline IntFn GetTwice() { return &Twice; }
''';

interface Callable { fn Call(self, n: i32) -> i32; }
impl forall [T: type] T as Callable {
  fn Call(unused self, unused n: i32) -> i32 { return -1; }
}
impl Cpp.IntFn as Callable {
  fn Call(self, n: i32) -> i32 { return self(n); }
}

fn Invoke[T: Core.Copy](f: T, n: i32) -> i32 { return f.(Callable.Call)(n); }
fn InvokeInLibrary() -> i32 { return Invoke(Cpp.GetTwice(), 5); }
