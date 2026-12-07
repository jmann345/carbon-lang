// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/fail_todo_va2.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/fail_todo_va2.carbon

// --- fail_todo_two_implicit_packs.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_two_implicit_packs.carbon:[[@LINE+9]]:24
// CHECK:STDERR: ->     │ fn F[... each T: type, ... each U: type](... each x: each T);
// CHECK:STDERR:        ·                        ━┳━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `more than one pack expansion pattern in an implicit parameter list`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... each T: type, ... each U: type](... each x: each T);

// --- fail_todo_computed_element_type.carbon
library "[[@TEST_NAME]]";

class Box(T: type) {}

// CHECK:STDERR:        ╭─┤ fail_todo_computed_element_type.carbon:[[@LINE+9]]:36
// CHECK:STDERR: ->     │ fn F[... each T: type](... each b: Box(each T));
// CHECK:STDERR:        ·                                    ━━━━━┳━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `pack expansion pattern whose binding type is computed from an each-name`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... each T: type](... each b: Box(each T));

// --- fail_todo_template_each.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_template_each.carbon:[[@LINE+8]]:24
// CHECK:STDERR: ->     │ fn F[... template each T: type](... each x: each T);
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO: `each-name binding that is ref, var or template`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... template each T: type](... each x: each T);

// --- fail_todo_class_pack.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_class_pack.carbon:[[@LINE+9]]:20
// CHECK:STDERR: ->     │ class Tup(... each T: type) {}
// CHECK:STDERR:        ·                    ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `each-name binding of a class, interface or explicit compile-time parameter`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Tup(... each T: type) {}

// --- fail_todo_interface_pack.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_interface_pack.carbon:[[@LINE+9]]:22
// CHECK:STDERR: ->     │ interface I(... each T: type) {}
// CHECK:STDERR:        ·                      ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `each-name binding of a class, interface or explicit compile-time parameter`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
interface I(... each T: type) {}

// --- fail_todo_explicit_generic_pack.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_explicit_generic_pack.carbon:[[@LINE+9]]:27
// CHECK:STDERR: ->     │ fn Count(... generic each T: type) -> i64;
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `each-name binding of a class, interface or explicit compile-time parameter`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Count(... generic each T: type) -> i64;

// --- fail_todo_each_auto.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_each_auto.carbon:[[@LINE+7]]:18
// CHECK:STDERR: ->     │ fn F(... each x: auto);
// CHECK:STDERR:        ·                  ━━┳━
// CHECK:STDERR:        ·                    ┗━━┫ error: semantics TODO: `HandleAutoTypeLiteral`
// CHECK:STDERR:        ·                       ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(... each x: auto);

// --- fail_todo_two_arities.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_two_arities.carbon:[[@LINE+7]]:33
// CHECK:STDERR: ->     │ fn F[... each T: type](... each n: i64);
// CHECK:STDERR:        ·                                 ┳
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO: `more than one pack arity in a generic` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F[... each T: type](... each n: i64);

// --- fail_todo_forward_hetero_to_homo.carbon
library "[[@TEST_NAME]]";

fn H(... each y: i64);

fn F[... each T: Core.ImplicitAs(i64)](... each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_forward_hetero_to_homo.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   H(... each x);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `forwarding a pack of different types to a pack of one type, or the reverse`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  H(... each x);
}

// --- fail_todo_type_pack_call_args.carbon
library "[[@TEST_NAME]]";

fn G(... each t: type);

fn F[... each T: type](... unused each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_type_pack_call_args.carbon:[[@LINE+9]]:5
  // CHECK:STDERR: ->     │   G(... each T);
  // CHECK:STDERR:        ·     ━┳━
  // CHECK:STDERR:        · ┏━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `pack expansion of a compile-time pack in a call's argument list`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(... each T);
}

// --- fail_todo_expansion_without_each_name.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_expansion_without_each_name.carbon:[[@LINE+8]]:9
// CHECK:STDERR: ->     │ fn F(t: (... i64));
// CHECK:STDERR:        ·         ┳
// CHECK:STDERR:        ·         ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·            ┃        `pack expansion without an each-name in a binding's type`
// CHECK:STDERR:        ·            ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(t: (... i64));

// --- fail_todo_overload_hetero_member.carbon
library "[[@TEST_NAME]]";

overload fn G(unused b: bool) {}
// CHECK:STDERR:        ╭─┤ fail_todo_overload_hetero_member.carbon:[[@LINE+8]]:33
// CHECK:STDERR: ->     │ overload fn G[... each T: type](... unused each x: each T) {}
// CHECK:STDERR:        ·                                 ┳━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                                 ┗━━┫ error: semantics TODO:
// CHECK:STDERR:        ·                                    ┃        `variadic member of an overload set`
// CHECK:STDERR:        ·                                    ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
overload fn G[... each T: type](... unused each x: each T) {}

fn Call() {
  // CHECK:STDERR:        ╭─┤ fail_todo_overload_hetero_member.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   G(1 as i64, true);
  // CHECK:STDERR:        ·   ━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: semantics TODO: `variadic member of an overload set`
  // CHECK:STDERR:        ·              ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(1 as i64, true);
}

// --- traits.h

template<typename T> struct Traits {
  static constexpr int size = sizeof(T);
};

// --- fail_todo_cpp_template_on_hetero_element.carbon
library "[[@TEST_NAME]]";

import Cpp library "traits.h";

fn Consume(x: i32);

fn F[... each T: type](... unused each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_cpp_template_on_hetero_element.carbon:[[@LINE+9]]:15
  // CHECK:STDERR: ->     │   ... Consume(Cpp.Traits(each T).size);
  // CHECK:STDERR:        ·               ━━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `C++ or template-dependent action on an element of a pack of different types`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... Consume(Cpp.Traits(each T).size);
}

// --- fail_todo_cpp_template_on_tuple_of_pack.carbon
library "[[@TEST_NAME]]";

import Cpp library "traits.h";

fn F[... each T: type](... unused each x: each T) -> i32 {
  return Cpp.Traits((... each T)).size;
}

fn Call() {
  // CHECK:STDERR:        ╭─┤ fail_todo_cpp_template_on_tuple_of_pack.carbon:[[@LINE+11]]:3
  // CHECK:STDERR: ->     │   F(1 as i32, 2 as i64, true);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: unable to monomorphize specific `F(⟬i32, i64, bool⟭)`
  // CHECK:STDERR:        ·      ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_todo_cpp_template_on_tuple_of_pack.carbon
  // CHECK:STDERR:        · ╰──┤ semantics TODO: `unsupported type used as template argument`
  // CHECK:STDERR:        ·    │ [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(1 as i32, 2 as i64, true);
}

// --- fail_todo_template_action_on_hetero_element.carbon
library "[[@TEST_NAME]]";

fn F[template U: type, ... each T: type](u: U, ... each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_template_action_on_hetero_element.carbon:[[@LINE+9]]:7
  // CHECK:STDERR: ->     │   ... u.Get(each x);
  // CHECK:STDERR:        ·       ━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `C++ or template-dependent action on an element of a pack of different types`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... u.Get(each x);
}

// --- fail_todo_initializing_element.carbon
library "[[@TEST_NAME]]";

fn MakeTuple[... each T: Core.Copy](... each x: each T) -> (... each T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_initializing_element.carbon:[[@LINE+9]]:11
  // CHECK:STDERR: ->     │   return (... each x.(Core.Copy.Op)());
  // CHECK:STDERR:        ·           ━┳━
  // CHECK:STDERR:        · ┏━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `pack expansion of initializing expressions in a tuple literal`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (... each x.(Core.Copy.Op)());
}

// --- fail_todo_var_pattern.carbon
library "[[@TEST_NAME]]";

fn F[... each T: Core.Copy](t: (... each T)) {
  // CHECK:STDERR:        ╭─┤ fail_todo_var_pattern.carbon:[[@LINE+9]]:8
  // CHECK:STDERR: ->     │   var (... each x: each T) = t;
  // CHECK:STDERR:        ·        ━┳━
  // CHECK:STDERR:        · ┏━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `pack expansion pattern in a pattern other than a parameter list or let`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var (... each x: each T) = t;
}

// --- fail_todo_enclosing_arity.carbon
library "[[@TEST_NAME]]";

interface Count {
  fn N(self) -> i64;
}

impl forall [... each T: type] (... each T) as Count {
  fn N(unused self) -> i64 { return 0; }
  // CHECK:STDERR:        ╭─┤ fail_todo_enclosing_arity.carbon:[[@LINE+8]]:28
  // CHECK:STDERR: ->     │   fn Extra(... unused each n: i64) -> i64 { return 0; }
  // CHECK:STDERR:        ·                            ┳
  // CHECK:STDERR:        ·                            ┗━━┫ error: semantics TODO:
  // CHECK:STDERR:        ·                               ┃        `more than one pack arity in a generic`
  // CHECK:STDERR:        ·                               ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Extra(... unused each n: i64) -> i64 { return 0; }
}

// --- fail_todo_template_action_on_tuple_of_pack.carbon
library "[[@TEST_NAME]]";

fn F[template U: type, ... each T: type](u: U, ... each x: each T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_template_action_on_tuple_of_pack.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   u.Get((... each x));
  // CHECK:STDERR:        ·   ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `C++ or template-dependent action on a tuple literal with a pack segment`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  u.Get((... each x));
}

// --- fail_todo_if_with_declaration.carbon
library "[[@TEST_NAME]]";

fn F(... each b: bool) {
  // CHECK:STDERR:        ╭─┤ fail_todo_if_with_declaration.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   ... if (each b) {
  // CHECK:STDERR:        ·   ━━━━━━━━┳━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `pack expansion of a statement other than an expression or if statement`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... if (each b) {
    let unused y: i64 = 0;
  }
}

// --- fail_todo_while.carbon
library "[[@TEST_NAME]]";

fn F(... each b: bool) {
  // CHECK:STDERR:        ╭─┤ fail_todo_while.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   ... while (each b) {}
  // CHECK:STDERR:        ·   ━━━━━━━━━━┳━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `pack expansion of a statement other than an expression or if statement`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  ... while (each b) {}
}
