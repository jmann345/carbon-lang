// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/import.carbon

// An imported union keeps `is_union` and its `custom_layout_type`
// representation, so designated initialization, field access and copy work
// across the import.

// --- lib.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn Read(u: IntOrBytes) -> i32 { return u.word; }

// --- use.carbon
library "[[@TEST_NAME]]";

import library "lib";

//@dump-sem-ir-begin
fn Use() -> i32 {
  var v: IntOrBytes = {.word = 5};
  var w: IntOrBytes = v;
  w.bytes[0] = 1;
  return Read(w) + w.word;
}
//@dump-sem-ir-end

// --- copies_scalars.carbon
library "[[@TEST_NAME]]";

// Copying imports the impls of `Core.Copy` from the prelude into this file.
fn CopyBoth(n: i32, x: f64) -> f64 {
  var unused m: i32 = n;
  var y: f64 = x;
  return y;
}

class HasCopy {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

// --- import_after_copy.carbon
library "[[@TEST_NAME]]";

import library "copies_scalars";

// The prelude's impls in the library above are not the program's own.
union Scalars {
  var word: i32;
  var real: f64;
}

// --- fail_import_copy_impl.carbon
library "[[@TEST_NAME]]";

import library "copies_scalars";

union Copied {
  // CHECK:STDERR:        ╭─┤ fail_import_copy_impl.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var has_copy: HasCopy;
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `has_copy` has type `HasCopy`, which is not
  // CHECK:STDERR:        ·          ┃        trivially copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var has_copy: HasCopy;
}


// --- generic_class.carbon
library "[[@TEST_NAME]]";

class Box(T: type) { var t: T; }

// --- impls_for_specifics.carbon
library "[[@TEST_NAME]]";

import library "generic_class";

class File { var n: i32; }
impl Box(File) as Core.DestroyImpl { fn Op(ref self); }

class Page { var n: i32; }
impl Box(Page) as Core.Copy { fn Op(self) -> Self; }

// --- import_impls_for_specifics.carbon
library "[[@TEST_NAME]]";

import library "generic_class";
import library "impls_for_specifics";

// The impls are for other specifics of the class.
union HasBox {
  var box: Box(i32);
  var word: i32;
}

// --- fail_fields_with_impls.carbon
library "[[@TEST_NAME]]";

import library "generic_class";
import library "impls_for_specifics";

union HasFile {
  // CHECK:STDERR:        ╭─┤ fail_fields_with_impls.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var box: Box(File);
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `box` has type `Box(File)`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var box: Box(File);
  var word: i32;
}

union HasPage {
  // CHECK:STDERR:        ╭─┤ fail_fields_with_impls.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   var box: Box(Page);
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `box` has type `Box(Page)`, which is not trivially
  // CHECK:STDERR:        ·          ┃        copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var box: Box(Page);
  var word: i32;
}

// --- fail_destroy_impl_after_union.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }

// The union never destroys its fields, so they must not need it.
union HasC {
  // CHECK:STDERR:        ╭─┤ fail_destroy_impl_after_union.carbon:[[@LINE+19]]:7
  // CHECK:STDERR: ->     │   var c: C;
  // CHECK:STDERR:        ·       ┳━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: found `impl` that would change the result of an earlier use of
  // CHECK:STDERR:        ·          ┃        `C as DestroyImpl`
  // CHECK:STDERR:        ·          ┃        [PoisonedImplLookupConcreteResult]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ impl C as Core.DestroyImpl { fn Op(ref self); }
  // CHECK:STDERR:        · ──────────────┬─────────────
  // CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
  // CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
  // CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
  // CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
  // CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var c: C;
  var word: i32;
}

impl C as Core.DestroyImpl { fn Op(ref self); }

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N.fe9: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N.fe9) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %IntOrBytes: type = class_type @IntOrBytes [concrete]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %int_8: Core.IntLiteral = int_value 8 [concrete]
// CHECK:STDOUT:   %i8: type = class_type @Int, @Int(%int_8) [concrete]
// CHECK:STDOUT:   %i8.builtin: type = int_type signed, %int_8 [concrete]
// CHECK:STDOUT:   %Array.8d9: type = class_type @Array, @Array(%i8, %int_4) [concrete]
// CHECK:STDOUT:   %.f8f: type = custom_layout_type {size=4, align=4, .word@0: %i32, .bytes@0: %Array.8d9} [concrete]
// CHECK:STDOUT:   %pattern_type.970: type = pattern_type %IntOrBytes [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.970 = ref_binding_pattern v [concrete]
// CHECK:STDOUT:   %v.var_patt: %pattern_type.970 = var_pattern %v.patt [concrete]
// CHECK:STDOUT:   %int_5.64b: Core.IntLiteral = int_value 5 [concrete]
// CHECK:STDOUT:   %struct_type.word: type = struct_type {.word: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.word = struct_value (%int_5.64b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.972: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.972) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet.972 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.fad: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.bc2: <bound method> = bound_method %int_5.64b, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.970 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.970 = var_pattern %w.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.7ed: %Copy.type = facet_value %IntOrBytes, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.5aa: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.7ed) [concrete]
// CHECK:STDOUT:   %.2e3: type = fn_type_with_self_type %Copy.WithSelf.Op.type.5aa, %Copy.facet.7ed [concrete]
// CHECK:STDOUT:   %IntOrBytes.elem.5fa: type = unbound_element_type %IntOrBytes, %Array.8d9 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.98c: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2af437.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.4e4: %ImplicitAs.type.2af437.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a4efda.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.3a8(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.925b72.1: %Int.as.AssignWith.impl.Op.type.a4efda.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a4efda.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.3a8(%N.fe9, %U.4e4) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.925b72.2: %Int.as.AssignWith.impl.Op.type.a4efda.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.cef: type = facet_type <@ImplicitAs, @ImplicitAs(%i8)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c96: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.dbc: %ImplicitAs.type.cef = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c96) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.83f: <witness> = impl_witness imports.%AssignWith.impl_witness_table.728, @Int.as.AssignWith.impl.3a8(%int_8, %ImplicitAs.facet.dbc) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.40c: %AssignWith.type.98c = facet_value %i8, (%AssignWith.impl_witness.83f) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.1f1: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.40c) [concrete]
// CHECK:STDOUT:   %.412: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.1f1, %AssignWith.facet.40c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.3b4607.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.3a8(%int_8, %ImplicitAs.facet.dbc) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.d68651.1: %Int.as.AssignWith.impl.Op.type.3b4607.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.3b4607.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.3a8(%int_8, %ImplicitAs.facet.dbc) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.d68651.2: %Int.as.AssignWith.impl.Op.type.3b4607.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.a58ede.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.d68651.2, @Int.as.AssignWith.impl.Op.2(%int_8, %ImplicitAs.facet.dbc) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.a58ede.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.d68651.1, @Int.as.AssignWith.impl.Op.3(%int_8, %ImplicitAs.facet.dbc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.047: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i8, %ImplicitAs.facet.dbc) [concrete]
// CHECK:STDOUT:   %.45e: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.047, %ImplicitAs.facet.dbc [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.a97: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.982: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.a97 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.bbe: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.982 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.33c: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.982, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_8) [concrete]
// CHECK:STDOUT:   %bound_method.cbe: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.33c [concrete]
// CHECK:STDOUT:   %int_1.2eb: %i8 = int_value 1 [concrete]
// CHECK:STDOUT:   %Read.type: type = fn_type @Read [concrete]
// CHECK:STDOUT:   %Read: %Read.type = struct_value () [concrete]
// CHECK:STDOUT:   %IntOrBytes.elem.589: type = unbound_element_type %IntOrBytes, %i32 [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N.fe9) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.IntOrBytes: type = import_ref Main//lib, IntOrBytes, loaded [concrete = constants.%IntOrBytes]
// CHECK:STDOUT:   %Main.Read: %Read.type = import_ref Main//lib, Read, loaded [concrete = constants.%Read]
// CHECK:STDOUT:   %Main.import_ref.c92: %IntOrBytes.elem.589 = import_ref Main//lib, loc4_11, loaded [concrete = %field_decl.5f3]
// CHECK:STDOUT:   %Main.import_ref.b637: %IntOrBytes.elem.5fa = import_ref Main//lib, loc5_12, loaded [concrete = %field_decl.3b5]
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Main.import_ref.497 = import_ref Main//lib, loc5_25, unloaded
// CHECK:STDOUT:   %field_decl.3b5: %IntOrBytes.elem.5fa = field_decl bytes, element1, %Main.import_ref.497 [concrete] in {}
// CHECK:STDOUT:   %Core.import_ref.361: @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.a4efda.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.925b72.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.728 = impl_witness_table (%Core.import_ref.361), @Int.as.AssignWith.impl.3a8 [concrete]
// CHECK:STDOUT:   %Core.Op.691: @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.a4efda.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.3a8.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.925b72.2)]
// CHECK:STDOUT:   %Main.import_ref.736 = import_ref Main//lib, loc4_13, unloaded
// CHECK:STDOUT:   %field_decl.5f3: %IntOrBytes.elem.589 = field_decl word, element0, %Main.import_ref.736 [concrete] in {}
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.var: ref %IntOrBytes = var_storage %v.var_patt
// CHECK:STDOUT:   %int_5: Core.IntLiteral = int_value 5 [concrete = constants.%int_5.64b]
// CHECK:STDOUT:   %.loc7_33.1: %struct_type.word = struct_literal (%int_5) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc7: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc7_33.1: <bound method> = bound_method %int_5, %impl.elem0.loc7 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.fad]
// CHECK:STDOUT:   %specific_fn.loc7: <specific function> = specific_function %impl.elem0.loc7, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc7_33.2: <bound method> = bound_method %int_5, %specific_fn.loc7 [concrete = constants.%bound_method.bc2]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7: init %i32 = call %bound_method.loc7_33.2(%int_5) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.2: init %i32 = converted %int_5, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.3: ref %i32 = class_element_access %v.var, element0
// CHECK:STDOUT:   %.loc7_33.4: init %i32 to %.loc7_33.3 = in_place_init %.loc7_33.2 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %.loc7_33.5: init %IntOrBytes to %v.var = class_init (%.loc7_33.4)
// CHECK:STDOUT:   %.loc7_3: init %IntOrBytes = converted %.loc7_33.1, %.loc7_33.5
// CHECK:STDOUT:   assign %v.var, %.loc7_3
// CHECK:STDOUT:   %IntOrBytes.ref.loc7: type = name_ref IntOrBytes, imports.%Main.IntOrBytes [concrete = constants.%IntOrBytes]
// CHECK:STDOUT:   %v: ref %IntOrBytes = wrapper_binding v, %v.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.970 = ref_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %v.var_patt: %pattern_type.970 = var_pattern %v.patt [concrete = constants.%v.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %w.var: ref %IntOrBytes = var_storage %w.var_patt
// CHECK:STDOUT:   %v.ref: ref %IntOrBytes = name_ref v, %v
// CHECK:STDOUT:   %.loc8_23: %IntOrBytes = acquire_value %v.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc8: %.2e3 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc8: <bound method> = bound_method %.loc8_23, %impl.elem0.loc8
// CHECK:STDOUT:   %.loc8_3: ref %IntOrBytes = splice_block %w.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %IntOrBytes to %.loc8_3 = call %bound_method.loc8(%.loc8_23)
// CHECK:STDOUT:   assign %w.var, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   %IntOrBytes.ref.loc8: type = name_ref IntOrBytes, imports.%Main.IntOrBytes [concrete = constants.%IntOrBytes]
// CHECK:STDOUT:   %w: ref %IntOrBytes = wrapper_binding w, %w.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.970 = ref_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %w.var_patt: %pattern_type.970 = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %w.ref.loc9: ref %IntOrBytes = name_ref w, %w
// CHECK:STDOUT:   %bytes.ref: %IntOrBytes.elem.5fa = name_ref bytes, imports.%Main.import_ref.b637 [concrete = imports.%field_decl.3b5]
// CHECK:STDOUT:   %.loc9_4: ref %Array.8d9 = class_element_access %w.ref.loc9, element1
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc9_11: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:   %bound_method.loc9_11.1: <bound method> = bound_method %int_0, %impl.elem0.loc9_11 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.ef6]
// CHECK:STDOUT:   %specific_fn.loc9_11: <specific function> = specific_function %impl.elem0.loc9_11, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d1]
// CHECK:STDOUT:   %bound_method.loc9_11.2: <bound method> = bound_method %int_0, %specific_fn.loc9_11 [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11: init %i32 = call %bound_method.loc9_11.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9_11.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_11 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9_11.2: %i32 = converted %int_0, %.loc9_11.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9_12: ref %i8 = array_index %.loc9_4, %.loc9_11.2
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc9_14: %.412 = impl_witness_access constants.%AssignWith.impl_witness.83f, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.d68651.2]
// CHECK:STDOUT:   %bound_method.loc9_14.1: <bound method> = bound_method %.loc9_12, %impl.elem0.loc9_14
// CHECK:STDOUT:   %specific_fn.loc9_14: <specific function> = specific_function %impl.elem0.loc9_14, @Int.as.AssignWith.impl.Op.2(constants.%int_8, constants.%ImplicitAs.facet.dbc) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.a58ede.1]
// CHECK:STDOUT:   %bound_method.loc9_14.2: <bound method> = bound_method %.loc9_12, %specific_fn.loc9_14
// CHECK:STDOUT:   %.loc9_14: %Int.as.AssignWith.impl.Op.type.3b4607.1 = specific_constant imports.%Core.Op.691, @Int.as.AssignWith.impl.3a8(constants.%int_8, constants.%ImplicitAs.facet.dbc) [concrete = constants.%Int.as.AssignWith.impl.Op.d68651.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AssignWith.impl.Op.type.3b4607.1 = name_ref Op, %.loc9_14 [concrete = constants.%Int.as.AssignWith.impl.Op.d68651.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %.loc9_12, %Op.ref
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(constants.%int_8, constants.%ImplicitAs.facet.dbc) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.a58ede.2]
// CHECK:STDOUT:   %bound_method.loc9_14.3: <bound method> = bound_method %.loc9_12, %Int.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc9_16: %.45e = impl_witness_access constants.%ImplicitAs.impl_witness.c96, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.982]
// CHECK:STDOUT:   %bound_method.loc9_16.1: <bound method> = bound_method %int_1, %impl.elem0.loc9_16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.bbe]
// CHECK:STDOUT:   %specific_fn.loc9_16: <specific function> = specific_function %impl.elem0.loc9_16, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.33c]
// CHECK:STDOUT:   %bound_method.loc9_16.2: <bound method> = bound_method %int_1, %specific_fn.loc9_16 [concrete = constants.%bound_method.cbe]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_16: init %i8 = call %bound_method.loc9_16.2(%int_1) [concrete = constants.%int_1.2eb]
// CHECK:STDOUT:   %.loc9_16.1: %i8 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9_16 [concrete = constants.%int_1.2eb]
// CHECK:STDOUT:   %.loc9_16.2: %i8 = converted %int_1, %.loc9_16.1 [concrete = constants.%int_1.2eb]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc9_14.3(%.loc9_12, %.loc9_16.2)
// CHECK:STDOUT:   %Read.ref: %Read.type = name_ref Read, imports.%Main.Read [concrete = constants.%Read]
// CHECK:STDOUT:   %w.ref.loc10_15: ref %IntOrBytes = name_ref w, %w
// CHECK:STDOUT:   %.loc10_15: %IntOrBytes = acquire_value %w.ref.loc10_15
// CHECK:STDOUT:   %Read.call: init %i32 = call %Read.ref(%.loc10_15)
// CHECK:STDOUT:   %w.ref.loc10_20: ref %IntOrBytes = name_ref w, %w
// CHECK:STDOUT:   %word.ref: %IntOrBytes.elem.589 = name_ref word, imports.%Main.import_ref.c92 [concrete = imports.%field_decl.5f3]
// CHECK:STDOUT:   %.loc10_21.1: ref %i32 = class_element_access %w.ref.loc10_20, element0
// CHECK:STDOUT:   %impl.elem1: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc10_18.1: <bound method> = bound_method %Read.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc10: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc10_18.2: <bound method> = bound_method %Read.call, %specific_fn.loc10
// CHECK:STDOUT:   %.loc10_16.1: %i32 = value_of_initializer %Read.call
// CHECK:STDOUT:   %.loc10_16.2: %i32 = converted %Read.call, %.loc10_16.1
// CHECK:STDOUT:   %.loc10_21.2: %i32 = acquire_value %.loc10_21.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc10_18.2(%.loc10_16.2, %.loc10_21.2)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.3(%self.param: ref %i8.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.4(%self.param: ref %i8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.5(%self.param: ref %Array.8d9) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.6(%self.param: ref %.f8f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.7(%self.param: ref %IntOrBytes) = "no_op";
// CHECK:STDOUT:

// --- fail_copy_impl_after_union.carbon
library "[[@TEST_NAME]]";

class C { var n: i32; }

union HasC {
  var c: C;
  var word: i32;
}

impl C as Core.Copy { fn Op(self) -> Self; }

// --- fail_blanket_copy_impl.carbon
library "[[@TEST_NAME]]";

interface Copied {}
class C { var n: i32; }
impl C as Copied {}
impl forall [T: Copied] T as Core.Copy { fn Op(self) -> Self; }

union HasC {
  var c: C;
  var word: i32;
}

// --- fail_todo_copy_impl_requires_later_impl.carbon
library "[[@TEST_NAME]]";

interface Copied {}
class C { var n: i32; }
class Box(T: type) { var p: T*; }
impl forall [T: Copied] Box(T) as Core.Copy { fn Op(self) -> Self; }

union HasBox {
  var box: Box(C);
  var word: i32;
}

impl C as Copied {}

// --- fail_todo_copy_impl_requires_later_class.carbon
library "[[@TEST_NAME]]";

class C;
class Box(T: type) { var p: T*; }
impl forall [T: Core.Destroy] Box(T) as Core.Copy { fn Op(self) -> Self; }

union HasBox {
  var box: Box(C);
  var word: i32;
}

class C { var n: i32; }
