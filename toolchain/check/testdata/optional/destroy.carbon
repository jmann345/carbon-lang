// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/optional/destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/optional/destroy.carbon

// Fork (OP-2, fork/optional2/plan.md §4, W-170): a `Core.Optional(T)` owns the
// value it holds (fork design F-015). The default storage declares a `Destroy`
// that destroys the value when there is one, and the `Optional` adapter is
// destroyed as its storage (fork design F-016); the pointer niche declares
// none, so `Core.Optional(T*)` stays trivially destructible and a union may
// hold one. Only `Core.Optional(T*)` may be declared without an initializer.

// --- concrete.carbon

library "[[@TEST_NAME]]";

class Tracked {
  impl as Core.Copy {
    fn Op(unused self) -> Self { return {}; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

//@dump-sem-ir-begin
fn Hold(t: Tracked) {
  var unused o: Core.Optional(Tracked) = Core.Optional(Tracked).Some(t);
}
//@dump-sem-ir-end

// --- pointer.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn HoldPointer(p: i32*) {
  var unused o: Core.Optional(i32*) = Core.Optional(i32*).Some(p);
}
//@dump-sem-ir-end

// --- generic.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn HoldGeneric[T: Core.Copy & Core.Destroy](a: T) -> bool {
  let o: Core.Optional(T) = Core.Optional(T).Some(a);
  return o.HasValue();
}
//@dump-sem-ir-end

// --- fail_todo_incomplete_self_signature.carbon
library "[[@TEST_NAME]]";

// Item 10 (FO-1, D-FO1-1): a class with its own `Copy` and `Destroy` impls
// names `Core.Optional(Self)` in a method's signature inside its definition.
// Forming `Core.Optional(S)` looks up `DefaultOptionalStorage(S)`'s `Destroy`
// while `S` is incomplete; the class's own `Destroy` impl answered that lookup
// without completing `S` until UA-3 (W-401; fork/upstream/ua3-plan.md
// D-UA3-13, R-5): since upstream 05a7ecbd3 `Core.Destroy` is `SubobjectDestroy
// & DestroyImpl`, the declared `DestroyImpl` answers its half only and the
// `SubobjectDestroy` half is a synthesized witness that needs the complete
// class. The out-of-line form `fn Next(s: S) -> Core.Optional(S)` after the
// class checks.
class S {
  impl as Core.Copy {
    fn Op(unused self) -> Self { return {}; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
  // CHECK:STDERR:        ╭─┤ fail_todo_incomplete_self_signature.carbon:[[@LINE+14]]:20
  // CHECK:STDERR: ->     │   fn Next(self) -> Core.Optional(Self);
  // CHECK:STDERR:        ·                    ┳━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: cannot convert type `Self` into type implementing
  // CHECK:STDERR:        ·                       ┃        `Core.OptionalStorage`
  // CHECK:STDERR:        ·                       ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/optional.carbon
  // CHECK:STDERR:        │ class Optional(T: OptionalStorage) {
  // CHECK:STDERR:        ·                ─────────┬────────
  // CHECK:STDERR:        ·                         ╰──┤ initializing generic parameter `T` declared here
  // CHECK:STDERR:        ·                            │ [InitializingGenericParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Next(self) -> Core.Optional(Self);
}

// --- union_pointer_field.carbon

library "[[@TEST_NAME]]";

union U {
  var o: Core.Optional(i32*);
  var n: i32;
}

// --- fail_union_value_field.carbon

library "[[@TEST_NAME]]";

// `Core.Optional(i32)`'s storage has a destructor of its own, so it has no
// trivial destruction (docs/design/values.md, "Trivial destruction"), and
// neither has the `Optional` adapter of it: it is not a union field type
// (docs/design/unions.md).
union V {
  // CHECK:STDERR:        ╭─┤ fail_union_value_field.carbon:[[@LINE+9]]:7
  // CHECK:STDERR: ->     │   var o: Core.Optional(i32);
  // CHECK:STDERR:        ·       ┳━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: union field `o` has type
  // CHECK:STDERR:        ·          ┃        `Core.Optional(i32 as Core.OptionalStorage)`, which is not
  // CHECK:STDERR:        ·          ┃        trivially copyable and destructible
  // CHECK:STDERR:        ·          ┃        [UnionFieldNotTriviallyCopyable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var o: Core.Optional(i32);
  var n: i32;
}

// --- unformed_pointer.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn DeclarePointer() {
  var unused o: Core.Optional(i32*);
}
//@dump-sem-ir-end

// --- fail_unformed_value.carbon

library "[[@TEST_NAME]]";

// Only `Core.Optional(T*)` is `UnformedInit`: the default storage's `Destroy`
// reads `has_value`, which an unformed Optional would leave uninitialized, so a
// non-pointer Optional needs an initializer, as a `Core.Buf` does.
fn DeclareValue() {
  // CHECK:STDERR:        ╭─┤ fail_unformed_value.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused o: Core.Optional(i32);
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `Core.Optional(i32 as Core.OptionalStorage)`
  // CHECK:STDERR:        ·      ┃        into type implementing `Core.DefaultOrUnformed`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused o: Core.Optional(i32);
}

// CHECK:STDOUT: --- concrete.carbon = $concrete
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Tracked: type = class_type @Tracked [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.cea: <witness> = impl_witness @Tracked.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.47e: type = pattern_type %Tracked [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d79: <witness> = impl_witness @Tracked.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %t.param_patt.d03: %pattern_type.47e = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.360: %pattern_type.47e = wrapper_binding_pattern t, %t.param_patt.d03 [concrete]
// CHECK:STDOUT:   %Hold.type: type = fn_type @Hold [concrete]
// CHECK:STDOUT:   %Hold: %Hold.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.ce0: type = fn_type @Optional.Some, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Some.1a9: %Optional.Some.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.6f0: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.type.695: type = fn_type @T.as_type.as.OptionalStorage.impl.Some, @T.as_type.as.OptionalStorage.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.OptionalStorage.impl.Some.39d: %T.as_type.as.OptionalStorage.impl.Some.type.695 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.c3c: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.103: <witness> = lookup_impl_witness %DefaultOptionalStorage.6f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.667: %Destroy.type = facet_value %DefaultOptionalStorage.6f0, (%DestroyImpl.lookup_impl_witness.103, %SubobjectDestroy.lookup_impl_witness.c3c) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_38.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %Tracked, (%Copy.impl_witness.cea, %DestroyImpl.impl_witness.d79, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.21c: type = class_type @DefaultOptionalStorage, @DefaultOptionalStorage(%facet_value) [concrete]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f: type = fn_type @DefaultOptionalStorage.as.DestroyImpl.impl.Op, @DefaultOptionalStorage.as.DestroyImpl.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2: %DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f = struct_value () [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.917: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.533, @DefaultOptionalStorage.as.DestroyImpl.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.ee9: %Destroy.type = facet_value %DefaultOptionalStorage.21c, (%DestroyImpl.impl_witness.917, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.399: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.f67, @T.as_type.as.OptionalStorage.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %Tracked, (%OptionalStorage.impl_witness.399) [concrete]
// CHECK:STDOUT:   %Optional.f37: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Some.type.9d8: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Some.39c: %Optional.Some.type.9d8 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.627: type = pattern_type %Optional.f37 [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.627 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.627 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.39c, @Optional.Some(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc15_3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c97: %SubobjectDestroy.type = facet_value %Optional.f37, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.567: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c97) [concrete]
// CHECK:STDOUT:   %Destroy.facet.55b: %Destroy.type = facet_value %Optional.f37, (%DestroyImpl.impl_witness.567, %custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.d9a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%Destroy.facet (constants.%Destroy.facet.667)]
// CHECK:STDOUT:   %Core.import_ref.75e = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.804: @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some.type (%T.as_type.as.OptionalStorage.impl.Some.type.695) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.OptionalStorage.impl.%T.as_type.as.OptionalStorage.impl.Some (constants.%T.as_type.as.OptionalStorage.impl.Some.39d)]
// CHECK:STDOUT:   %Core.import_ref.8d4 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.a8a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.1cf = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.f67 = impl_witness_table (%Core.import_ref.d9a, %Core.import_ref.75e, %Core.import_ref.804, %Core.import_ref.8d4, %Core.import_ref.a8a, %Core.import_ref.1cf), @T.as_type.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29d: @Optional.%Optional.Some.type (%Optional.Some.type.ce0) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.1a9)]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.import_ref.cb3: @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type (%DefaultOptionalStorage.as.DestroyImpl.impl.Op.type.d2f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOptionalStorage.as.DestroyImpl.impl.%DefaultOptionalStorage.as.DestroyImpl.impl.Op (constants.%DefaultOptionalStorage.as.DestroyImpl.impl.Op.bc2)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.533 = impl_witness_table (%Core.import_ref.cb3), @DefaultOptionalStorage.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Hold.decl: %Hold.type = fn_decl @Hold [concrete = constants.%Hold] {
// CHECK:STDOUT:     %t.param_patt: %pattern_type.47e = value_param_pattern [concrete = constants.%t.param_patt.d03]
// CHECK:STDOUT:     %t.patt: %pattern_type.47e = wrapper_binding_pattern t, %t.param_patt [concrete = constants.%t.patt.360]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %t.param: %Tracked = value_param call_param0
// CHECK:STDOUT:     %Tracked.ref.loc14: type = name_ref Tracked, file.%Tracked.decl [concrete = constants.%Tracked]
// CHECK:STDOUT:     %t: %Tracked = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Hold(%t.param: %Tracked) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.var: ref %Optional.f37 = var_storage %o.var_patt
// CHECK:STDOUT:   %Core.ref.loc15_42: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc15_46: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Tracked.ref.loc15_56: type = name_ref Tracked, file.%Tracked.decl [concrete = constants.%Tracked]
// CHECK:STDOUT:   %OptionalStorage.facet.loc15_63: %OptionalStorage.type = facet_value %Tracked.ref.loc15_56, (constants.%OptionalStorage.impl_witness.399) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc15_63: %OptionalStorage.type = converted %Tracked.ref.loc15_56, %OptionalStorage.facet.loc15_63 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional.loc15_63: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.f37]
// CHECK:STDOUT:   %.loc15_64: %Optional.Some.type.9d8 = specific_constant imports.%Core.import_ref.29d, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Some.39c]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.9d8 = name_ref Some, %.loc15_64 [concrete = constants.%Optional.Some.39c]
// CHECK:STDOUT:   %t.ref: %Tracked = name_ref t, %t
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc15_3.1: ref %Optional.f37 = splice_block %o.var {}
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.f37 to %.loc15_3.1 = call %Optional.Some.specific_fn(%t.ref)
// CHECK:STDOUT:   assign %o.var, %Optional.Some.call
// CHECK:STDOUT:   %.loc15_38.1: type = splice_block %Optional.loc15_38 [concrete = constants.%Optional.f37] {
// CHECK:STDOUT:     %Core.ref.loc15_17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc15_21: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %Tracked.ref.loc15_31: type = name_ref Tracked, file.%Tracked.decl [concrete = constants.%Tracked]
// CHECK:STDOUT:     %OptionalStorage.facet.loc15_38: %OptionalStorage.type = facet_value %Tracked.ref.loc15_31, (constants.%OptionalStorage.impl_witness.399) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:     %.loc15_38.2: %OptionalStorage.type = converted %Tracked.ref.loc15_31, %OptionalStorage.facet.loc15_38 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:     %Optional.loc15_38: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.f37]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o: ref %Optional.f37 = wrapper_binding o, %o.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.627 = ref_binding_pattern o [concrete = constants.%o.patt]
// CHECK:STDOUT:     %o.var_patt: %pattern_type.627 = var_pattern %o.patt [concrete = constants.%o.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%Optional.f37, (constants.%DestroyImpl.impl_witness.567, constants.%custom_witness.d60edf.8) [concrete = constants.%Destroy.facet.55b]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%Optional.f37, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.55b]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%Optional.f37, (constants.%DestroyImpl.impl_witness.567, constants.%custom_witness.d60edf.8) [concrete = constants.%Destroy.facet.55b]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%Optional.f37, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.55b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%o.var)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_38.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_38.2(%self.param: ref %Tracked) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_3(%self.param: ref %Optional.f37) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc15_3.1: ref %DefaultOptionalStorage.21c = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc15_3.1: %Destroy.type = facet_value constants.%DefaultOptionalStorage.21c, (constants.%DestroyImpl.impl_witness.917, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.ee9]
// CHECK:STDOUT:   %.loc15_3.2: %Destroy.type = converted constants.%DefaultOptionalStorage.21c, %Destroy.facet.loc15_3.1 [concrete = constants.%Destroy.facet.ee9]
// CHECK:STDOUT:   %Destroy.facet.loc15_3.2: %Destroy.type = facet_value constants.%DefaultOptionalStorage.21c, (constants.%DestroyImpl.impl_witness.917, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.ee9]
// CHECK:STDOUT:   %.loc15_3.3: %Destroy.type = converted constants.%DefaultOptionalStorage.21c, %Destroy.facet.loc15_3.2 [concrete = constants.%Destroy.facet.ee9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc15_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer.carbon = $pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %HoldPointer.type: type = fn_type @HoldPointer [concrete]
// CHECK:STDOUT:   %HoldPointer: %HoldPointer.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.ce0: type = fn_type @Optional.Some, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Some.1a9: %Optional.Some.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.0ec: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.28a: %ptr.as.OptionalStorage.impl.Some.type.0ec = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cde: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.cde) [concrete]
// CHECK:STDOUT:   %Optional.ceb: type = class_type @Optional, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Some.type.593: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT:   %Optional.Some.5d2: %Optional.Some.type.593 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Optional.ceb [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.6e5 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.6e5 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.5d2, @Optional.Some(%OptionalStorage.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e84 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.b2b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.0ec) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.28a)]
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e84, %Core.import_ref.b2b, %Core.import_ref.f17, %Core.import_ref.85d, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.29d: @Optional.%Optional.Some.type (%Optional.Some.type.ce0) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.1a9)]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %HoldPointer.decl: %HoldPointer.type = fn_decl @HoldPointer [concrete = constants.%HoldPointer] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.7dc = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %ptr.a17 = value_param call_param0
// CHECK:STDOUT:     %.loc5: type = splice_block %ptr.loc5 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc5: type = ptr_type %i32.loc5 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.a17 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @HoldPointer(%p.param: %ptr.a17) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.var: ref %Optional.ceb = var_storage %o.var_patt
// CHECK:STDOUT:   %Core.ref.loc6_39: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %Optional.ref.loc6_43: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc6_53: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %ptr.loc6_56: type = ptr_type %i32.loc6_53 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:   %OptionalStorage.facet.loc6_57: %OptionalStorage.type = facet_value %ptr.loc6_56, (constants.%OptionalStorage.impl_witness.cde) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %.loc6_57: %OptionalStorage.type = converted %ptr.loc6_56, %OptionalStorage.facet.loc6_57 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:   %Optional.loc6_57: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:   %.loc6_58: %Optional.Some.type.593 = specific_constant imports.%Core.import_ref.29d, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Some.5d2]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.593 = name_ref Some, %.loc6_58 [concrete = constants.%Optional.Some.5d2]
// CHECK:STDOUT:   %p.ref: %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.ceb = call %Optional.Some.specific_fn(%p.ref)
// CHECK:STDOUT:   assign %o.var, %Optional.Some.call
// CHECK:STDOUT:   %.loc6_35.1: type = splice_block %Optional.loc6_35 [concrete = constants.%Optional.ceb] {
// CHECK:STDOUT:     %Core.ref.loc6_17: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc6_21: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc6_31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr.loc6_34: type = ptr_type %i32.loc6_31 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %OptionalStorage.facet.loc6_35: %OptionalStorage.type = facet_value %ptr.loc6_34, (constants.%OptionalStorage.impl_witness.cde) [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:     %.loc6_35.2: %OptionalStorage.type = converted %ptr.loc6_34, %OptionalStorage.facet.loc6_35 [concrete = constants.%OptionalStorage.facet]
// CHECK:STDOUT:     %Optional.loc6_35: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o: ref %Optional.ceb = wrapper_binding o, %o.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.6e5 = ref_binding_pattern o [concrete = constants.%o.patt]
// CHECK:STDOUT:     %o.var_patt: %pattern_type.6e5 = var_pattern %o.patt [concrete = constants.%o.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6(%self.param: ref %Optional.ceb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.fd4: type = pattern_type %facet_type.130 [concrete]
// CHECK:STDOUT:   %T.patt.f2b: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.69f: type = facet_access_type %T.745 [symbolic]
// CHECK:STDOUT:   %pattern_type.47b: type = pattern_type %T.as_type.69f [symbolic]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.47b = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt: %pattern_type.47b = wrapper_binding_pattern a, %a.param_patt [symbolic]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %HoldGeneric.type: type = fn_type @HoldGeneric [concrete]
// CHECK:STDOUT:   %HoldGeneric: %HoldGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.dc8: <witness> = require_complete_type %T.as_type.69f [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %T.b64: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.4b0: type = fn_type @Optional.HasValue, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.05f: %Optional.HasValue.type.4b0 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.ce0: type = fn_type @Optional.Some, @Optional(%T.b64) [symbolic]
// CHECK:STDOUT:   %Optional.Some.1a9: %Optional.Some.type.ce0 = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness.6aa: <witness> = lookup_impl_witness %T.745, @OptionalStorage [symbolic]
// CHECK:STDOUT:   %OptionalStorage.facet: %OptionalStorage.type = facet_value %T.as_type.69f, (%OptionalStorage.lookup_impl_witness.6aa) [symbolic]
// CHECK:STDOUT:   %Optional.e99: type = class_type @Optional, @Optional(%OptionalStorage.facet) [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.8a4: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet) [symbolic]
// CHECK:STDOUT:   %Optional.Some.64b: %Optional.Some.type.8a4 = struct_value () [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.type.5ca: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.91e: %Optional.HasValue.type.5ca = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.fd5: <witness> = require_complete_type %Optional.e99 [symbolic]
// CHECK:STDOUT:   %pattern_type.015: type = pattern_type %Optional.e99 [symbolic]
// CHECK:STDOUT:   %o.patt: %pattern_type.015 = value_binding_pattern o [symbolic]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.64b, @Optional.Some(%OptionalStorage.facet) [symbolic]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.3b0: <specific function> = specific_function %Optional.HasValue.91e, @Optional.HasValue(%OptionalStorage.facet) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.b7c: <witness> = lookup_impl_witness %Optional.e99, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.030: <witness> = lookup_impl_witness %Optional.e99, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.6f3: %Destroy.type = facet_value %Optional.e99, (%DestroyImpl.lookup_impl_witness.b7c, %SubobjectDestroy.lookup_impl_witness.030) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy.e5d
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy.e5d: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.29d: @Optional.%Optional.Some.type (%Optional.Some.type.ce0) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.1a9)]
// CHECK:STDOUT:   %Core.import_ref.8ca: @Optional.%Optional.HasValue.type (%Optional.HasValue.type.4b0) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.%Optional.HasValue (constants.%Optional.HasValue.05f)]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %HoldGeneric.decl: %HoldGeneric.type = fn_decl @HoldGeneric [concrete = constants.%HoldGeneric] {
// CHECK:STDOUT:     %T.patt.loc5_17.1: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_17.2 (constants.%T.patt.f2b)]
// CHECK:STDOUT:     %a.param_patt.loc5_46.1: @HoldGeneric.%pattern_type.loc5 (%pattern_type.47b) = value_param_pattern [symbolic = %a.param_patt.loc5_46.2 (constants.%a.param_patt)]
// CHECK:STDOUT:     %a.patt.loc5_46.1: @HoldGeneric.%pattern_type.loc5 (%pattern_type.47b) = wrapper_binding_pattern a, %a.param_patt.loc5_46.1 [symbolic = %a.patt.loc5_46.2 (constants.%a.patt)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_54.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_54.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_54.2: Core.Form = init_form %.loc5_54.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %.loc5_29.1: type = splice_block %.loc5_29.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc5_19: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy.e5d [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc5_31: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc5(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc5_29.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc5_29.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc5_29.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_17.2: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc5_17.1 (constants.%T.745)]
// CHECK:STDOUT:     %a.param: @HoldGeneric.%T.as_type.loc5_48.1 (%T.as_type.69f) = value_param call_param0
// CHECK:STDOUT:     %.loc5_48.1: type = splice_block %.loc5_48.2 [symbolic = %T.as_type.loc5_48.1 (constants.%T.as_type.69f)] {
// CHECK:STDOUT:       %T.ref.loc5: %facet_type.130 = name_ref T, %T.loc5_17.2 [symbolic = %T.loc5_17.1 (constants.%T.745)]
// CHECK:STDOUT:       %T.as_type.loc5_48.2: type = facet_access_type %T.ref.loc5 [symbolic = %T.as_type.loc5_48.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:       %.loc5_48.2: type = converted %T.ref.loc5, %T.as_type.loc5_48.2 [symbolic = %T.as_type.loc5_48.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @HoldGeneric.%T.as_type.loc5_48.1 (%T.as_type.69f) = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @HoldGeneric(%T.loc5_17.2: %facet_type.130) {
// CHECK:STDOUT:   %T.patt.loc5_17.2: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_17.2 (constants.%T.patt.f2b)]
// CHECK:STDOUT:   %T.loc5_17.1: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc5_17.1 (constants.%T.745)]
// CHECK:STDOUT:   %T.as_type.loc5_48.1: type = facet_access_type %T.loc5_17.1 [symbolic = %T.as_type.loc5_48.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:   %pattern_type.loc5: type = pattern_type %T.as_type.loc5_48.1 [symbolic = %pattern_type.loc5 (constants.%pattern_type.47b)]
// CHECK:STDOUT:   %a.param_patt.loc5_46.2: @HoldGeneric.%pattern_type.loc5 (%pattern_type.47b) = value_param_pattern [symbolic = %a.param_patt.loc5_46.2 (constants.%a.param_patt)]
// CHECK:STDOUT:   %a.patt.loc5_46.2: @HoldGeneric.%pattern_type.loc5 (%pattern_type.47b) = wrapper_binding_pattern a, %a.param_patt.loc5_46.2 [symbolic = %a.patt.loc5_46.2 (constants.%a.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %T.as_type.loc5_48.1 [symbolic = %require_complete.loc5 (constants.%require_complete.dc8)]
// CHECK:STDOUT:   %OptionalStorage.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_17.1, @OptionalStorage [symbolic = %OptionalStorage.lookup_impl_witness (constants.%OptionalStorage.lookup_impl_witness.6aa)]
// CHECK:STDOUT:   %OptionalStorage.facet.loc6_25.2: %OptionalStorage.type = facet_value %T.as_type.loc5_48.1, (%OptionalStorage.lookup_impl_witness) [symbolic = %OptionalStorage.facet.loc6_25.2 (constants.%OptionalStorage.facet)]
// CHECK:STDOUT:   %Optional.loc6_25.2: type = class_type @Optional, @Optional(%OptionalStorage.facet.loc6_25.2) [symbolic = %Optional.loc6_25.2 (constants.%Optional.e99)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %Optional.loc6_25.2 [symbolic = %require_complete.loc6 (constants.%require_complete.fd5)]
// CHECK:STDOUT:   %pattern_type.loc6: type = pattern_type %Optional.loc6_25.2 [symbolic = %pattern_type.loc6 (constants.%pattern_type.015)]
// CHECK:STDOUT:   %o.patt.loc6_8.2: @HoldGeneric.%pattern_type.loc6 (%pattern_type.015) = value_binding_pattern o [symbolic = %o.patt.loc6_8.2 (constants.%o.patt)]
// CHECK:STDOUT:   %Optional.Some.type: type = fn_type @Optional.Some, @Optional(%OptionalStorage.facet.loc6_25.2) [symbolic = %Optional.Some.type (constants.%Optional.Some.type.8a4)]
// CHECK:STDOUT:   %Optional.Some: @HoldGeneric.%Optional.Some.type (%Optional.Some.type.8a4) = struct_value () [symbolic = %Optional.Some (constants.%Optional.Some.64b)]
// CHECK:STDOUT:   %Optional.Some.specific_fn.loc6_45.2: <specific function> = specific_function %Optional.Some, @Optional.Some(%OptionalStorage.facet.loc6_25.2) [symbolic = %Optional.Some.specific_fn.loc6_45.2 (constants.%Optional.Some.specific_fn)]
// CHECK:STDOUT:   %Optional.HasValue.type: type = fn_type @Optional.HasValue, @Optional(%OptionalStorage.facet.loc6_25.2) [symbolic = %Optional.HasValue.type (constants.%Optional.HasValue.type.5ca)]
// CHECK:STDOUT:   %Optional.HasValue: @HoldGeneric.%Optional.HasValue.type (%Optional.HasValue.type.5ca) = struct_value () [symbolic = %Optional.HasValue (constants.%Optional.HasValue.91e)]
// CHECK:STDOUT:   %Optional.HasValue.specific_fn.loc7_11.2: <specific function> = specific_function %Optional.HasValue, @Optional.HasValue(%OptionalStorage.facet.loc6_25.2) [symbolic = %Optional.HasValue.specific_fn.loc7_11.2 (constants.%Optional.HasValue.specific_fn.3b0)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Optional.loc6_25.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.b7c)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Optional.loc6_25.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.030)]
// CHECK:STDOUT:   %Destroy.facet.loc6_52.3: %Destroy.type = facet_value %Optional.loc6_25.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc6_52.3 (constants.%Destroy.facet.6f3)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @HoldGeneric.%T.as_type.loc5_48.1 (%T.as_type.69f)) -> out %return.param: bool {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Core.ref.loc6_29: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref.loc6_33: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %T.ref.loc6_43: %facet_type.130 = name_ref T, %T.loc5_17.2 [symbolic = %T.loc5_17.1 (constants.%T.745)]
// CHECK:STDOUT:     %T.as_type.loc6_44: type = facet_access_type %T.ref.loc6_43 [symbolic = %T.as_type.loc5_48.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:     %OptionalStorage.facet.loc6_44: %OptionalStorage.type = facet_value %T.as_type.loc6_44, (constants.%OptionalStorage.lookup_impl_witness.6aa) [symbolic = %OptionalStorage.facet.loc6_25.2 (constants.%OptionalStorage.facet)]
// CHECK:STDOUT:     %.loc6_44: %OptionalStorage.type = converted %T.ref.loc6_43, %OptionalStorage.facet.loc6_44 [symbolic = %OptionalStorage.facet.loc6_25.2 (constants.%OptionalStorage.facet)]
// CHECK:STDOUT:     %Optional.loc6_44: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [symbolic = %Optional.loc6_25.2 (constants.%Optional.e99)]
// CHECK:STDOUT:     %.loc6_45: @HoldGeneric.%Optional.Some.type (%Optional.Some.type.8a4) = specific_constant imports.%Core.import_ref.29d, @Optional(constants.%OptionalStorage.facet) [symbolic = %Optional.Some (constants.%Optional.Some.64b)]
// CHECK:STDOUT:     %Some.ref: @HoldGeneric.%Optional.Some.type (%Optional.Some.type.8a4) = name_ref Some, %.loc6_45 [symbolic = %Optional.Some (constants.%Optional.Some.64b)]
// CHECK:STDOUT:     %a.ref: @HoldGeneric.%T.as_type.loc5_48.1 (%T.as_type.69f) = name_ref a, %a
// CHECK:STDOUT:     %Optional.Some.specific_fn.loc6_45.1: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%OptionalStorage.facet) [symbolic = %Optional.Some.specific_fn.loc6_45.2 (constants.%Optional.Some.specific_fn)]
// CHECK:STDOUT:     %.loc6_52.1: ref @HoldGeneric.%Optional.loc6_25.2 (%Optional.e99) = temporary_storage
// CHECK:STDOUT:     %Optional.Some.call: init @HoldGeneric.%Optional.loc6_25.2 (%Optional.e99) to %.loc6_52.1 = call %Optional.Some.specific_fn.loc6_45.1(%a.ref)
// CHECK:STDOUT:     %.loc6_52.2: ref @HoldGeneric.%Optional.loc6_25.2 (%Optional.e99) = temporary %.loc6_52.1, %Optional.Some.call
// CHECK:STDOUT:     %.loc6_52.3: @HoldGeneric.%Optional.loc6_25.2 (%Optional.e99) = acquire_value %.loc6_52.2
// CHECK:STDOUT:     %.loc6_25.1: type = splice_block %Optional.loc6_25.1 [symbolic = %Optional.loc6_25.2 (constants.%Optional.e99)] {
// CHECK:STDOUT:       %Core.ref.loc6_10: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Optional.ref.loc6_14: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %T.ref.loc6_24: %facet_type.130 = name_ref T, %T.loc5_17.2 [symbolic = %T.loc5_17.1 (constants.%T.745)]
// CHECK:STDOUT:       %T.as_type.loc6_25: type = facet_access_type %T.ref.loc6_24 [symbolic = %T.as_type.loc5_48.1 (constants.%T.as_type.69f)]
// CHECK:STDOUT:       %OptionalStorage.facet.loc6_25.1: %OptionalStorage.type = facet_value %T.as_type.loc6_25, (constants.%OptionalStorage.lookup_impl_witness.6aa) [symbolic = %OptionalStorage.facet.loc6_25.2 (constants.%OptionalStorage.facet)]
// CHECK:STDOUT:       %.loc6_25.2: %OptionalStorage.type = converted %T.ref.loc6_24, %OptionalStorage.facet.loc6_25.1 [symbolic = %OptionalStorage.facet.loc6_25.2 (constants.%OptionalStorage.facet)]
// CHECK:STDOUT:       %Optional.loc6_25.1: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet) [symbolic = %Optional.loc6_25.2 (constants.%Optional.e99)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: @HoldGeneric.%Optional.loc6_25.2 (%Optional.e99) = wrapper_binding o, %.loc6_52.3
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %o.patt.loc6_8.1: @HoldGeneric.%pattern_type.loc6 (%pattern_type.015) = value_binding_pattern o [symbolic = %o.patt.loc6_8.2 (constants.%o.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o.ref: @HoldGeneric.%Optional.loc6_25.2 (%Optional.e99) = name_ref o, %o
// CHECK:STDOUT:     %.loc7: @HoldGeneric.%Optional.HasValue.type (%Optional.HasValue.type.5ca) = specific_constant imports.%Core.import_ref.8ca, @Optional(constants.%OptionalStorage.facet) [symbolic = %Optional.HasValue (constants.%Optional.HasValue.91e)]
// CHECK:STDOUT:     %HasValue.ref: @HoldGeneric.%Optional.HasValue.type (%Optional.HasValue.type.5ca) = name_ref HasValue, %.loc7 [symbolic = %Optional.HasValue (constants.%Optional.HasValue.91e)]
// CHECK:STDOUT:     %Optional.HasValue.bound: <bound method> = bound_method %o.ref, %HasValue.ref
// CHECK:STDOUT:     %Optional.HasValue.specific_fn.loc7_11.1: <specific function> = specific_function %HasValue.ref, @Optional.HasValue(constants.%OptionalStorage.facet) [symbolic = %Optional.HasValue.specific_fn.loc7_11.2 (constants.%Optional.HasValue.specific_fn.3b0)]
// CHECK:STDOUT:     %bound_method.loc7: <bound method> = bound_method %o.ref, %Optional.HasValue.specific_fn.loc7_11.1
// CHECK:STDOUT:     %Optional.HasValue.call: init bool = call %bound_method.loc7(%o.ref)
// CHECK:STDOUT:     %Destroy.facet.loc6_52.1: %Destroy.type = facet_value constants.%Optional.e99, (constants.%DestroyImpl.lookup_impl_witness.b7c, constants.%SubobjectDestroy.lookup_impl_witness.030) [symbolic = %Destroy.facet.loc6_52.3 (constants.%Destroy.facet.6f3)]
// CHECK:STDOUT:     %.loc6_52.4: %Destroy.type = converted constants.%Optional.e99, %Destroy.facet.loc6_52.1 [symbolic = %Destroy.facet.loc6_52.3 (constants.%Destroy.facet.6f3)]
// CHECK:STDOUT:     %Destroy.facet.loc6_52.2: %Destroy.type = facet_value constants.%Optional.e99, (constants.%DestroyImpl.lookup_impl_witness.b7c, constants.%SubobjectDestroy.lookup_impl_witness.030) [symbolic = %Destroy.facet.loc6_52.3 (constants.%Destroy.facet.6f3)]
// CHECK:STDOUT:     %.loc6_52.5: %Destroy.type = converted constants.%Optional.e99, %Destroy.facet.loc6_52.2 [symbolic = %Destroy.facet.loc6_52.3 (constants.%Destroy.facet.6f3)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc6_52.2)
// CHECK:STDOUT:     return %Optional.HasValue.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @HoldGeneric(constants.%T.745) {
// CHECK:STDOUT:   %T.patt.loc5_17.2 => constants.%T.patt.f2b
// CHECK:STDOUT:   %T.loc5_17.1 => constants.%T.745
// CHECK:STDOUT:   %T.as_type.loc5_48.1 => constants.%T.as_type.69f
// CHECK:STDOUT:   %pattern_type.loc5 => constants.%pattern_type.47b
// CHECK:STDOUT:   %a.param_patt.loc5_46.2 => constants.%a.param_patt
// CHECK:STDOUT:   %a.patt.loc5_46.2 => constants.%a.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- unformed_pointer.carbon = $unformed_pointer
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %DeclarePointer.type: type = fn_type @DeclarePointer [concrete]
// CHECK:STDOUT:   %DeclarePointer: %DeclarePointer.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.4f0: type = ptr_type %T.d9f [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.a84: <witness> = lookup_impl_witness %ptr.4f0, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.753: <witness> = lookup_impl_witness %ptr.4f0, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.e77: %Destroy.type = facet_value %ptr.4f0, (%SubobjectDestroy.lookup_impl_witness.a84, %DestroyImpl.lookup_impl_witness.753) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.923: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.e77) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.f09: <witness> = lookup_impl_witness %MaybeUnformed.923, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.6c3: <witness> = lookup_impl_witness %MaybeUnformed.923, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.001: %Destroy.type = facet_value %MaybeUnformed.923, (%SubobjectDestroy.lookup_impl_witness.f09, %DestroyImpl.lookup_impl_witness.6c3) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.cde: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.c1b, @ptr.as.OptionalStorage.impl(%i32) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.297: %OptionalStorage.type = facet_value %ptr.a17, (%OptionalStorage.impl_witness.cde) [concrete]
// CHECK:STDOUT:   %Optional.ceb: type = class_type @Optional, @Optional(%OptionalStorage.facet.297) [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Optional.ceb [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.6e5 = ref_binding_pattern o [concrete]
// CHECK:STDOUT:   %o.var_patt: %pattern_type.6e5 = var_pattern %o.patt [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %UnformedInit.type: type = facet_type <@UnformedInit> [concrete]
// CHECK:STDOUT:   %T.82a: %UnformedInit.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.9eb: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op.2, @T.as_type.as.DefaultOrUnformed.impl.31b(%T.82a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.a8b: %T.as_type.as.DefaultOrUnformed.impl.Op.type.9eb = struct_value () [symbolic]
// CHECK:STDOUT:   %UnformedInit.impl_witness.3c3: <witness> = impl_witness imports.%UnformedInit.impl_witness_table.bff, @Optional.as.UnformedInit.impl(%i32) [concrete]
// CHECK:STDOUT:   %UnformedInit.facet: %UnformedInit.type = facet_value %Optional.ceb, (%UnformedInit.impl_witness.3c3) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.00d: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.7c8, @T.as_type.as.DefaultOrUnformed.impl.31b(%UnformedInit.facet) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value %Optional.ceb, (%DefaultOrUnformed.impl_witness.00d) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .DefaultOrUnformed = %Core.DefaultOrUnformed
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.99a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.001)]
// CHECK:STDOUT:   %Core.import_ref.e84 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.48b = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f17 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.85d = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.969 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.c1b = impl_witness_table (%Core.import_ref.99a, %Core.import_ref.e84, %Core.import_ref.48b, %Core.import_ref.f17, %Core.import_ref.85d, %Core.import_ref.969), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.DefaultOrUnformed: type = import_ref Core//prelude/default, DefaultOrUnformed, loaded [concrete = constants.%DefaultOrUnformed.type]
// CHECK:STDOUT:   %Core.import_ref.a1d: @T.as_type.as.DefaultOrUnformed.impl.31b.%T.as_type.as.DefaultOrUnformed.impl.Op.type (%T.as_type.as.DefaultOrUnformed.impl.Op.type.9eb) = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DefaultOrUnformed.impl.31b.%T.as_type.as.DefaultOrUnformed.impl.Op (constants.%T.as_type.as.DefaultOrUnformed.impl.Op.a8b)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.7c8 = impl_witness_table (%Core.import_ref.a1d), @T.as_type.as.DefaultOrUnformed.impl.31b [concrete]
// CHECK:STDOUT:   %UnformedInit.impl_witness_table.bff = impl_witness_table (), @Optional.as.UnformedInit.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %DeclarePointer.decl: %DeclarePointer.type = fn_decl @DeclarePointer [concrete = constants.%DeclarePointer] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DeclarePointer() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.var: ref %Optional.ceb = var_storage %o.var_patt
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value constants.%Optional.ceb, (constants.%DefaultOrUnformed.impl_witness.00d) [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %.loc6_36.1: %DefaultOrUnformed.type = converted constants.%Optional.ceb, %DefaultOrUnformed.facet [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc6_36.1 [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:   %.loc6_36.2: type = converted %.loc6_36.1, %as_type [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.call: init %Optional.ceb = call %T.as_type.as.DefaultOrUnformed.impl.Op.specific_fn()
// CHECK:STDOUT:   assign %o.var, %T.as_type.as.DefaultOrUnformed.impl.Op.call
// CHECK:STDOUT:   %.loc6_35.1: type = splice_block %Optional [concrete = constants.%Optional.ceb] {
// CHECK:STDOUT:     %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Optional.ref: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %OptionalStorage.facet: %OptionalStorage.type = facet_value %ptr, (constants.%OptionalStorage.impl_witness.cde) [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:     %.loc6_35.2: %OptionalStorage.type = converted %ptr, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.297]
// CHECK:STDOUT:     %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.297) [concrete = constants.%Optional.ceb]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %o: ref %Optional.ceb = wrapper_binding o, %o.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %o.patt: %pattern_type.6e5 = ref_binding_pattern o [concrete = constants.%o.patt]
// CHECK:STDOUT:     %o.var_patt: %pattern_type.6e5 = var_pattern %o.patt [concrete = constants.%o.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6(%self.param: ref %Optional.ceb) = "no_op";
// CHECK:STDOUT:
