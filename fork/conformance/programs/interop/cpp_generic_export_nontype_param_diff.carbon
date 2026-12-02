// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// EXPECT-EXIT: 0
// DIFF-CPP: cpp_generic_export_nontype_param_diff.diff.cpp
//
// Differential runtime oracle for exporting Carbon generic functions and
// generic classes with non-type integer/bool parameters to C++:
//  - zero-arg generic function with positive, zero, and negative i32 NTTPs
//  - bool non-type template parameter
//  - mixed [N: i32, T: type] (explicit NTTP + deduced interface-constrained T)
//  - mixed [T: type, N: i32] (type param at index 0 + NTTP at index 1)
//  - explicit compile-time `generic N: i32` parameter alongside runtime arg
//  - generic class `Fixed(N: i32)` instantiated both directly from C++ and via
//    Carbon specific alias `Fixed4 = Fixed(4)`.

import Core library "io";
import Cpp;

fn Constant[N: i32]() -> i32 {
  return N;
}

fn Flag[B: bool]() -> i32 {
  if (B) {
    return 11;
  }
  return 22;
}

interface Addable {
  fn AddVal(self, n: i32) -> i32;
}

class Box {
  var v: i32;

  impl as Addable {
    fn AddVal(self, n: i32) -> i32 {
      return self.v + n;
    }
  }
}

fn ApplyOffset[N: i32, T: Addable](x: T) -> i32 {
  return x.AddVal(N);
}

fn Pick[T: Core.Copy, N: i32](x: T, y: T) -> T {
  if (N > 0) {
    return x;
  }
  return y;
}

fn AddExplicit(generic N: i32, x: i32) -> i32 {
  return x + N;
}

class Fixed(N: i32) {
  var a: array(i32, N);
}

alias Fixed4 = Fixed(4);

inline Cpp '''
auto TestConstants() -> int {
  return Carbon::Constant<3>() + Carbon::Constant<0>() + Carbon::Constant<-7>();
}

auto TestFlags() -> int {
  return Carbon::Flag<true>() * 100 + Carbon::Flag<false>();
}

auto TestMixed() -> int {
  Carbon::Box b;
  b.v = 32;
  int r1 = Carbon::ApplyOffset<10>(b);
  int r2 = Carbon::Pick<int, 1>(100, 200);
  int r3 = Carbon::Pick<int, 0>(100, 200);
  int r4 = Carbon::AddExplicit<5>(40);
  return r1 + r2 + r3 + r4;
}

auto TestFixedClasses() -> int {
  Carbon::Fixed<3> f;
  f.a[0] = 10;
  f.a[1] = 20;
  f.a[2] = 30;
  Carbon::Fixed4 g;
  g.a[0] = 1;
  g.a[1] = 2;
  g.a[2] = 3;
  g.a[3] = 4;
  return f.a[0] + f.a[1] + f.a[2] + g.a[0] + g.a[1] + g.a[2] + g.a[3] +
         static_cast<int>(sizeof(f) + sizeof(g));
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.TestConstants());
  Core.Print(Cpp.TestFlags());
  Core.Print(Cpp.TestMixed());
  Core.Print(Cpp.TestFixedClasses());
  return 0;
}
