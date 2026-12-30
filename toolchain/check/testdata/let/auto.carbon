// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/let/auto.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/let/auto.carbon

// `auto` as the whole type of a binding that is the whole pattern of a `let` or
// `var` declaration takes the type of the initializer (docs/design/README.md,
// "`auto`").

// --- let_and_var.carbon
library "[[@TEST_NAME]]";

fn F(a: i64) -> i64 {
  //@dump-sem-ir-begin
  let b: auto = a;
  var c: auto = b;
  //@dump-sem-ir-end
  c = a;
  return c;
}

// --- class_and_tuple.carbon
library "[[@TEST_NAME]]";

class C {
  var n: i32;
  fn Make() -> C { return {.n = 1}; }
}

fn Pair() -> (i32, bool) { return (1, true); }

fn F() -> i32 {
  var c: auto = C.Make();
  let p: auto = Pair();
  c.n = p.0;
  return c.n;
}

// --- global.carbon
library "[[@TEST_NAME]]";

var g: auto = 1 as i32;

fn F() -> i32 { return g; }

// --- for_loop.carbon
library "[[@TEST_NAME]]";

fn F(arr: array(i32, 3)) -> i32 {
  var sum: i32 = 0;
  for (x: auto in arr) {
    sum += x;
  }
  for (var y: auto in arr) {
    y *= 10;
    sum += y;
  }
  return sum;
}

// --- fail_todo_returned_var.carbon
library "[[@TEST_NAME]]";

fn F(a: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_returned_var.carbon:[[@LINE+7]]:12
  // CHECK:STDERR: ->     │   returned var x: auto = a;
  // CHECK:STDERR:        ·            ━━━━━┳━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: semantics TODO: ``returned var` with type `auto``
  // CHECK:STDERR:        ·                    ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var x: auto = a;
  return var;
}

// --- fail_todo_returned_var_deduced_return.carbon
library "[[@TEST_NAME]]";

fn F() -> auto {
  // CHECK:STDERR:        ╭─┤ fail_todo_returned_var_deduced_return.carbon:[[@LINE+7]]:12
  // CHECK:STDERR: ->     │   returned var x: auto = 1 as i32;
  // CHECK:STDERR:        ·            ━━━━━┳━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: semantics TODO: ``returned var` with type `auto``
  // CHECK:STDERR:        ·                    ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var x: auto = 1 as i32;
  return var;
}

// --- fail_var_without_initializer.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_var_without_initializer.carbon:[[@LINE+8]]:21
  // CHECK:STDERR: ->     │   var unused x: auto;
  // CHECK:STDERR:        ·                     ┳
  // CHECK:STDERR:        ·                     ┗━━┫ error: `var` declaration with type `auto` must have an
  // CHECK:STDERR:        ·                        ┃        initializer
  // CHECK:STDERR:        ·                        ┃        [AutoBindingWithoutInitializer]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: auto;
}

// --- fail_let_without_initializer.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_let_without_initializer.carbon:[[@LINE+8]]:21
  // CHECK:STDERR: ->     │   let unused x: auto;
  // CHECK:STDERR:        ·                     ┳
  // CHECK:STDERR:        ·                     ┗━━┫ error: expected `=`; `let` declaration must have an
  // CHECK:STDERR:        ·                        ┃        initializer
  // CHECK:STDERR:        ·                        ┃        [ExpectedInitializerAfterLet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused x: auto;
}

// --- fail_use_in_init.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_use_in_init.carbon:[[@LINE+15]]:24
  // CHECK:STDERR: ->     │   let unused x: auto = x;
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ error: `x` used before initialization
  // CHECK:STDERR:        ·                           ┃        [UsedBeforeInitialization]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_use_in_init.carbon:[[@LINE+8]]:14
  // CHECK:STDERR: ->     │   let unused x: auto = x;
  // CHECK:STDERR:        ·              ━━━┳━━━   ┬
  // CHECK:STDERR:        ·                 ┗━━━━━━━━━┫ error: binding `x` marked `unused` but used
  // CHECK:STDERR:        ·                        │  ┃        [UnusedButUsed]
  // CHECK:STDERR:        ·                        ╰────┤ usage here [UnusedButUsedHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused x: auto = x;
}

// --- fail_incomplete_initializer.carbon
library "[[@TEST_NAME]]";

class Incomplete;
fn G() -> Incomplete*;

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_initializer.carbon:[[@LINE+12]]:14
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ─────┬────
  // CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused x: auto = *G();
  // CHECK:STDERR:        ·              ┳━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: binding with type `auto` has incomplete type
  // CHECK:STDERR:        ·                 ┃        `Incomplete` from its initializer
  // CHECK:STDERR:        ·                 ┃        [IncompleteTypeInAutoBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused x: auto = *G();
}

// --- fail_abstract_initializer.carbon
library "[[@TEST_NAME]]";

abstract class A {}
fn G() -> A*;

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_abstract_initializer.carbon:[[@LINE+12]]:14
  // CHECK:STDERR:        │ abstract class A {}
  // CHECK:STDERR:        · ─────────┬────────
  // CHECK:STDERR:        ·          ╰──┤ class was declared abstract here [ClassAbstractHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused x: auto = *G();
  // CHECK:STDERR:        ·              ┳━━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: binding with type `auto` in `var` pattern has abstract
  // CHECK:STDERR:        ·                 ┃        type `A` from its initializer
  // CHECK:STDERR:        ·                 ┃        [AbstractTypeInAutoVarBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: auto = *G();
}

// --- fail_todo_tuple_pattern.carbon
library "[[@TEST_NAME]]";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_todo_tuple_pattern.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   let (unused a: auto, unused b: i32) = (1 as i32, 2 as i32);
  // CHECK:STDERR:        ·   ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        ``auto` as the type of a binding that is not the whole pattern of the declaration`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let (unused a: auto, unused b: i32) = (1 as i32, 2 as i32);
}

// --- fail_todo_parameter.carbon
library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_parameter.carbon:[[@LINE+7]]:16
// CHECK:STDERR: ->     │ fn F(unused x: auto) {}
// CHECK:STDERR:        ·                ━━┳━
// CHECK:STDERR:        ·                  ┗━━┫ error: semantics TODO: `HandleAutoTypeLiteral`
// CHECK:STDERR:        ·                     ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(unused x: auto) {}

// --- fail_todo_pointer_to_auto.carbon
library "[[@TEST_NAME]]";

fn F(p: i32*) {
  // CHECK:STDERR:        ╭─┤ fail_todo_pointer_to_auto.carbon:[[@LINE+7]]:17
  // CHECK:STDERR: ->     │   let unused q: auto* = p;
  // CHECK:STDERR:        ·                 ━━┳━
  // CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `HandleAutoTypeLiteral`
  // CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused q: auto* = p;
}

// --- fail_todo_field.carbon
library "[[@TEST_NAME]]";

class C {
  // CHECK:STDERR:        ╭─┤ fail_todo_field.carbon:[[@LINE+7]]:17
  // CHECK:STDERR: ->     │   var unused x: auto;
  // CHECK:STDERR:        ·                 ━━┳━
  // CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `HandleAutoTypeLiteral`
  // CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: auto;
}

// CHECK:STDOUT: --- let_and_var.carbon = $let_and_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %b.patt.00e: %pattern_type.c0e = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %c.patt.227: %pattern_type.c0e = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt.fd3: %pattern_type.c0e = var_pattern %c.patt.227 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: %i64) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref.loc5: %i64 = name_ref a, %a
// CHECK:STDOUT:   %b: %i64 = wrapper_binding b, %a.ref.loc5
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.c0e = value_binding_pattern b [concrete = constants.%b.patt.00e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.var: ref %i64 = var_storage %c.var_patt
// CHECK:STDOUT:   %b.ref: %i64 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0.loc6: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc6_17.1: <bound method> = bound_method %b.ref, %impl.elem0.loc6
// CHECK:STDOUT:   %specific_fn.loc6: <specific function> = specific_function %impl.elem0.loc6, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc6_17.2: <bound method> = bound_method %b.ref, %specific_fn.loc6
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc6: init %i64 = call %bound_method.loc6_17.2(%b.ref)
// CHECK:STDOUT:   assign %c.var, %Int.as.Copy.impl.Op.call.loc6
// CHECK:STDOUT:   %c: ref %i64 = wrapper_binding c, %c.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.c0e = ref_binding_pattern c [concrete = constants.%c.patt.227]
// CHECK:STDOUT:     %c.var_patt: %pattern_type.c0e = var_pattern %c.patt [concrete = constants.%c.var_patt.fd3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc6_3.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc6_3.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
