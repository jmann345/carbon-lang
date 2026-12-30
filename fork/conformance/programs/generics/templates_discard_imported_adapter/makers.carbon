// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "makers";

import Core library "io";
import library "owners";

class First {
  fn Make(n: i32) -> Ticket(i32) {
    Core.Print(n);
    return (n + 0) as Ticket(i32);
  }
}

class Second {
  fn Make(n: i32) -> Ticket(bool) {
    Core.Print(n);
    return (n + 0) as Ticket(bool);
  }
}

class Quiet {
  fn Make(n: i32) -> Ticket(i64) {
    Core.Print(n);
    return (n + 0) as Ticket(i64);
  }
}

fn InLibrary() {
  First.Make(1);
  Second.Make(2);
  Quiet.Make(3);
}
