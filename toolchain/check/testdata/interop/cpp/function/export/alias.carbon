// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/alias.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/alias.carbon

// --- alias_identical_address.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn F();
alias G = F;

inline Cpp '''
static_assert(&Carbon::F == &Carbon::G);
''';

// --- alias_same_class_method.carbon
library "[[@TEST_NAME]]";
import Cpp;

class C(T: type) {
  fn F(unused x: T) {}
  alias M = F;
}

inline Cpp '''
void F() {
  Carbon::C<int>::M(42);
}
''';

// --- alias_cpp_overloads.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
namespace lib {
constexpr int Read(int) { return 1; }
constexpr int Read(double) { return 2; }
template <typename T> constexpr int Size() { return sizeof(T); }
}
''';

alias Read = Cpp.lib.Read;
alias Size = Cpp.lib.Size;

inline Cpp '''
namespace client {
using Carbon::Read;
using Carbon::Size;
static_assert(Read(0) == 1 && Read(0.0) == 2);
static_assert(Size<int>() == sizeof(int));
using P = int (*)(int);
static_assert(static_cast<P>(&Read) == static_cast<P>(&lib::Read));
}
''';

// --- fail_todo_alias_generic_fn_in_multi_param_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

fn Free[U: type](unused x: U) {}

class C(T1: type, T2: type) {
  alias M = Free;
}

inline Cpp '''
void F() {
  // CHECK:STDERR:        ╭─┤ fail_todo_alias_generic_fn_in_multi_param_class.carbon:[[@LINE+22]]:24
  // CHECK:STDERR: ->     │   Carbon::C<int, int>::M(42);
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `interop with class member alias to entity from another scope`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_alias_generic_fn_in_multi_param_class.carbon:[[@LINE+13]]:24
  // CHECK:STDERR:        │   alias M = Free;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ 'M' has been explicitly marked deleted here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::C<int, int>::M(42);
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ error: attempt to use a deleted function: Carbon
  // CHECK:STDERR:        ·                           ┃        declares this name for something that is not
  // CHECK:STDERR:        ·                           ┃        supported in C++
  // CHECK:STDERR:        ·                           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::C<int, int>::M(42);
}
''';

// --- fail_todo_alias_generic_fn_same_arity.carbon
library "[[@TEST_NAME]]";
import Cpp;

class A {}

fn Free[T: type](unused x: T) {}

class C(T: type) {
  alias M = Free;
}

inline Cpp '''
void F() {
  // CHECK:STDERR:        ╭─┤ fail_todo_alias_generic_fn_same_arity.carbon:[[@LINE+22]]:19
  // CHECK:STDERR: ->     │   Carbon::C<int>::M(42);
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `interop with class member alias to entity from another scope`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_alias_generic_fn_same_arity.carbon:[[@LINE+13]]:19
  // CHECK:STDERR:        │   alias M = Free;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ 'M' has been explicitly marked deleted here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::C<int>::M(42);
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: attempt to use a deleted function: Carbon declares
  // CHECK:STDERR:        ·                      ┃        this name for something that is not supported in
  // CHECK:STDERR:        ·                      ┃        C++
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::C<int>::M(42);
  Carbon::A a;
  Carbon::Free(a);
}
''';

// --- fail_todo_alias_generic_fn_larger_arity.carbon
library "[[@TEST_NAME]]";
import Cpp;

class A {}

fn Free2[A: type, B: type](unused a: A, unused b: B) {}

class C(T: type) {
  alias M = Free2;
}

inline Cpp '''
void F() {
  Carbon::A a;
  // CHECK:STDERR:        ╭─┤ fail_todo_alias_generic_fn_larger_arity.carbon:[[@LINE+22]]:19
  // CHECK:STDERR: ->     │   Carbon::C<int>::M(a, 2);
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `interop with class member alias to entity from another scope`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_alias_generic_fn_larger_arity.carbon:[[@LINE+13]]:19
  // CHECK:STDERR:        │   alias M = Free2;
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ 'M' has been explicitly marked deleted here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::C<int>::M(a, 2);
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: attempt to use a deleted function: Carbon declares
  // CHECK:STDERR:        ·                      ┃        this name for something that is not supported in
  // CHECK:STDERR:        ·                      ┃        C++
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::C<int>::M(a, 2);
}
''';
