// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "readings";

import Cpp library "<cctype>";

// Only this independent function uses C++.
fn IsDigit(c: char) -> bool { return Cpp.isdigit(c as i32) != 0; }

class Reading {
  var n: i32;

  fn Read(self) -> i32 { return self.n; }

  fn AddScaled(self, generic Factor: i32, offset: i32) -> i32 {
    return self.n * Factor + offset;
  }
}

fn Combine(generic Factor: i32, left: Reading, right: Reading) -> i32 {
  let offset: i32 = left.Read();
  return right.AddScaled(Factor, offset);
}
