// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/generic/import_nested_in_signature.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/generic/import_nested_in_signature.carbon

// A generic function's signature names classes, interfaces and named
// constraints nested in a generic class with the function's own parameters, as
// `Outer(U).Inner(T)`, `Outer(A).Mid` and `Holder(U).I(T)`.
// The import of such a type keeps the specific that it names, and doesn't
// take the one of the class's declaration, so each entry of the imported eval
// block is a distinct constant.

// --- lib.carbon

library "[[@TEST_NAME]]";

class Outer(T: type) {
  class Mid {}
  class Inner(U: type) {}
}

fn Swap[T: type, U: type](unused x: Outer(T).Inner(U)*,
                          y: Outer(U).Inner(T)*) -> Outer(U).Inner(T)* {
  return y;
}

fn TakeMid[A: type](unused x: Outer(A).Mid*) {}

class Holder(T: type) {
  interface I(U: type) {}
  constraint C(U: type) {}
}

fn TakeI(generic T: type, generic U: type,
         unused generic V: Holder(T).I(U) & Holder(U).I(T)) {}

fn TakeC(generic T: type, generic U: type,
         unused generic V: Holder(T).C(U) & Holder(U).C(T)) {}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn F(p: Outer(i32).Inner(bool)*, q: Outer(bool).Inner(i32)*) {
  //@dump-sem-ir-begin
  Swap(p, q);
  //@dump-sem-ir-end
}

fn G(p: Outer(i32).Mid*) {
  //@dump-sem-ir-begin
  TakeMid(p);
  //@dump-sem-ir-end
}

class X {}
impl X as Holder(i32).I(bool) {}
impl X as Holder(bool).I(i32) {}

fn H() {
  //@dump-sem-ir-begin
  TakeI(i32, bool, X);
  TakeC(i32, bool, X);
  //@dump-sem-ir-end
}

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Mid.09a: type = class_type @Mid, @Mid(%i32) [concrete]
// CHECK:STDOUT:   %Inner.9de: type = class_type @Inner, @Inner(%i32, bool) [concrete]
// CHECK:STDOUT:   %ptr.788: type = ptr_type %Inner.9de [concrete]
// CHECK:STDOUT:   %Inner.dee: type = class_type @Inner, @Inner(bool, %i32) [concrete]
// CHECK:STDOUT:   %ptr.f52: type = ptr_type %Inner.dee [concrete]
// CHECK:STDOUT:   %Swap.type: type = fn_type @Swap [concrete]
// CHECK:STDOUT:   %Swap: %Swap.type = struct_value () [concrete]
// CHECK:STDOUT:   %Swap.specific_fn: <specific function> = specific_function %Swap, @Swap(%i32, bool) [concrete]
// CHECK:STDOUT:   %ptr.c41: type = ptr_type %Mid.09a [concrete]
// CHECK:STDOUT:   %TakeMid.type: type = fn_type @TakeMid [concrete]
// CHECK:STDOUT:   %TakeMid: %TakeMid.type = struct_value () [concrete]
// CHECK:STDOUT:   %TakeMid.specific_fn: <specific function> = specific_function %TakeMid, @TakeMid(%i32) [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %I.impl_witness.56f: <witness> = impl_witness @X.as.I.impl.582.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %I.impl_witness.9f6: <witness> = impl_witness @X.as.I.impl.af0.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %TakeI.type: type = fn_type @TakeI [concrete]
// CHECK:STDOUT:   %TakeI: %TakeI.type = struct_value () [concrete]
// CHECK:STDOUT:   %facet_type.040: type = facet_type <@I, @I(%i32, bool) & @I, @I(bool, %i32)> [concrete]
// CHECK:STDOUT:   %facet_value.6cf: %facet_type.040 = facet_value %X, (%I.impl_witness.56f, %I.impl_witness.9f6) [concrete]
// CHECK:STDOUT:   %TakeI.specific_fn: <specific function> = specific_function %TakeI, @TakeI(%i32, bool, %facet_value.6cf) [concrete]
// CHECK:STDOUT:   %TakeC.type: type = fn_type @TakeC [concrete]
// CHECK:STDOUT:   %TakeC: %TakeC.type = struct_value () [concrete]
// CHECK:STDOUT:   %facet_type.d39: type = facet_type <@C, @C(bool, %i32) & @C, @C(%i32, bool)> [concrete]
// CHECK:STDOUT:   %facet_value.81b: %facet_type.d39 = facet_value %X, () [concrete]
// CHECK:STDOUT:   %TakeC.specific_fn: <specific function> = specific_function %TakeC, @TakeC(%i32, bool, %facet_value.81b) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Swap: %Swap.type = import_ref Main//lib, Swap, loaded [concrete = constants.%Swap]
// CHECK:STDOUT:   %Main.TakeMid: %TakeMid.type = import_ref Main//lib, TakeMid, loaded [concrete = constants.%TakeMid]
// CHECK:STDOUT:   %Main.TakeI: %TakeI.type = import_ref Main//lib, TakeI, loaded [concrete = constants.%TakeI]
// CHECK:STDOUT:   %Main.TakeC: %TakeC.type = import_ref Main//lib, TakeC, loaded [concrete = constants.%TakeC]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: %ptr.788, %q.param: %ptr.f52) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Swap.ref: %Swap.type = name_ref Swap, imports.%Main.Swap [concrete = constants.%Swap]
// CHECK:STDOUT:   %p.ref: %ptr.788 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.f52 = name_ref q, %q
// CHECK:STDOUT:   %Swap.specific_fn: <specific function> = specific_function %Swap.ref, @Swap(constants.%i32, bool) [concrete = constants.%Swap.specific_fn]
// CHECK:STDOUT:   %Swap.call: init %ptr.f52 = call %Swap.specific_fn(%p.ref, %q.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %ptr.c41) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %TakeMid.ref: %TakeMid.type = name_ref TakeMid, imports.%Main.TakeMid [concrete = constants.%TakeMid]
// CHECK:STDOUT:   %p.ref: %ptr.c41 = name_ref p, %p
// CHECK:STDOUT:   %TakeMid.specific_fn: <specific function> = specific_function %TakeMid.ref, @TakeMid(constants.%i32) [concrete = constants.%TakeMid.specific_fn]
// CHECK:STDOUT:   %TakeMid.call: init %empty_tuple.type = call %TakeMid.specific_fn(%p.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %TakeI.ref: %TakeI.type = name_ref TakeI, imports.%Main.TakeI [concrete = constants.%TakeI]
// CHECK:STDOUT:   %i32.loc24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc24_14: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %X.ref.loc24: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %facet_value.loc24: %facet_type.040 = facet_value constants.%X, (constants.%I.impl_witness.56f, constants.%I.impl_witness.9f6) [concrete = constants.%facet_value.6cf]
// CHECK:STDOUT:   %.loc24_21: %facet_type.040 = converted constants.%X, %facet_value.loc24 [concrete = constants.%facet_value.6cf]
// CHECK:STDOUT:   %TakeI.specific_fn: <specific function> = specific_function %TakeI.ref, @TakeI(constants.%i32, bool, constants.%facet_value.6cf) [concrete = constants.%TakeI.specific_fn]
// CHECK:STDOUT:   %TakeI.call: init %empty_tuple.type = call %TakeI.specific_fn()
// CHECK:STDOUT:   %TakeC.ref: %TakeC.type = name_ref TakeC, imports.%Main.TakeC [concrete = constants.%TakeC]
// CHECK:STDOUT:   %i32.loc25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc25_14: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %X.ref.loc25: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %facet_value.loc25: %facet_type.d39 = facet_value constants.%X, () [concrete = constants.%facet_value.81b]
// CHECK:STDOUT:   %.loc25_21: %facet_type.d39 = converted constants.%X, %facet_value.loc25 [concrete = constants.%facet_value.81b]
// CHECK:STDOUT:   %TakeC.specific_fn: <specific function> = specific_function %TakeC.ref, @TakeC(constants.%i32, bool, constants.%facet_value.81b) [concrete = constants.%TakeC.specific_fn]
// CHECK:STDOUT:   %TakeC.call: init %empty_tuple.type = call %TakeC.specific_fn()
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
