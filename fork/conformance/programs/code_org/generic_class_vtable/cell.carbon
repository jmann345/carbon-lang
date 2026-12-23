// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "cell";

interface Sized {
  fn Size() -> i32;
}

class Small { impl as Sized { fn Size() -> i32 { return 1; } } }
class Large { impl as Sized { fn Size() -> i32 { return 100; } } }

base class Cell(T: Sized) {
  var count: i32;
  virtual fn Size(self) -> i32 { return self.count * T.Size(); }
  virtual fn Count(self) -> i32 { return self.count; }
}

fn SizeOf(generic T: Sized, cell: Cell(T)*) -> i32 { return cell->Size(); }

fn SizeOfNew(generic T: Sized, count: i32) -> i32 {
  var cell: Cell(T) = {.count = count};
  let pointer: Cell(T)* = &cell;
  return pointer->Size();
}
