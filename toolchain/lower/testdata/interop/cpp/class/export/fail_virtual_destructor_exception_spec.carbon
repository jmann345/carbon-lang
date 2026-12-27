// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/fail_virtual_destructor_exception_spec.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/fail_virtual_destructor_exception_spec.carbon

// The implicit destructor of a generic class overrides the one of its C++ root.
// A field can make its exception specification laxer, which C++ rejects. The
// error comes before lowering, which would otherwise run on an invalid class.

// --- fail_reference.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Root { virtual ~Root() {} };
struct Thrower { ~Thrower() noexcept(false) {} };
inline void Use(Root&) {}
''';

// CHECK:STDERR:        ╭─┤ fail_reference.carbon:[[@LINE+13]]:27
// CHECK:STDERR:        │ struct Root { virtual ~Root() {} };
// CHECK:STDERR:        ·                       ┬
// CHECK:STDERR:        ·                       ╰──┤ overridden virtual function is here
// CHECK:STDERR:        ·                          │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ base class Layer(T: type) {
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        ·                           ┗━━┫ error: exception specification of overriding
// CHECK:STDERR:        ·                              ┃        function is more lax than base version
// CHECK:STDERR:        ·                              ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

fn F(ref x: Layer(Cpp.Thrower)) {
  Cpp.Use(ref x);
}

// --- fail_destroyed_in_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Root { virtual ~Root() {} };
struct Thrower { ~Thrower() noexcept(false) {} };
template <typename T> void Destroy(T& x) { x.~T(); }
''';

// CHECK:STDERR:        ╭─┤ fail_destroyed_in_cpp.carbon:[[@LINE+21]]:27
// CHECK:STDERR:        │ struct Root { virtual ~Root() {} };
// CHECK:STDERR:        ·                       ┬
// CHECK:STDERR:        ·                       ╰──┤ overridden virtual function is here
// CHECK:STDERR:        ·                          │ [CppInteropParseNote]
// CHECK:STDERR:        │ struct Thrower { ~Thrower() noexcept(false) {} };
// CHECK:STDERR:        │ template <typename T> void Destroy(T& x) { x.~T(); }
// CHECK:STDERR:        ·                            ┬
// CHECK:STDERR:        ·                            ╰──┤ in instantiation of function template
// CHECK:STDERR:        ·                               │ specialization
// CHECK:STDERR:        ·                               │ 'Destroy<Carbon::Main::Layer<Thrower>>'
// CHECK:STDERR:        ·                               │ requested here
// CHECK:STDERR:        ·                               │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ base class Layer(T: type) {
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        ·                           ┗━━┫ error: exception specification of overriding
// CHECK:STDERR:        ·                              ┃        function is more lax than base version
// CHECK:STDERR:        ·                              ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

fn F(ref x: Layer(Cpp.Thrower)) {
  Cpp.Destroy(ref x);
}
