// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

fn Get(unused generic T: type) -> i32 {
  interface Local {
    fn G() -> i32;
  }
  class C {
    impl as Local {
      fn G() -> i32 { return 7; }
    }
  }
  return C.(Local.G)();
}
