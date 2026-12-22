// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/array_destructor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/array_destructor.carbon

// A Carbon class with an array field has a trivial destructor in C++ only when
// destroying the array does nothing: the elements have no destructor, and the
// program declares none for the array type. A destructor that it declares for one
// array type counts for every other one too, which is stricter than necessary.

// --- trivial_elements.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Element { var n: i32; }
class Holder { var a: array(Element, 2); }

inline Cpp '''c++
static_assert(__is_trivially_destructible(Carbon::Holder));
''';

// --- element_with_destructor.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Element {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}
class Holder { var a: array(Element, 2); }

inline Cpp '''c++
static_assert(!__is_trivially_destructible(Carbon::Holder));
''';

// --- array_with_destructor.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Element { var n: i32; }
impl array(Element, 2) as Core.DestroyImpl {
  fn Op(unused ref self) {}
}
class Holder { var a: array(Element, 2); }

inline Cpp '''c++
static_assert(!__is_trivially_destructible(Carbon::Holder));
''';

// --- imported_array_with_destructor.carbon

library "[[@TEST_NAME]]";

import Cpp;
import library "array_with_destructor";

class Outer { var a: array(Element, 2); }

inline Cpp '''c++
static_assert(!__is_trivially_destructible(Carbon::Outer));
''';
