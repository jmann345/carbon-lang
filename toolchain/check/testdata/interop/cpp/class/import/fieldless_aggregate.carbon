// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/fieldless_aggregate.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/fieldless_aggregate.carbon

// --- records.h

struct alignas(16) Tag {
  unsigned : 0;
};

union alignas(8) Empty {
  unsigned : 0;
};

union Active {
  unsigned : 0;
  int n;
};

struct Built {
  Built() {}
};

struct Base {};
struct Derived : Base {};

struct Bits {
  unsigned : 0;
  unsigned n : 3;
};

struct Storage {
  unsigned : 0;
  unsigned : 3;
};

union Constructed {
  int n;
  Constructed() : n(42) {}
};

// --- separator_only.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// These separators do not supply any fields to initialize.
fn Tags() -> array(Cpp.Tag, 2) {
  let blank: {} = {};
  return (blank, {});
}

fn MakeEmpty() -> Cpp.Empty {
  //@dump-sem-ir-begin
  return {};
  //@dump-sem-ir-end
}

// A real member of a union still needs its own store.
fn FormActive() {
  //@dump-sem-ir-begin
  var unused x: const Cpp.Active = {.n = 42};
  //@dump-sem-ir-end
}

// --- nested_constant.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

class Box {
  var tag: Cpp.Tag;
  var slot: Cpp.Empty;
}

// The class and union subobjects can both occur in an aggregate constant.
//@dump-sem-ir-begin
alias Folded = {.tag = {}, .slot = {}} as Box;
//@dump-sem-ir-end

// --- fail_empty_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Empty braces cannot bypass a user-provided constructor.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_empty_constructor.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused x: Cpp.Built = {};
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Built`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Built = {};
}

// --- fail_empty_base.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Even an empty base is an aggregate element.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_empty_base.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused x: Cpp.Derived = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Derived`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Derived = {};
}

// --- fail_bit_field.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// A field omitted from the imported layout is still a field in C++.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_bit_field.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused x: Cpp.Bits = {};
  // CHECK:STDERR:        ·   ━━━┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Bits`
  // CHECK:STDERR:        ·         ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Bits = {};
}

// --- fail_unnamed_storage.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// An unnamed field of positive width is not a zero-width separator.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_unnamed_storage.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused x: Cpp.Storage = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Storage`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Storage = {};
}

// --- fail_missing_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_missing_member.carbon:[[@LINE+8]]:30
  // CHECK:STDERR: ->     │   var unused x: Cpp.Active = {};
  // CHECK:STDERR:        ·                              ┳━
  // CHECK:STDERR:        ·                              ┗━━┫ error: initializer for union `Cpp.Active` must
  // CHECK:STDERR:        ·                                 ┃        designate exactly one field; found 0
  // CHECK:STDERR:        ·                                 ┃        [UnionInitNotSingleField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Active = {};
}

// --- fail_unexpected_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_unexpected_member.carbon:[[@LINE+7]]:29
  // CHECK:STDERR: ->     │   var unused x: Cpp.Empty = {.n = 1};
  // CHECK:STDERR:        ·                             ┳━━━━━━━
  // CHECK:STDERR:        ·                             ┗━━┫ error: union `Cpp.Empty` has no field named `n`
  // CHECK:STDERR:        ·                                ┃        [UnionInitUnknownField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Empty = {.n = 1};
}

// --- fail_union_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_union_constructor.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused x: Cpp.Constructed = {.n = 1};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·      ┃        `{.n: Core.IntLiteral}` to `Cpp.Constructed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused x: Cpp.Constructed = {.n = 1};
}

// CHECK:STDOUT: --- separator_only.carbon = $separator_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Tag: type = class_type @Tag [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %Empty: type = class_type @Empty [concrete]
// CHECK:STDOUT:   %Empty.val: %Empty = struct_value () [concrete]
// CHECK:STDOUT:   %Active: type = class_type @Active [concrete]
// CHECK:STDOUT:   %const.45e: type = const_type %Active [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.c26: type = pattern_type %const.45e [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.c26 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.c26 = var_pattern %x.patt [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n = struct_value (%int_42.20e) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Tag = %Tag.decl
// CHECK:STDOUT:     .Empty = %Empty.decl
// CHECK:STDOUT:     .Active = %Active.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Tag.decl: type = class_decl @Tag [concrete = constants.%Tag] {} {}
// CHECK:STDOUT:   %Empty.decl: type = class_decl @Empty [concrete = constants.%Empty] {} {}
// CHECK:STDOUT:   %Active.decl: type = class_decl @Active [concrete = constants.%Active] {} {}
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeEmpty() -> out %return.param: %Empty {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_11.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc14_11.2: init %Empty to %return.param = class_init () [concrete = constants.%Empty.val]
// CHECK:STDOUT:   %.loc14_12: init %Empty = converted %.loc14_11.1, %.loc14_11.2 [concrete = constants.%Empty.val]
// CHECK:STDOUT:   return %.loc14_12 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @FormActive() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.var: ref %const.45e = var_storage %x.var_patt
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %.loc21_44.1: %struct_type.n = struct_literal (%int_42) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc21_44.1: <bound method> = bound_method %int_42, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_44.2: <bound method> = bound_method %int_42, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc21_44.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc21_44.2: init %i32 = converted %int_42, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc21_44.3: ref %i32 = class_element_access %x.var, element0
// CHECK:STDOUT:   %.loc21_44.4: init %i32 to %.loc21_44.3 = in_place_init %.loc21_44.2 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc21_44.5: init %const.45e to %x.var = class_init (%.loc21_44.4)
// CHECK:STDOUT:   %.loc21_3: init %const.45e = converted %.loc21_44.1, %.loc21_44.5
// CHECK:STDOUT:   assign %x.var, %.loc21_3
// CHECK:STDOUT:   %.loc21_17: type = splice_block %const [concrete = constants.%const.45e] {
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Active.ref: type = name_ref Active, imports.%Active.decl [concrete = constants.%Active]
// CHECK:STDOUT:     %const: type = const_type %Active.ref [concrete = constants.%const.45e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %x: ref %const.45e = wrapper_binding x, %x.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.c26 = ref_binding_pattern x [concrete = constants.%x.patt]
// CHECK:STDOUT:     %x.var_patt: %pattern_type.c26 = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc21(%self.param: ref %Active) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc21(%self.param: ref %const.45e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_constant.carbon = $nested_constant
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Box: type = class_type @Box [concrete]
// CHECK:STDOUT:   %Tag: type = class_type @Tag [concrete]
// CHECK:STDOUT:   %Empty: type = class_type @Empty [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %struct_type.tag.slot.241: type = struct_type {.tag: %empty_struct_type, .slot: %empty_struct_type} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.tag.slot.241 = struct_value (%empty_struct, %empty_struct) [concrete]
// CHECK:STDOUT:   %Tag.val: %Tag = struct_value () [concrete]
// CHECK:STDOUT:   %Empty.val: %Empty = struct_value () [concrete]
// CHECK:STDOUT:   %Box.val: %Box = struct_value (%Tag.val, %Empty.val) [concrete]
// CHECK:STDOUT:   %.7a7: ref %Box = temporary invalid, %Box.val [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %.loc13_25.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc13_37.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc13_38.1: %struct_type.tag.slot.241 = struct_literal (%.loc13_25.1, %.loc13_37.1) [concrete = constants.%struct]
// CHECK:STDOUT:   %Box.ref: type = name_ref Box, %Box.decl [concrete = constants.%Box]
// CHECK:STDOUT:   %.loc13_38.2: ref %Box = temporary_storage
// CHECK:STDOUT:   %.loc13_38.3: ref %Tag = class_element_access %.loc13_38.2, element0
// CHECK:STDOUT:   %.loc13_25.2: init %Tag to %.loc13_38.3 = class_init () [concrete = constants.%Tag.val]
// CHECK:STDOUT:   %.loc13_38.4: init %Tag = converted %.loc13_25.1, %.loc13_25.2 [concrete = constants.%Tag.val]
// CHECK:STDOUT:   %.loc13_38.5: ref %Empty = class_element_access %.loc13_38.2, element1
// CHECK:STDOUT:   %.loc13_37.2: init %Empty to %.loc13_38.5 = class_init () [concrete = constants.%Empty.val]
// CHECK:STDOUT:   %.loc13_38.6: init %Empty = converted %.loc13_37.1, %.loc13_37.2 [concrete = constants.%Empty.val]
// CHECK:STDOUT:   %.loc13_38.7: init %Box to %.loc13_38.2 = class_init (%.loc13_38.4, %.loc13_38.6) [concrete = constants.%Box.val]
// CHECK:STDOUT:   %.loc13_40.1: init %Box = converted %.loc13_38.1, %.loc13_38.7 [concrete = constants.%Box.val]
// CHECK:STDOUT:   %.loc13_40.2: ref %Box = temporary %.loc13_38.2, %.loc13_40.1 [concrete = constants.%.7a7]
// CHECK:STDOUT:   %Folded: ref %Box = alias_binding Folded, %.loc13_40.2 [concrete = constants.%.7a7]
// CHECK:STDOUT: }
// CHECK:STDOUT:
