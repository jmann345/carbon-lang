// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

fn GetA() -> i32 {
  class Local { fn Get() -> i32 { return 1; } }
  return Local.Get();
}

fn NextA[T: type](unused t: T) -> i32 {
  class Local {
    fn Next() -> i32 {
      ++Self.next;
      return Self.next;
    }
    static var next: i32 = 10;
  }
  return Local.Next();
}

fn NextInA() -> i32 { return NextA(1 as i32); }
