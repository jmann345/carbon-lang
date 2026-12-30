// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

interface Tag { fn Get() -> i32; }

class Pair(T: type, U: type) {}

match_first {
  impl forall [T: type] Pair(T, T) as Tag {
    fn Get() -> i32 { return 1; }
  }
  impl forall [T: type, U: type] Pair(T, U) as Tag {
    fn Get() -> i32 { return 0; }
  }
}

fn IsSame(generic T: type, generic U: type) -> i32 {
  return Pair(T, U).(Tag.Get)();
}
