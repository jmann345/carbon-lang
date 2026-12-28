// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/eval/partial_to_complete.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/eval/partial_to_complete.carbon

// --- introduces_vptr.carbon
library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  virtual fn F(unused self) {}
  eval fn MakePartial(n: i32) -> partial Self { return {.n = n}; }
}

eval fn Make(n: i32) -> Base { return Base.MakePartial(n); }

//@dump-sem-ir-begin
let b: Base = Make(1);
//@dump-sem-ir-end

var bound: array(i32, Make(1).n) = (0,);

// --- inherits_vptr.carbon
library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  virtual fn F(unused self) {}
  eval fn MakePartial(n: i32) -> partial Self { return {.n = n}; }
}

base class Middle {
  extend base: Base;
  var m: i32;
}

class Derived {
  extend base: Middle;
  var d: i32;
  override fn F(unused self) {}
}

musteval fn Make(n: i32) -> Derived {
  return {.base = {.base = Base.MakePartial(n), .m = 2}, .d = 3};
}

//@dump-sem-ir-begin
let d: Derived = Make(1);
//@dump-sem-ir-end

var bound: array(i32, Make(1).n) = (0,);

// --- generic.carbon
library "[[@TEST_NAME]]";

base class Base(T: type) {
  var n: i32;
  virtual fn F(unused self) {}
  eval fn MakePartial(n: i32) -> partial Self { return {.n = n}; }
}

base class Derived(T: type) {
  extend base: Base(T);
  override fn F(unused self) {}
}

fn G(generic T: type, generic N: i32) {
  //@dump-sem-ir-begin
  let unused d: Derived(T) = {.base = {.n = N}};
  //@dump-sem-ir-end
}

fn H() {
  G(bool, 1);
  G((), 2);
}

eval fn Make(generic T: type, n: i32) -> Derived(T) {
  return {.base = Base(T).MakePartial(n)};
}

//@dump-sem-ir-begin
let d: Derived(bool) = Make(bool, 1);
//@dump-sem-ir-end

// --- base_of_constant.carbon
library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  virtual fn F(unused self) {}
}

class Derived {
  extend base: Base;
  var d: i32;
  override fn F(unused self) {}
}

fn Use(unused b: Base) {}

// The base class part of `X` is not a constant itself, because `Base.F` runs
// `Derived.F` on the whole object.
fn G(generic X: Derived) {
  //@dump-sem-ir-begin
  Use(X);
  //@dump-sem-ir-end
}

fn H() {
  G({.base = {.n = 1}, .d = 2} as Derived);
}

//@dump-sem-ir-begin
let b: Base = {.base = {.n = 1}, .d = 2} as Derived;
//@dump-sem-ir-end

// --- fail_todo_base_of_constant_as_generic_argument.carbon
library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  virtual fn F(unused self) {}
}

class Derived {
  extend base: Base;
}

fn G(unused generic X: Base) {}

fn H() {
  G({.n = 1} as Base);
  // TODO: This should be valid: the argument is a part of a constant object.
  // CHECK:STDERR:        ╭─┤ fail_todo_base_of_constant_as_generic_argument.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn G(unused generic X: Base) {}
  // CHECK:STDERR:        ·                     ───┬───
  // CHECK:STDERR:        ·                        ╰──┤ initializing generic parameter `X` declared here
  // CHECK:STDERR:        ·                           │ [InitializingGenericParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   G({.base = {.n = 1}} as Derived);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: argument for generic parameter is not a compile-time constant
  // CHECK:STDERR:        ·           ┃        [CompTimeArgumentNotConstant]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G({.base = {.n = 1}} as Derived);
}

// CHECK:STDOUT: --- introduces_vptr.carbon = $introduces_vptr
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.912: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Base.vtable_ptr: ref %ptr.454 = vtable_ptr @Base.vtable [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.912 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Base.val: %Base = struct_value (%Base.vtable_ptr, %int_1.68a) [concrete]
// CHECK:STDOUT:   %.640: ref %Base = temporary invalid, %Base.val [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Base.ref: type = name_ref Base, %Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   %b: %Base = wrapper_binding b, @__global_init.%.loc12_21.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.912 = value_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc12_21.1: ref %Base = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc12: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc12_20.1: <bound method> = bound_method %int_1, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc12_20.2: <bound method> = bound_method %int_1, %specific_fn.loc12 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %i32 = call %bound_method.loc12_20.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc12_20.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc12_20.2: %i32 = converted %int_1, %.loc12_20.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call: init %Base to %.loc12_21.1 = call %Make.ref(%.loc12_20.2) [concrete = constants.%Base.val]
// CHECK:STDOUT:   %.loc12_21.2: ref %Base = temporary %.loc12_21.1, %Make.call [concrete = constants.%.640]
// CHECK:STDOUT:   %.loc12_21.3: %Base = acquire_value %.loc12_21.2 [concrete = constants.%Base.val]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- inherits_vptr.carbon = $inherits_vptr
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Base.F.type: type = fn_type @Base.F [concrete]
// CHECK:STDOUT:   %Base.F: %Base.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Middle: type = class_type @Middle [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Derived.vtable_ptr: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.746 = value_binding_pattern d [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Base.val.864: %Base = struct_value (%Derived.vtable_ptr, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Middle.val.883: %Middle = struct_value (%Base.val.864, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %Derived.val.4a3: %Derived = struct_value (%Middle.val.883, %int_3.9f3) [concrete]
// CHECK:STDOUT:   %.1d0: ref %Derived = temporary invalid, %Derived.val.4a3 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Derived.ref: type = name_ref Derived, %Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %d: %Derived = wrapper_binding d, @__global_init.%.loc25_24.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.746 = value_binding_pattern d [concrete = constants.%d.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Middle.vtable {
// CHECK:STDOUT:   constants.%Base.F
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.decl.loc17_30.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc25_24.1: ref %Derived = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc25: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc25_23.1: <bound method> = bound_method %int_1, %impl.elem0.loc25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc25_23.2: <bound method> = bound_method %int_1, %specific_fn.loc25 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25: init %i32 = call %bound_method.loc25_23.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc25_23.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc25_23.2: %i32 = converted %int_1, %.loc25_23.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call: init %Derived to %.loc25_24.1 = call %Make.ref(%.loc25_23.2) [concrete = constants.%Derived.val.4a3]
// CHECK:STDOUT:   %.loc25_24.2: ref %Derived = temporary %.loc25_24.1, %Make.call [concrete = constants.%.1d0]
// CHECK:STDOUT:   %.loc25_24.3: %Derived = acquire_value %.loc25_24.2 [concrete = constants.%Derived.val.4a3]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Base.6c2: type = class_type @Base, @Base(%T.d9f) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N.586: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %.d0b: type = partial_type %Base.6c2 [symbolic]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %struct_type.vptr.n: type = struct_type {.<vptr>: %ptr.454, .n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.6b7: <witness> = complete_type_witness %struct_type.vptr.n [concrete]
// CHECK:STDOUT:   %require_complete.3f6: <witness> = require_complete_type %.d0b [symbolic]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %uninit: %ptr.454 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N.586) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Derived.type: type = parameterized_class_name_type @Derived [concrete]
// CHECK:STDOUT:   %Derived.generic: %Derived.type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.cdf: type = class_type @Derived, @Derived(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.848: type = pattern_type %Derived.cdf [symbolic]
// CHECK:STDOUT:   %require_complete.15a: <witness> = require_complete_type %Derived.cdf [symbolic]
// CHECK:STDOUT:   %N.patt.713: %pattern_type.d94 = symbolic_binding_pattern N, 1 [symbolic]
// CHECK:STDOUT:   %N.880: %i32 = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %d.patt.62d: %pattern_type.848 = value_binding_pattern d [symbolic]
// CHECK:STDOUT:   %struct.786: %struct_type.n = struct_value (%N.880) [symbolic]
// CHECK:STDOUT:   %struct_type.base.05f: type = struct_type {.base: %struct_type.n} [concrete]
// CHECK:STDOUT:   %struct.67c: %struct_type.base.05f = struct_value (%struct.786) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.cb3: <bound method> = bound_method %N.880, %Int.as.Copy.impl.Op.429 [symbolic]
// CHECK:STDOUT:   %bound_method.8e5: <bound method> = bound_method %N.880, %Int.as.Copy.impl.Op.specific_fn [symbolic]
// CHECK:STDOUT:   %struct.7f8: %.d0b = struct_value (%uninit, %N.880) [symbolic]
// CHECK:STDOUT:   %Base.val.533: %Base.6c2 = struct_value (%uninit, %N.880) [symbolic]
// CHECK:STDOUT:   %Derived.val.76b: %Derived.cdf = struct_value (%Base.val.533) [symbolic]
// CHECK:STDOUT:   %Derived.vtable_ptr.d47: ref %ptr.454 = vtable_ptr @Derived.vtable, @Derived(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Base.val.d30: %Base.6c2 = struct_value (%Derived.vtable_ptr.d47, %N.880) [symbolic]
// CHECK:STDOUT:   %Derived.val.4bb: %Derived.cdf = struct_value (%Base.val.d30) [symbolic]
// CHECK:STDOUT:   %.a35: ref %Derived.cdf = temporary invalid, %Derived.val.4bb [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.4a0: <witness> = lookup_impl_witness %Derived.cdf, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.479: <witness> = lookup_impl_witness %Derived.cdf, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.da6: %Destroy.type = facet_value %Derived.cdf, (%DestroyImpl.lookup_impl_witness.4a0, %SubobjectDestroy.lookup_impl_witness.479) [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Derived.6cf: type = class_type @Derived, @Derived(bool) [concrete]
// CHECK:STDOUT:   %Base.6f4: type = class_type @Base, @Base(bool) [concrete]
// CHECK:STDOUT:   %struct_type.base.869: type = struct_type {.base: %Base.6f4} [concrete]
// CHECK:STDOUT:   %complete_type.b97: <witness> = complete_type_witness %struct_type.base.869 [concrete]
// CHECK:STDOUT:   %pattern_type.1c3: type = pattern_type %Derived.6cf [concrete]
// CHECK:STDOUT:   %d.patt.e67: %pattern_type.1c3 = value_binding_pattern d [concrete]
// CHECK:STDOUT:   %Make.specific_fn: <specific function> = specific_function %Make, @Make(bool) [concrete]
// CHECK:STDOUT:   %.cbc: type = partial_type %Base.6f4 [concrete]
// CHECK:STDOUT:   %Derived.vtable_ptr.4a2: ref %ptr.454 = vtable_ptr @Derived.vtable, @Derived(bool) [concrete]
// CHECK:STDOUT:   %struct.f90: %struct_type.n = struct_value (%int_1.68a) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.a01: <bound method> = bound_method %int_1.68a, %Int.as.Copy.impl.Op.429 [concrete]
// CHECK:STDOUT:   %bound_method.b17: <bound method> = bound_method %int_1.68a, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %struct.85e: %.cbc = struct_value (%uninit, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Base.val.8f4: %Base.6f4 = struct_value (%uninit, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Derived.val.611: %Derived.6cf = struct_value (%Base.val.8f4) [concrete]
// CHECK:STDOUT:   %Base.val.e6c: %Base.6f4 = struct_value (%Derived.vtable_ptr.4a2, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Derived.val.1f4: %Derived.6cf = struct_value (%Base.val.e6c) [concrete]
// CHECK:STDOUT:   %.78f: ref %Derived.6cf = temporary invalid, %Derived.val.1f4 [concrete]
// CHECK:STDOUT:   %d.patt.df6: %pattern_type.1c3 = value_binding_pattern d [concrete]
// CHECK:STDOUT:   %struct.4e2: %struct_type.base.05f = struct_value (%struct.f90) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_47.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.57e: %SubobjectDestroy.type = facet_value %Derived.6cf, (%custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.521: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.57e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3e2: %Destroy.type = facet_value %Derived.6cf, (%DestroyImpl.impl_witness.521, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.8d9: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.3e2) [concrete]
// CHECK:STDOUT:   %Derived.d6e: type = class_type @Derived, @Derived(%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Base.ceb: type = class_type @Base, @Base(%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %struct_type.base.d47: type = struct_type {.base: %Base.ceb} [concrete]
// CHECK:STDOUT:   %complete_type.413: <witness> = complete_type_witness %struct_type.base.d47 [concrete]
// CHECK:STDOUT:   %pattern_type.bee: type = pattern_type %Derived.d6e [concrete]
// CHECK:STDOUT:   %d.patt.dd5: %pattern_type.bee = value_binding_pattern d [concrete]
// CHECK:STDOUT:   %struct.fba: %struct_type.n = struct_value (%int_2.2e0) [concrete]
// CHECK:STDOUT:   %struct.10d: %struct_type.base.05f = struct_value (%struct.fba) [concrete]
// CHECK:STDOUT:   %.fb3: type = partial_type %Base.ceb [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound.04e: <bound method> = bound_method %int_2.2e0, %Int.as.Copy.impl.Op.429 [concrete]
// CHECK:STDOUT:   %bound_method.230: <bound method> = bound_method %int_2.2e0, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %struct.bed: %.fb3 = struct_value (%uninit, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %Base.val.9cf: %Base.ceb = struct_value (%uninit, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %Derived.val.866: %Derived.d6e = struct_value (%Base.val.9cf) [concrete]
// CHECK:STDOUT:   %Derived.vtable_ptr.953: ref %ptr.454 = vtable_ptr @Derived.vtable, @Derived(%empty_tuple.type) [concrete]
// CHECK:STDOUT:   %Base.val.de9: %Base.ceb = struct_value (%Derived.vtable_ptr.953, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %Derived.val.7f6: %Derived.d6e = struct_value (%Base.val.de9) [concrete]
// CHECK:STDOUT:   %.2ae: ref %Derived.d6e = temporary invalid, %Derived.val.7f6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc16_47.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.85d: %SubobjectDestroy.type = facet_value %Derived.d6e, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.203: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.85d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c57: %Destroy.type = facet_value %Derived.d6e, (%DestroyImpl.impl_witness.203, %custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.cb1: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.c57) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %.loc30_20: type = splice_block %Derived [concrete = constants.%Derived.6cf] {
// CHECK:STDOUT:     %Derived.ref: %Derived.type = name_ref Derived, %Derived.decl [concrete = constants.%Derived.generic]
// CHECK:STDOUT:     %.loc30_16: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %Derived: type = class_type @Derived, @Derived(bool) [concrete = constants.%Derived.6cf]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d: %Derived.6cf = wrapper_binding d, @__global_init.%.loc30_36.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.1c3 = value_binding_pattern d [concrete = constants.%d.patt.e67]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.specific_fn.loc7_1.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.specific_fn.loc12_1.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%T.loc14_15.2: type, %N.loc14_32.2: %i32) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Derived.loc16_26.2: type = class_type @Derived, @Derived(%T.loc14_15.1) [symbolic = %Derived.loc16_26.2 (constants.%Derived.cdf)]
// CHECK:STDOUT:   %require_complete.loc16_26: <witness> = require_complete_type %Derived.loc16_26.2 [symbolic = %require_complete.loc16_26 (constants.%require_complete.15a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Derived.loc16_26.2 [symbolic = %pattern_type (constants.%pattern_type.848)]
// CHECK:STDOUT:   %d.patt.loc16_15.2: @G.%pattern_type (%pattern_type.848) = value_binding_pattern d [symbolic = %d.patt.loc16_15.2 (constants.%d.patt.62d)]
// CHECK:STDOUT:   %struct.loc16_46.1: %struct_type.n = struct_value (%N.loc14_32.1) [symbolic = %struct.loc16_46.1 (constants.%struct.786)]
// CHECK:STDOUT:   %struct.loc16_47: %struct_type.base.05f = struct_value (%struct.loc16_46.1) [symbolic = %struct.loc16_47 (constants.%struct.67c)]
// CHECK:STDOUT:   %Base: type = class_type @Base, @Base(%T.loc14_15.1) [symbolic = %Base (constants.%Base.6c2)]
// CHECK:STDOUT:   %.loc16_47.16: type = partial_type %Base [symbolic = %.loc16_47.16 (constants.%.d0b)]
// CHECK:STDOUT:   %require_complete.loc16_47: <witness> = require_complete_type %.loc16_47.16 [symbolic = %require_complete.loc16_47 (constants.%require_complete.3f6)]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound: <bound method> = bound_method %N.loc14_32.1, constants.%Int.as.Copy.impl.Op.429 [symbolic = %Int.as.Copy.impl.Op.bound (constants.%Int.as.Copy.impl.Op.bound.cb3)]
// CHECK:STDOUT:   %bound_method.loc16_45.3: <bound method> = bound_method %N.loc14_32.1, constants.%Int.as.Copy.impl.Op.specific_fn [symbolic = %bound_method.loc16_45.3 (constants.%bound_method.8e5)]
// CHECK:STDOUT:   %struct.loc16_46.2: @G.%.loc16_47.16 (%.d0b) = struct_value (constants.%uninit, %N.loc14_32.1) [symbolic = %struct.loc16_46.2 (constants.%struct.7f8)]
// CHECK:STDOUT:   %Base.val.loc16_47.1: @G.%Base (%Base.6c2) = struct_value (constants.%uninit, %N.loc14_32.1) [symbolic = %Base.val.loc16_47.1 (constants.%Base.val.533)]
// CHECK:STDOUT:   %Derived.val.loc16_47.1: @G.%Derived.loc16_26.2 (%Derived.cdf) = struct_value (%Base.val.loc16_47.1) [symbolic = %Derived.val.loc16_47.1 (constants.%Derived.val.76b)]
// CHECK:STDOUT:   %Derived.vtable_ptr.loc16_47.2: ref %ptr.454 = vtable_ptr @Derived.vtable, @Derived(%T.loc14_15.1) [symbolic = %Derived.vtable_ptr.loc16_47.2 (constants.%Derived.vtable_ptr.d47)]
// CHECK:STDOUT:   %Base.val.loc16_47.2: @G.%Base (%Base.6c2) = struct_value (%Derived.vtable_ptr.loc16_47.2, %N.loc14_32.1) [symbolic = %Base.val.loc16_47.2 (constants.%Base.val.d30)]
// CHECK:STDOUT:   %Derived.val.loc16_47.2: @G.%Derived.loc16_26.2 (%Derived.cdf) = struct_value (%Base.val.loc16_47.2) [symbolic = %Derived.val.loc16_47.2 (constants.%Derived.val.4bb)]
// CHECK:STDOUT:   %.loc16_47.17: ref @G.%Derived.loc16_26.2 (%Derived.cdf) = temporary invalid, %Derived.val.loc16_47.2 [symbolic = %.loc16_47.17 (constants.%.a35)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Derived.loc16_26.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.4a0)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Derived.loc16_26.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.479)]
// CHECK:STDOUT:   %Destroy.facet.loc16_47.3: %Destroy.type = facet_value %Derived.loc16_26.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc16_47.3 (constants.%Destroy.facet.da6)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %N.ref: %i32 = name_ref N, %N.loc14_32.2 [symbolic = %N.loc14_32.1 (constants.%N.880)]
// CHECK:STDOUT:     %.loc16_46.1: %struct_type.n = struct_literal (%N.ref) [symbolic = %struct.loc16_46.1 (constants.%struct.786)]
// CHECK:STDOUT:     %.loc16_47.1: %struct_type.base.05f = struct_literal (%.loc16_46.1) [symbolic = %struct.loc16_47 (constants.%struct.67c)]
// CHECK:STDOUT:     %.loc16_47.2: ref @G.%Derived.loc16_26.2 (%Derived.cdf) = temporary_storage
// CHECK:STDOUT:     %.loc16_47.3: ref @G.%.loc16_47.16 (%.d0b) = class_element_access %.loc16_47.2, element0
// CHECK:STDOUT:     %.loc16_46.2: ref %ptr.454 = class_element_access %.loc16_47.3, element0
// CHECK:STDOUT:     %uninit: %ptr.454 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:     %.loc16_46.3: init %ptr.454 to %.loc16_46.2 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:     %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc16_45.1: <bound method> = bound_method %N.ref, %impl.elem0 [symbolic = %Int.as.Copy.impl.Op.bound (constants.%Int.as.Copy.impl.Op.bound.cb3)]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc16_45.2: <bound method> = bound_method %N.ref, %specific_fn [symbolic = %bound_method.loc16_45.3 (constants.%bound_method.8e5)]
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc16_45.2(%N.ref) [symbolic = %N.loc14_32.1 (constants.%N.880)]
// CHECK:STDOUT:     %.loc16_46.4: ref %i32 = class_element_access %.loc16_47.3, element1
// CHECK:STDOUT:     %.loc16_46.5: init %i32 to %.loc16_46.4 = in_place_init %Int.as.Copy.impl.Op.call [symbolic = %N.loc14_32.1 (constants.%N.880)]
// CHECK:STDOUT:     %.loc16_46.6: init @G.%.loc16_47.16 (%.d0b) to %.loc16_47.3 = class_init (%.loc16_46.3, %.loc16_46.5) [symbolic = %struct.loc16_46.2 (constants.%struct.7f8)]
// CHECK:STDOUT:     %.loc16_47.4: init @G.%.loc16_47.16 (%.d0b) = converted %.loc16_46.1, %.loc16_46.6 [symbolic = %struct.loc16_46.2 (constants.%struct.7f8)]
// CHECK:STDOUT:     %.loc16_47.5: init @G.%Base (%Base.6c2) = as_compatible %.loc16_47.4 [symbolic = %Base.val.loc16_47.1 (constants.%Base.val.533)]
// CHECK:STDOUT:     %.loc16_47.6: init @G.%Derived.loc16_26.2 (%Derived.cdf) to %.loc16_47.2 = class_init (%.loc16_47.5) [symbolic = %Derived.val.loc16_47.1 (constants.%Derived.val.76b)]
// CHECK:STDOUT:     %Derived.vtable_ptr.loc16_47.1: ref %ptr.454 = vtable_ptr @Derived.vtable, @Derived(constants.%T.d9f) [symbolic = %Derived.vtable_ptr.loc16_47.2 (constants.%Derived.vtable_ptr.d47)]
// CHECK:STDOUT:     %.loc16_47.7: ref @G.%Base (%Base.6c2) = class_element_access %.loc16_47.2, element0
// CHECK:STDOUT:     %.loc16_47.8: ref %ptr.454 = class_element_access %.loc16_47.7, element0
// CHECK:STDOUT:     %.loc16_47.9: init %ptr.454 to %.loc16_47.8 = in_place_init %Derived.vtable_ptr.loc16_47.1 [symbolic = %Derived.vtable_ptr.loc16_47.2 (constants.%Derived.vtable_ptr.d47)]
// CHECK:STDOUT:     %.loc16_47.10: init @G.%Derived.loc16_26.2 (%Derived.cdf) = update_init %.loc16_47.6, %.loc16_47.9 [symbolic = %Derived.val.loc16_47.2 (constants.%Derived.val.4bb)]
// CHECK:STDOUT:     %.loc16_47.11: init @G.%Derived.loc16_26.2 (%Derived.cdf) = converted %.loc16_47.1, %.loc16_47.10 [symbolic = %Derived.val.loc16_47.2 (constants.%Derived.val.4bb)]
// CHECK:STDOUT:     %.loc16_47.12: ref @G.%Derived.loc16_26.2 (%Derived.cdf) = temporary %.loc16_47.2, %.loc16_47.11 [symbolic = %.loc16_47.17 (constants.%.a35)]
// CHECK:STDOUT:     %.loc16_47.13: @G.%Derived.loc16_26.2 (%Derived.cdf) = acquire_value %.loc16_47.12 [symbolic = %Derived.val.loc16_47.2 (constants.%Derived.val.4bb)]
// CHECK:STDOUT:     %.loc16_26: type = splice_block %Derived.loc16_26.1 [symbolic = %Derived.loc16_26.2 (constants.%Derived.cdf)] {
// CHECK:STDOUT:       %Derived.ref: %Derived.type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived.generic]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %T.loc14_15.2 [symbolic = %T.loc14_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %Derived.loc16_26.1: type = class_type @Derived, @Derived(constants.%T.d9f) [symbolic = %Derived.loc16_26.2 (constants.%Derived.cdf)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %d: @G.%Derived.loc16_26.2 (%Derived.cdf) = wrapper_binding d, %.loc16_47.13
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %d.patt.loc16_15.1: @G.%pattern_type (%pattern_type.848) = value_binding_pattern d [symbolic = %d.patt.loc16_15.2 (constants.%d.patt.62d)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc16_47.1: %Destroy.type = facet_value constants.%Derived.cdf, (constants.%DestroyImpl.lookup_impl_witness.4a0, constants.%SubobjectDestroy.lookup_impl_witness.479) [symbolic = %Destroy.facet.loc16_47.3 (constants.%Destroy.facet.da6)]
// CHECK:STDOUT:     %.loc16_47.14: %Destroy.type = converted constants.%Derived.cdf, %Destroy.facet.loc16_47.1 [symbolic = %Destroy.facet.loc16_47.3 (constants.%Destroy.facet.da6)]
// CHECK:STDOUT:     %Destroy.facet.loc16_47.2: %Destroy.type = facet_value constants.%Derived.cdf, (constants.%DestroyImpl.lookup_impl_witness.4a0, constants.%SubobjectDestroy.lookup_impl_witness.479) [symbolic = %Destroy.facet.loc16_47.3 (constants.%Destroy.facet.da6)]
// CHECK:STDOUT:     %.loc16_47.15: %Destroy.type = converted constants.%Derived.cdf, %Destroy.facet.loc16_47.2 [symbolic = %Destroy.facet.loc16_47.3 (constants.%Destroy.facet.da6)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc16_47.12)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.1(%self.param: ref %ptr.454) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.2(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.3(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.4(%self.param: ref %struct_type.vptr.n) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.5(%self.param: ref %Base.6f4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.6(%self.param: ref %struct_type.base.869) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.7(%self.param: ref %Derived.6cf) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.8(%self.param: ref %Base.ceb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.9(%self.param: ref %struct_type.base.d47) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_47.10(%self.param: ref %Derived.d6e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %.loc30_29: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %Make.specific_fn: <specific function> = specific_function %Make.ref, @Make(bool) [concrete = constants.%Make.specific_fn]
// CHECK:STDOUT:   %.loc30_36.1: ref %Derived.6cf = temporary_storage
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc30_35.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc30_35.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc30_35.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc30_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc30_35.2: %i32 = converted %int_1, %.loc30_35.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Make.call: init %Derived.6cf to %.loc30_36.1 = call %Make.specific_fn(%.loc30_35.2) [concrete = constants.%Derived.val.1f4]
// CHECK:STDOUT:   %.loc30_36.2: ref %Derived.6cf = temporary %.loc30_36.1, %Make.call [concrete = constants.%.78f]
// CHECK:STDOUT:   %.loc30_36.3: %Derived.6cf = acquire_value %.loc30_36.2 [concrete = constants.%Derived.val.1f4]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%T.d9f, constants.%N.880) {
// CHECK:STDOUT:   %T.patt.loc14_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_15.1 => constants.%T.d9f
// CHECK:STDOUT:   %N.patt.loc14_32.2 => constants.%N.patt.713
// CHECK:STDOUT:   %N.loc14_32.1 => constants.%N.880
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(bool, constants.%int_1.68a) {
// CHECK:STDOUT:   %T.patt.loc14_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_15.1 => bool
// CHECK:STDOUT:   %N.patt.loc14_32.2 => constants.%N.patt.713
// CHECK:STDOUT:   %N.loc14_32.1 => constants.%int_1.68a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Derived.loc16_26.2 => constants.%Derived.6cf
// CHECK:STDOUT:   %require_complete.loc16_26 => constants.%complete_type.b97
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.1c3
// CHECK:STDOUT:   %d.patt.loc16_15.2 => constants.%d.patt.df6
// CHECK:STDOUT:   %struct.loc16_46.1 => constants.%struct.f90
// CHECK:STDOUT:   %struct.loc16_47 => constants.%struct.4e2
// CHECK:STDOUT:   %Base => constants.%Base.6f4
// CHECK:STDOUT:   %.loc16_47.16 => constants.%.cbc
// CHECK:STDOUT:   %require_complete.loc16_47 => constants.%complete_type.6b7
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.a01
// CHECK:STDOUT:   %bound_method.loc16_45.3 => constants.%bound_method.b17
// CHECK:STDOUT:   %struct.loc16_46.2 => constants.%struct.85e
// CHECK:STDOUT:   %Base.val.loc16_47.1 => constants.%Base.val.8f4
// CHECK:STDOUT:   %Derived.val.loc16_47.1 => constants.%Derived.val.611
// CHECK:STDOUT:   %Derived.vtable_ptr.loc16_47.2 => constants.%Derived.vtable_ptr.4a2
// CHECK:STDOUT:   %Base.val.loc16_47.2 => constants.%Base.val.e6c
// CHECK:STDOUT:   %Derived.val.loc16_47.2 => constants.%Derived.val.1f4
// CHECK:STDOUT:   %.loc16_47.17 => constants.%.78f
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.521
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.7
// CHECK:STDOUT:   %Destroy.facet.loc16_47.3 => constants.%Destroy.facet.3e2
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.8d9
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%empty_tuple.type, constants.%int_2.2e0) {
// CHECK:STDOUT:   %T.patt.loc14_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc14_15.1 => constants.%empty_tuple.type
// CHECK:STDOUT:   %N.patt.loc14_32.2 => constants.%N.patt.713
// CHECK:STDOUT:   %N.loc14_32.1 => constants.%int_2.2e0
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Derived.loc16_26.2 => constants.%Derived.d6e
// CHECK:STDOUT:   %require_complete.loc16_26 => constants.%complete_type.413
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bee
// CHECK:STDOUT:   %d.patt.loc16_15.2 => constants.%d.patt.dd5
// CHECK:STDOUT:   %struct.loc16_46.1 => constants.%struct.fba
// CHECK:STDOUT:   %struct.loc16_47 => constants.%struct.10d
// CHECK:STDOUT:   %Base => constants.%Base.ceb
// CHECK:STDOUT:   %.loc16_47.16 => constants.%.fb3
// CHECK:STDOUT:   %require_complete.loc16_47 => constants.%complete_type.6b7
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound => constants.%Int.as.Copy.impl.Op.bound.04e
// CHECK:STDOUT:   %bound_method.loc16_45.3 => constants.%bound_method.230
// CHECK:STDOUT:   %struct.loc16_46.2 => constants.%struct.bed
// CHECK:STDOUT:   %Base.val.loc16_47.1 => constants.%Base.val.9cf
// CHECK:STDOUT:   %Derived.val.loc16_47.1 => constants.%Derived.val.866
// CHECK:STDOUT:   %Derived.vtable_ptr.loc16_47.2 => constants.%Derived.vtable_ptr.953
// CHECK:STDOUT:   %Base.val.loc16_47.2 => constants.%Base.val.de9
// CHECK:STDOUT:   %Derived.val.loc16_47.2 => constants.%Derived.val.7f6
// CHECK:STDOUT:   %.loc16_47.17 => constants.%.2ae
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.203
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.10
// CHECK:STDOUT:   %Destroy.facet.loc16_47.3 => constants.%Destroy.facet.c57
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.cb1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- base_of_constant.carbon = $base_of_constant
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.912: type = pattern_type %Base [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %Derived: type = class_type @Derived [concrete]
// CHECK:STDOUT:   %pattern_type.746: type = pattern_type %Derived [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %X.patt: %pattern_type.746 = symbolic_binding_pattern X, 0 [symbolic]
// CHECK:STDOUT:   %X: %Derived = symbolic_binding X, 0 [symbolic]
// CHECK:STDOUT:   %.8bf: ref %Base = class_element_access %X, element0 [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct.797: %struct_type.n = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %struct_type.base.d.584: type = struct_type {.base: %struct_type.n, .d: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct.890: %struct_type.base.d.584 = struct_value (%struct.797, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %.edf7: type = partial_type %Base [concrete]
// CHECK:STDOUT:   %uninit: %ptr.454 = uninitialized_value [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct.2cb: %.edf7 = struct_value (%uninit, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Base.val.e23: %Base = struct_value (%uninit, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Derived.val.a15: %Derived = struct_value (%Base.val.e23, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %Derived.vtable_ptr: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete]
// CHECK:STDOUT:   %Base.val.864: %Base = struct_value (%Derived.vtable_ptr, %int_1.68a) [concrete]
// CHECK:STDOUT:   %Derived.val.a7a: %Derived = struct_value (%Base.val.864, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %.9a4: ref %Derived = temporary invalid, %Derived.val.a7a [concrete]
// CHECK:STDOUT:   %b.patt.8db: %pattern_type.912 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %.277: ref %Base = class_element_access %.9a4, element0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Base.ref: type = name_ref Base, %Base.decl [concrete = constants.%Base]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.912 = value_binding_pattern b [concrete = constants.%b.patt.8db]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Base.vtable {
// CHECK:STDOUT:   @Base.%Base.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @Derived.vtable {
// CHECK:STDOUT:   @Derived.%Derived.F.decl.loc11_30.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%X.loc18_15.2: %Derived) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc20_7.4: ref %Base = class_element_access %X.loc18_15.1, element0 [symbolic = %.loc20_7.4 (constants.%.8bf)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:     %X.ref: %Derived = name_ref X, %X.loc18_15.2 [symbolic = %X.loc18_15.1 (constants.%X)]
// CHECK:STDOUT:     %.loc20_7.1: ref %Base = class_element_access %X.ref, element0 [symbolic = %.loc20_7.4 (constants.%.8bf)]
// CHECK:STDOUT:     %.loc20_7.2: ref %Base = converted %X.ref, %.loc20_7.1 [symbolic = %.loc20_7.4 (constants.%.8bf)]
// CHECK:STDOUT:     %.loc20_7.3: %Base = acquire_value %.loc20_7.2
// CHECK:STDOUT:     %Use.call: init %empty_tuple.type = call %Use.ref(%.loc20_7.3)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc29_31.1: %struct_type.n = struct_literal (%int_1) [concrete = constants.%struct.797]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc29_40.1: %struct_type.base.d.584 = struct_literal (%.loc29_31.1, %int_2) [concrete = constants.%struct.890]
// CHECK:STDOUT:   %Derived.ref: type = name_ref Derived, file.%Derived.decl [concrete = constants.%Derived]
// CHECK:STDOUT:   %.loc29_40.2: ref %Derived = temporary_storage
// CHECK:STDOUT:   %.loc29_40.3: ref %.edf7 = class_element_access %.loc29_40.2, element0
// CHECK:STDOUT:   %.loc29_31.2: ref %ptr.454 = class_element_access %.loc29_40.3, element0
// CHECK:STDOUT:   %uninit: %ptr.454 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc29_31.3: init %ptr.454 to %.loc29_31.2 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %impl.elem0.loc29_31: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc29_31.1: <bound method> = bound_method %int_1, %impl.elem0.loc29_31 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc29_31: <specific function> = specific_function %impl.elem0.loc29_31, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc29_31.2: <bound method> = bound_method %int_1, %specific_fn.loc29_31 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_31: init %i32 = call %bound_method.loc29_31.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_31.4: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_31 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_31.5: ref %i32 = class_element_access %.loc29_40.3, element1
// CHECK:STDOUT:   %.loc29_31.6: init %i32 to %.loc29_31.5 = in_place_init %.loc29_31.4 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29_31.7: init %.edf7 to %.loc29_40.3 = class_init (%.loc29_31.3, %.loc29_31.6) [concrete = constants.%struct.2cb]
// CHECK:STDOUT:   %.loc29_40.4: init %.edf7 = converted %.loc29_31.1, %.loc29_31.7 [concrete = constants.%struct.2cb]
// CHECK:STDOUT:   %.loc29_40.5: init %Base = as_compatible %.loc29_40.4 [concrete = constants.%Base.val.e23]
// CHECK:STDOUT:   %impl.elem0.loc29_40: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc29_40.1: <bound method> = bound_method %int_2, %impl.elem0.loc29_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc29_40: <specific function> = specific_function %impl.elem0.loc29_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc29_40.2: <bound method> = bound_method %int_2, %specific_fn.loc29_40 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_40: init %i32 = call %bound_method.loc29_40.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc29_40.6: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_40 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc29_40.7: ref %i32 = class_element_access %.loc29_40.2, element1
// CHECK:STDOUT:   %.loc29_40.8: init %i32 to %.loc29_40.7 = in_place_init %.loc29_40.6 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc29_40.9: init %Derived to %.loc29_40.2 = class_init (%.loc29_40.5, %.loc29_40.8) [concrete = constants.%Derived.val.a15]
// CHECK:STDOUT:   %Derived.vtable_ptr: ref %ptr.454 = vtable_ptr @Derived.vtable [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc29_40.10: ref %Base = class_element_access %.loc29_40.2, element0
// CHECK:STDOUT:   %.loc29_40.11: ref %ptr.454 = class_element_access %.loc29_40.10, element0
// CHECK:STDOUT:   %.loc29_40.12: init %ptr.454 to %.loc29_40.11 = in_place_init %Derived.vtable_ptr [concrete = constants.%Derived.vtable_ptr]
// CHECK:STDOUT:   %.loc29_40.13: init %Derived = update_init %.loc29_40.9, %.loc29_40.12 [concrete = constants.%Derived.val.a7a]
// CHECK:STDOUT:   %.loc29_42.1: init %Derived = converted %.loc29_40.1, %.loc29_40.13 [concrete = constants.%Derived.val.a7a]
// CHECK:STDOUT:   %.loc29_42.2: ref %Derived = temporary %.loc29_40.2, %.loc29_42.1 [concrete = constants.%.9a4]
// CHECK:STDOUT:   %.loc29_42.3: ref %Base = class_element_access %.loc29_42.2, element0 [concrete = constants.%.277]
// CHECK:STDOUT:   %.loc29_42.4: ref %Base = converted %.loc29_42.1, %.loc29_42.3 [concrete = constants.%.277]
// CHECK:STDOUT:   %.loc29_42.5: %Base = acquire_value %.loc29_42.4
// CHECK:STDOUT:   %b: %Base = wrapper_binding b, %.loc29_42.5
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%X) {
// CHECK:STDOUT:   %X.patt.loc18_15.2 => constants.%X.patt
// CHECK:STDOUT:   %X.loc18_15.1 => constants.%X
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%Derived.val.a7a) {
// CHECK:STDOUT:   %X.patt.loc18_15.2 => constants.%X.patt
// CHECK:STDOUT:   %X.loc18_15.1 => constants.%Derived.val.a7a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc20_7.4 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
