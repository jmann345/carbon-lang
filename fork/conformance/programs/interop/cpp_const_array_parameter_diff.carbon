// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// Differential pair: cpp_const_array_parameter_diff.diff.cpp makes the same
// calls. C++ functions, methods, constructors and templates take a Carbon array
// by reference to `const`: `const T (&)[N]` is how C++ takes an array without
// losing its size. In C++ the `const` belongs to the elements of the array.

import Core library "io";
import Cpp library "<iterator>";
import Cpp inline '''c++
inline int Sum(const int (&a)[3]) { return a[0] + a[1] + a[2]; }
inline int Trace(const int (&m)[2][2]) { return m[0][0] * 10 + m[1][1]; }
inline int Deref(int* _Nonnull const (&a)[2]) { return *a[0] * 10 + *a[1]; }
inline int Count(const int (&)[2]) { return 2; }
inline int Count(const int (&)[3]) { return 3; }
template <class T, unsigned long N>
int Length(const T (&)[N]) { return N; }
struct Scale {
  explicit Scale(const int (&a)[2]) : low(a[0]), high(a[1]) {}
  int Apply(const int (&a)[2]) const { return low * a[0] + high * a[1]; }
  int low;
  int high;
};
''';

fn Run() -> i32 {
  var pair: array(i32, 2) = (4, 5);
  var triple: array(i32, 3) = (1, 2, 3);
  Core.Print(Cpp.Sum(triple));
  var square: array(array(i32, 2), 2) = ((6, 0), (0, 7));
  Core.Print(Cpp.Trace(square));
  var pointers: array(i32*, 2) = (&pair[0], &pair[1]);
  Core.Print(Cpp.Deref(pointers));
  Core.Print(Cpp.Count(pair));
  Core.Print(Cpp.Count(triple));
  Core.Print(Cpp.Length(pair));
  Core.Print(Cpp.Length(pointers));
  Core.Print(Cpp.std.size(triple) as i32);
  var scale: Cpp.Scale = Cpp.Scale.Scale(pair);
  Core.Print(scale.Apply(pair));

  // A tuple converts to an array.
  Core.Print(Cpp.Sum((7, 8, 9)));
  Core.Print(Cpp.Trace(((1, 2), (3, 4))));
  var tenths: Cpp.Scale = Cpp.Scale.Scale((10, 1));
  Core.Print(tenths.Apply((3, 6)));
  return 0;
}
