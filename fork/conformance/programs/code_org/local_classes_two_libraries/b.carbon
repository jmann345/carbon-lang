// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

fn GetB() -> i32 {
  class Local { fn Get() -> i32 { return 2; } }
  return Local.Get();
}

fn NextB[T: type](unused t: T) -> i32 {
  class Local {
    fn Next() -> i32 {
      ++Self.next;
      return Self.next;
    }
    static var next: i32 = 20;
  }
  return Local.Next();
}

fn NextInB() -> i32 { return NextB(1 as i32); }
