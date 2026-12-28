// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH the checked and template calls select the rvalue overload
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   40
//   37
//   40
//   37
//   40
//
// The const overload can read the value without making a private copy.

import Core library "io";
import Cpp inline '''c++
struct L {
  int n;
  L(int i) : n(i) {}
  L(const L&) = default;
  int operator-(int k) const & { return n - k; }
  int operator-(int k) && { return 200 + n - k; }
};
''';

fn Direct(x: Cpp.L) -> i32 { return x - (3 as i32); }

fn Checked[T: Core.SubWith(i32) where .Result = i32](x: T) -> i32 {
  return x - (3 as i32);
}

fn Tmpl[template T: type](x: T) -> i32 {
  return x - (3 as i32);
}

fn Run() -> i32 {
  var x: Cpp.L = Cpp.L.L(40);
  Core.Print(Direct(x));
  Core.Print(x.n);
  Core.Print(Checked(x));
  Core.Print(x.n);
  Core.Print(Tmpl(x));
  Core.Print(x.n);
  return 0;
}
