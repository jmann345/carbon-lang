// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp;

interface HasArea {
  fn Area(self: Self) -> i32;
}

base class Square {
  var side: i32;
  extend impl as HasArea {
    fn Area(self: Self) -> i32 { return self.side * self.side; }
  }
}

class Box {
  extend base: Square;
  var height: i32;
  impl as HasArea {
    fn Area(self: Self) -> i32 { return self.side * self.height; }
  }
}

inline Cpp '''
inline int AreaInLibrary(const Carbon::Box& b) { return b.Area(); }
''';

fn CallInLibrary(b: Box) -> i32 { return Cpp.AreaInLibrary(b); }
