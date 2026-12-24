// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/uint.carbon
// TODO: Add ranges and switch to "--dump-sem-ir-ranges=only".
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/adapter/adapt_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/adapter/adapt_copy.carbon

// TODO: Decide whether an adapter for a copyable type is copyable. As
// demonstrated in this test, our behavior is currently inconsistent.

// --- fail_adapt_copyable.carbon

library "[[@TEST_NAME]]";

class AdaptCopyable {
  adapt i32;
}

fn F(c: AdaptCopyable) -> AdaptCopyable {
  // CHECK:STDERR:        ╭─┤ fail_adapt_copyable.carbon:[[@LINE+13]]:26
  // CHECK:STDERR:        │ class AdaptCopyable {
  // CHECK:STDERR:        · ┬────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptCopyable`
  // CHECK:STDERR:        ·    │ has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var d: AdaptCopyable = c;
  // CHECK:STDERR:        ·                          ┳
  // CHECK:STDERR:        ·                          ┗━━┫ error: cannot copy value of type `AdaptCopyable`
  // CHECK:STDERR:        ·                             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var d: AdaptCopyable = c;
  // CHECK:STDERR:        ╭─┤ fail_adapt_copyable.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptCopyable {
  // CHECK:STDERR:        · ┬────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptCopyable`
  // CHECK:STDERR:        ·    │ has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptCopyable`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d;
}

fn InTuple(c: (AdaptCopyable, u32)) -> (AdaptCopyable, u32) {
  // CHECK:STDERR:        ╭─┤ fail_adapt_copyable.carbon:[[@LINE+14]]:33
  // CHECK:STDERR:        │ class AdaptCopyable {
  // CHECK:STDERR:        · ┬────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptCopyable`
  // CHECK:STDERR:        ·    │ has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var d: (AdaptCopyable, u32) = c;
  // CHECK:STDERR:        ·                                 ┳
  // CHECK:STDERR:        ·                                 ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·                                    ┃        `AdaptCopyable`
  // CHECK:STDERR:        ·                                    ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var d: (AdaptCopyable, u32) = c;
  // CHECK:STDERR:        ╭─┤ fail_adapt_copyable.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptCopyable {
  // CHECK:STDERR:        · ┬────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptCopyable`
  // CHECK:STDERR:        ·    │ has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptCopyable`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d;
}

// --- adapt_copyable_tuple.carbon

library "[[@TEST_NAME]]";

class AdaptTuple {
  adapt (i32, i32);
}

fn F(c: AdaptTuple) -> AdaptTuple {
  // CHECK:STDERR:        ╭─┤ adapt_copyable_tuple.carbon:[[@LINE+13]]:23
  // CHECK:STDERR:        │ class AdaptTuple {
  // CHECK:STDERR:        · ┬─────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptTuple` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var d: AdaptTuple = c;
  // CHECK:STDERR:        ·                       ┳
  // CHECK:STDERR:        ·                       ┗━━┫ error: cannot copy value of type `AdaptTuple`
  // CHECK:STDERR:        ·                          ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var d: AdaptTuple = c;
  // CHECK:STDERR:        ╭─┤ adapt_copyable_tuple.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptTuple {
  // CHECK:STDERR:        · ┬─────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptTuple` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptTuple`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d;
}

fn InTuple(c: (AdaptTuple, u32)) -> (AdaptTuple, u32) {
  // CHECK:STDERR:        ╭─┤ adapt_copyable_tuple.carbon:[[@LINE+13]]:30
  // CHECK:STDERR:        │ class AdaptTuple {
  // CHECK:STDERR:        · ┬─────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptTuple` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var d: (AdaptTuple, u32) = c;
  // CHECK:STDERR:        ·                              ┳
  // CHECK:STDERR:        ·                              ┗━━┫ error: cannot copy value of type `AdaptTuple`
  // CHECK:STDERR:        ·                                 ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var d: (AdaptTuple, u32) = c;
  // CHECK:STDERR:        ╭─┤ adapt_copyable_tuple.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptTuple {
  // CHECK:STDERR:        · ┬─────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptTuple` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptTuple`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d;
}

// --- fail_adapt_not_copyable.carbon

library "[[@TEST_NAME]]";

class Noncopyable {
  // TODO: Ensure this remains non-copyable once we have rules for class copyability.
}

class AdaptNoncopyable {
  adapt Noncopyable;
}

fn G(a: AdaptNoncopyable) -> AdaptNoncopyable {
  // CHECK:STDERR:        ╭─┤ fail_adapt_not_copyable.carbon:[[@LINE+14]]:29
  // CHECK:STDERR:        │ class AdaptNoncopyable {
  // CHECK:STDERR:        · ┬───────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptNoncopyable`
  // CHECK:STDERR:        ·    │ has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var b: AdaptNoncopyable = a;
  // CHECK:STDERR:        ·                             ┳
  // CHECK:STDERR:        ·                             ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·                                ┃        `AdaptNoncopyable`
  // CHECK:STDERR:        ·                                ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b: AdaptNoncopyable = a;
  // CHECK:STDERR:        ╭─┤ fail_adapt_not_copyable.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptNoncopyable {
  // CHECK:STDERR:        · ┬───────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptNoncopyable`
  // CHECK:STDERR:        ·    │ has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return b;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptNoncopyable`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return b;
}

// --- fail_adapt_not_copyable_indirect.carbon

library "[[@TEST_NAME]]";

class Noncopyable {
  // TODO: Ensure this remains non-copyable once we have rules for class copyability.
}

class AdaptNoncopyableIndirect {
  adapt (i32, Noncopyable, i32);
}

fn H(a: AdaptNoncopyableIndirect) -> AdaptNoncopyableIndirect {
  // CHECK:STDERR:        ╭─┤ fail_adapt_not_copyable_indirect.carbon:[[@LINE+14]]:37
  // CHECK:STDERR:        │ class AdaptNoncopyableIndirect {
  // CHECK:STDERR:        · ┬───────────────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and
  // CHECK:STDERR:        ·    │ `AdaptNoncopyableIndirect` has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var b: AdaptNoncopyableIndirect = a;
  // CHECK:STDERR:        ·                                     ┳
  // CHECK:STDERR:        ·                                     ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·                                        ┃        `AdaptNoncopyableIndirect`
  // CHECK:STDERR:        ·                                        ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b: AdaptNoncopyableIndirect = a;
  // CHECK:STDERR:        ╭─┤ fail_adapt_not_copyable_indirect.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptNoncopyableIndirect {
  // CHECK:STDERR:        · ┬───────────────────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and
  // CHECK:STDERR:        ·    │ `AdaptNoncopyableIndirect` has none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return b;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptNoncopyableIndirect`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return b;
}

// --- adapt_copyable_struct.carbon

library "[[@TEST_NAME]]";

class AdaptStruct {
  adapt {.e: i32, .f: i32};
}

fn I(g: AdaptStruct) -> AdaptStruct {
  // CHECK:STDERR:        ╭─┤ adapt_copyable_struct.carbon:[[@LINE+13]]:24
  // CHECK:STDERR:        │ class AdaptStruct {
  // CHECK:STDERR:        · ┬──────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptStruct` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var h: AdaptStruct = g;
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ error: cannot copy value of type `AdaptStruct`
  // CHECK:STDERR:        ·                           ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var h: AdaptStruct = g;
  // CHECK:STDERR:        ╭─┤ adapt_copyable_struct.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptStruct {
  // CHECK:STDERR:        · ┬──────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptStruct` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return h;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptStruct`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return h;
}

fn InTuple(c: (AdaptStruct, u32)) -> (AdaptStruct, u32) {
  // CHECK:STDERR:        ╭─┤ adapt_copyable_struct.carbon:[[@LINE+14]]:31
  // CHECK:STDERR:        │ class AdaptStruct {
  // CHECK:STDERR:        · ┬──────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptStruct` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var d: (AdaptStruct, u32) = c;
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        ·                               ┗━━┫ error: cannot copy value of type
  // CHECK:STDERR:        ·                                  ┃        `AdaptStruct`
  // CHECK:STDERR:        ·                                  ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var d: (AdaptStruct, u32) = c;
  // CHECK:STDERR:        ╭─┤ adapt_copyable_struct.carbon:[[@LINE+13]]:10
  // CHECK:STDERR:        │ class AdaptStruct {
  // CHECK:STDERR:        · ┬──────────────────
  // CHECK:STDERR:        · ╰──┤ an adapter is copied by its own `impl as Core.Copy`, and `AdaptStruct` has
  // CHECK:STDERR:        ·    │ none
  // CHECK:STDERR:        ·    │ [AdapterWithoutCopy]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return d;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `AdaptStruct`
  // CHECK:STDERR:        ·             ┃        [CopyOfUncopyableType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d;
}

// CHECK:STDOUT: --- fail_adapt_copyable.carbon = $fail_adapt_copyable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %AdaptCopyable: type = class_type @AdaptCopyable [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.3b9: type = pattern_type %AdaptCopyable [concrete]
// CHECK:STDOUT:   %c.param_patt.a0c: %pattern_type.3b9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt.10d: %pattern_type.3b9 = wrapper_binding_pattern c, %c.param_patt.a0c [concrete]
// CHECK:STDOUT:   %.748: Core.Form = init_form %AdaptCopyable [concrete]
// CHECK:STDOUT:   %return.param_patt.c61: %pattern_type.3b9 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.539: %pattern_type.3b9 = return_slot_pattern %return.param_patt.c61, %AdaptCopyable [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %d.patt.467: %pattern_type.3b9 = ref_binding_pattern d [concrete]
// CHECK:STDOUT:   %d.var_patt.b13: %pattern_type.3b9 = var_pattern %d.patt.467 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u32: type = class_type @UInt, @UInt(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.606: %tuple.type.315 = tuple_value (%AdaptCopyable, %u32) [concrete]
// CHECK:STDOUT:   %tuple.type.c35: type = tuple_type (%AdaptCopyable, %u32) [concrete]
// CHECK:STDOUT:   %pattern_type.848: type = pattern_type %tuple.type.c35 [concrete]
// CHECK:STDOUT:   %c.param_patt.47e: %pattern_type.848 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt.fe5: %pattern_type.848 = wrapper_binding_pattern c, %c.param_patt.47e [concrete]
// CHECK:STDOUT:   %.70b: Core.Form = init_form %tuple.type.c35 [concrete]
// CHECK:STDOUT:   %return.param_patt.117: %pattern_type.848 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.77a: %pattern_type.848 = return_slot_pattern %return.param_patt.117, %tuple.type.c35 [concrete]
// CHECK:STDOUT:   %InTuple.type: type = fn_type @InTuple [concrete]
// CHECK:STDOUT:   %InTuple: %InTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %u32.builtin: type = int_type unsigned, %int_32 [concrete]
// CHECK:STDOUT:   %d.patt.883: %pattern_type.848 = ref_binding_pattern d [concrete]
// CHECK:STDOUT:   %d.var_patt.66d: %pattern_type.848 = var_pattern %d.patt.883 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .UInt = %Core.UInt
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/parts/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .AdaptCopyable = %AdaptCopyable.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:     .InTuple = %InTuple.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %AdaptCopyable.decl: type = class_decl @AdaptCopyable [concrete = constants.%AdaptCopyable] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.3b9 = value_param_pattern [concrete = constants.%c.param_patt.a0c]
// CHECK:STDOUT:     %c.patt: %pattern_type.3b9 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt.10d]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.3b9 = out_param_pattern [concrete = constants.%return.param_patt.c61]
// CHECK:STDOUT:     %return.patt: %pattern_type.3b9 = return_slot_pattern %return.param_patt, %AdaptCopyable.ref.loc8_27 [concrete = constants.%return.patt.539]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptCopyable.ref.loc8_27: type = name_ref AdaptCopyable, file.%AdaptCopyable.decl [concrete = constants.%AdaptCopyable]
// CHECK:STDOUT:     %.loc8: Core.Form = init_form %AdaptCopyable.ref.loc8_27 [concrete = constants.%.748]
// CHECK:STDOUT:     %c.param: %AdaptCopyable = value_param call_param0
// CHECK:STDOUT:     %AdaptCopyable.ref.loc8_9: type = name_ref AdaptCopyable, file.%AdaptCopyable.decl [concrete = constants.%AdaptCopyable]
// CHECK:STDOUT:     %c: %AdaptCopyable = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %AdaptCopyable = out_param call_param1
// CHECK:STDOUT:     %return: ref %AdaptCopyable = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InTuple.decl: %InTuple.type = fn_decl @InTuple [concrete = constants.%InTuple] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.848 = value_param_pattern [concrete = constants.%c.param_patt.47e]
// CHECK:STDOUT:     %c.patt: %pattern_type.848 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt.fe5]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.848 = out_param_pattern [concrete = constants.%return.param_patt.117]
// CHECK:STDOUT:     %return.patt: %pattern_type.848 = return_slot_pattern %return.param_patt, %.loc39_59.2 [concrete = constants.%return.patt.77a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptCopyable.ref.loc39_41: type = name_ref AdaptCopyable, file.%AdaptCopyable.decl [concrete = constants.%AdaptCopyable]
// CHECK:STDOUT:     %u32.loc39_56: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %.loc39_59.1: %tuple.type.315 = tuple_literal (%AdaptCopyable.ref.loc39_41, %u32.loc39_56) [concrete = constants.%tuple.606]
// CHECK:STDOUT:     %.loc39_59.2: type = converted %.loc39_59.1, constants.%tuple.type.c35 [concrete = constants.%tuple.type.c35]
// CHECK:STDOUT:     %.loc39_59.3: Core.Form = init_form %.loc39_59.2 [concrete = constants.%.70b]
// CHECK:STDOUT:     %c.param: %tuple.type.c35 = value_param call_param0
// CHECK:STDOUT:     %.loc39_34.1: type = splice_block %.loc39_34.3 [concrete = constants.%tuple.type.c35] {
// CHECK:STDOUT:       %AdaptCopyable.ref.loc39_16: type = name_ref AdaptCopyable, file.%AdaptCopyable.decl [concrete = constants.%AdaptCopyable]
// CHECK:STDOUT:       %u32.loc39_31: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:       %.loc39_34.2: %tuple.type.315 = tuple_literal (%AdaptCopyable.ref.loc39_16, %u32.loc39_31) [concrete = constants.%tuple.606]
// CHECK:STDOUT:       %.loc39_34.3: type = converted %.loc39_34.2, constants.%tuple.type.c35 [concrete = constants.%tuple.type.c35]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: %tuple.type.c35 = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %tuple.type.c35 = out_param call_param1
// CHECK:STDOUT:     %return: ref %tuple.type.c35 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @AdaptCopyable {
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   adapt_decl %i32 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%i32.builtin [concrete = constants.%complete_type.f8a]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%AdaptCopyable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: %AdaptCopyable) -> out %return.param: %AdaptCopyable {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.var: ref %AdaptCopyable = var_storage %d.var_patt
// CHECK:STDOUT:   %c.ref: %AdaptCopyable = name_ref c, %c
// CHECK:STDOUT:   assign %d.var, <error>
// CHECK:STDOUT:   %AdaptCopyable.ref.loc22: type = name_ref AdaptCopyable, file.%AdaptCopyable.decl [concrete = constants.%AdaptCopyable]
// CHECK:STDOUT:   %d: ref %AdaptCopyable = wrapper_binding d, %d.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.3b9 = ref_binding_pattern d [concrete = constants.%d.patt.467]
// CHECK:STDOUT:     %d.var_patt: %pattern_type.3b9 = var_pattern %d.patt [concrete = constants.%d.var_patt.b13]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref: ref %AdaptCopyable = name_ref d, %d
// CHECK:STDOUT:   %.loc36: %AdaptCopyable = acquire_value %d.ref
// CHECK:STDOUT:   return <error>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %AdaptCopyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InTuple(%c.param: %tuple.type.c35) -> out %return.param: %tuple.type.c35 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.var: ref %tuple.type.c35 = var_storage %d.var_patt
// CHECK:STDOUT:   %c.ref: %tuple.type.c35 = name_ref c, %c
// CHECK:STDOUT:   %tuple.elem0.loc54: %AdaptCopyable = tuple_access %c.ref, element0
// CHECK:STDOUT:   assign %d.var, <error>
// CHECK:STDOUT:   %.loc54_29.1: type = splice_block %.loc54_29.3 [concrete = constants.%tuple.type.c35] {
// CHECK:STDOUT:     %AdaptCopyable.ref.loc54: type = name_ref AdaptCopyable, file.%AdaptCopyable.decl [concrete = constants.%AdaptCopyable]
// CHECK:STDOUT:     %u32.loc54: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %.loc54_29.2: %tuple.type.315 = tuple_literal (%AdaptCopyable.ref.loc54, %u32.loc54) [concrete = constants.%tuple.606]
// CHECK:STDOUT:     %.loc54_29.3: type = converted %.loc54_29.2, constants.%tuple.type.c35 [concrete = constants.%tuple.type.c35]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d: ref %tuple.type.c35 = wrapper_binding d, %d.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.848 = ref_binding_pattern d [concrete = constants.%d.patt.883]
// CHECK:STDOUT:     %d.var_patt: %pattern_type.848 = var_pattern %d.patt [concrete = constants.%d.var_patt.66d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref: ref %tuple.type.c35 = name_ref d, %d
// CHECK:STDOUT:   %tuple.elem0.loc68: ref %AdaptCopyable = tuple_access %d.ref, element0
// CHECK:STDOUT:   %.loc68: %AdaptCopyable = acquire_value %tuple.elem0.loc68
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc54_3.1(%self.param: ref %u32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc54_3.2(%self.param: ref %u32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc54_3.3(%self.param: ref %tuple.type.c35) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapt_copyable_tuple.carbon = $adapt_copyable_tuple
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %AdaptTuple: type = class_type @AdaptTuple [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.be0: %tuple.type.315 = tuple_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.fa7: <witness> = complete_type_witness %tuple.type.35f [concrete]
// CHECK:STDOUT:   %pattern_type.ea1: type = pattern_type %AdaptTuple [concrete]
// CHECK:STDOUT:   %c.param_patt.a12: %pattern_type.ea1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt.0c5: %pattern_type.ea1 = wrapper_binding_pattern c, %c.param_patt.a12 [concrete]
// CHECK:STDOUT:   %.6bf: Core.Form = init_form %AdaptTuple [concrete]
// CHECK:STDOUT:   %return.param_patt.511: %pattern_type.ea1 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.ead: %pattern_type.ea1 = return_slot_pattern %return.param_patt.511, %AdaptTuple [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %d.patt.bc4: %pattern_type.ea1 = ref_binding_pattern d [concrete]
// CHECK:STDOUT:   %d.var_patt.69e: %pattern_type.ea1 = var_pattern %d.patt.bc4 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u32: type = class_type @UInt, @UInt(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.ee0: %tuple.type.315 = tuple_value (%AdaptTuple, %u32) [concrete]
// CHECK:STDOUT:   %tuple.type.133: type = tuple_type (%AdaptTuple, %u32) [concrete]
// CHECK:STDOUT:   %pattern_type.8cb: type = pattern_type %tuple.type.133 [concrete]
// CHECK:STDOUT:   %c.param_patt.9d6: %pattern_type.8cb = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt.dd5: %pattern_type.8cb = wrapper_binding_pattern c, %c.param_patt.9d6 [concrete]
// CHECK:STDOUT:   %.aa2: Core.Form = init_form %tuple.type.133 [concrete]
// CHECK:STDOUT:   %return.param_patt.b2e: %pattern_type.8cb = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.140: %pattern_type.8cb = return_slot_pattern %return.param_patt.b2e, %tuple.type.133 [concrete]
// CHECK:STDOUT:   %InTuple.type: type = fn_type @InTuple [concrete]
// CHECK:STDOUT:   %InTuple: %InTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %u32.builtin: type = int_type unsigned, %int_32 [concrete]
// CHECK:STDOUT:   %d.patt.9e2: %pattern_type.8cb = ref_binding_pattern d [concrete]
// CHECK:STDOUT:   %d.var_patt.9b1: %pattern_type.8cb = var_pattern %d.patt.9e2 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .UInt = %Core.UInt
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/parts/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .AdaptTuple = %AdaptTuple.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:     .InTuple = %InTuple.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %AdaptTuple.decl: type = class_decl @AdaptTuple [concrete = constants.%AdaptTuple] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.ea1 = value_param_pattern [concrete = constants.%c.param_patt.a12]
// CHECK:STDOUT:     %c.patt: %pattern_type.ea1 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt.0c5]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.ea1 = out_param_pattern [concrete = constants.%return.param_patt.511]
// CHECK:STDOUT:     %return.patt: %pattern_type.ea1 = return_slot_pattern %return.param_patt, %AdaptTuple.ref.loc8_24 [concrete = constants.%return.patt.ead]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptTuple.ref.loc8_24: type = name_ref AdaptTuple, file.%AdaptTuple.decl [concrete = constants.%AdaptTuple]
// CHECK:STDOUT:     %.loc8: Core.Form = init_form %AdaptTuple.ref.loc8_24 [concrete = constants.%.6bf]
// CHECK:STDOUT:     %c.param: %AdaptTuple = value_param call_param0
// CHECK:STDOUT:     %AdaptTuple.ref.loc8_9: type = name_ref AdaptTuple, file.%AdaptTuple.decl [concrete = constants.%AdaptTuple]
// CHECK:STDOUT:     %c: %AdaptTuple = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %AdaptTuple = out_param call_param1
// CHECK:STDOUT:     %return: ref %AdaptTuple = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InTuple.decl: %InTuple.type = fn_decl @InTuple [concrete = constants.%InTuple] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.8cb = value_param_pattern [concrete = constants.%c.param_patt.9d6]
// CHECK:STDOUT:     %c.patt: %pattern_type.8cb = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt.dd5]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.8cb = out_param_pattern [concrete = constants.%return.param_patt.b2e]
// CHECK:STDOUT:     %return.patt: %pattern_type.8cb = return_slot_pattern %return.param_patt, %.loc39_53.2 [concrete = constants.%return.patt.140]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptTuple.ref.loc39_38: type = name_ref AdaptTuple, file.%AdaptTuple.decl [concrete = constants.%AdaptTuple]
// CHECK:STDOUT:     %u32.loc39_50: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %.loc39_53.1: %tuple.type.315 = tuple_literal (%AdaptTuple.ref.loc39_38, %u32.loc39_50) [concrete = constants.%tuple.ee0]
// CHECK:STDOUT:     %.loc39_53.2: type = converted %.loc39_53.1, constants.%tuple.type.133 [concrete = constants.%tuple.type.133]
// CHECK:STDOUT:     %.loc39_53.3: Core.Form = init_form %.loc39_53.2 [concrete = constants.%.aa2]
// CHECK:STDOUT:     %c.param: %tuple.type.133 = value_param call_param0
// CHECK:STDOUT:     %.loc39_31.1: type = splice_block %.loc39_31.3 [concrete = constants.%tuple.type.133] {
// CHECK:STDOUT:       %AdaptTuple.ref.loc39_16: type = name_ref AdaptTuple, file.%AdaptTuple.decl [concrete = constants.%AdaptTuple]
// CHECK:STDOUT:       %u32.loc39_28: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:       %.loc39_31.2: %tuple.type.315 = tuple_literal (%AdaptTuple.ref.loc39_16, %u32.loc39_28) [concrete = constants.%tuple.ee0]
// CHECK:STDOUT:       %.loc39_31.3: type = converted %.loc39_31.2, constants.%tuple.type.133 [concrete = constants.%tuple.type.133]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: %tuple.type.133 = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %tuple.type.133 = out_param call_param1
// CHECK:STDOUT:     %return: ref %tuple.type.133 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @AdaptTuple {
// CHECK:STDOUT:   %i32.loc5_10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc5_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc5_18: %tuple.type.315 = tuple_literal (%i32.loc5_10, %i32.loc5_15) [concrete = constants.%tuple.be0]
// CHECK:STDOUT:   %.loc5_19: type = converted %.loc5_18, constants.%tuple.type.35f [concrete = constants.%tuple.type.35f]
// CHECK:STDOUT:   adapt_decl %.loc5_19 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%tuple.type.35f [concrete = constants.%complete_type.fa7]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%AdaptTuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: %AdaptTuple) -> out %return.param: %AdaptTuple {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.var: ref %AdaptTuple = var_storage %d.var_patt
// CHECK:STDOUT:   %c.ref: %AdaptTuple = name_ref c, %c
// CHECK:STDOUT:   assign %d.var, <error>
// CHECK:STDOUT:   %AdaptTuple.ref.loc22: type = name_ref AdaptTuple, file.%AdaptTuple.decl [concrete = constants.%AdaptTuple]
// CHECK:STDOUT:   %d: ref %AdaptTuple = wrapper_binding d, %d.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.ea1 = ref_binding_pattern d [concrete = constants.%d.patt.bc4]
// CHECK:STDOUT:     %d.var_patt: %pattern_type.ea1 = var_pattern %d.patt [concrete = constants.%d.var_patt.69e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref: ref %AdaptTuple = name_ref d, %d
// CHECK:STDOUT:   %.loc36: %AdaptTuple = acquire_value %d.ref
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.4(%self.param: ref %AdaptTuple) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InTuple(%c.param: %tuple.type.133) -> out %return.param: %tuple.type.133 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.var: ref %tuple.type.133 = var_storage %d.var_patt
// CHECK:STDOUT:   %c.ref: %tuple.type.133 = name_ref c, %c
// CHECK:STDOUT:   %tuple.elem0.loc53: %AdaptTuple = tuple_access %c.ref, element0
// CHECK:STDOUT:   assign %d.var, <error>
// CHECK:STDOUT:   %.loc53_26.1: type = splice_block %.loc53_26.3 [concrete = constants.%tuple.type.133] {
// CHECK:STDOUT:     %AdaptTuple.ref.loc53: type = name_ref AdaptTuple, file.%AdaptTuple.decl [concrete = constants.%AdaptTuple]
// CHECK:STDOUT:     %u32.loc53: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %.loc53_26.2: %tuple.type.315 = tuple_literal (%AdaptTuple.ref.loc53, %u32.loc53) [concrete = constants.%tuple.ee0]
// CHECK:STDOUT:     %.loc53_26.3: type = converted %.loc53_26.2, constants.%tuple.type.133 [concrete = constants.%tuple.type.133]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d: ref %tuple.type.133 = wrapper_binding d, %d.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.8cb = ref_binding_pattern d [concrete = constants.%d.patt.9e2]
// CHECK:STDOUT:     %d.var_patt: %pattern_type.8cb = var_pattern %d.patt [concrete = constants.%d.var_patt.9b1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref: ref %tuple.type.133 = name_ref d, %d
// CHECK:STDOUT:   %tuple.elem0.loc67: ref %AdaptTuple = tuple_access %d.ref, element0
// CHECK:STDOUT:   %.loc67: %AdaptTuple = acquire_value %tuple.elem0.loc67
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc53_3.1(%self.param: ref %u32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc53_3.2(%self.param: ref %u32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc53_3.3(%self.param: ref %tuple.type.133) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_adapt_not_copyable.carbon = $fail_adapt_not_copyable
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Noncopyable: type = class_type @Noncopyable [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %AdaptNoncopyable: type = class_type @AdaptNoncopyable [concrete]
// CHECK:STDOUT:   %pattern_type.d14: type = pattern_type %AdaptNoncopyable [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.d14 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d14 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %.a97: Core.Form = init_form %AdaptNoncopyable [concrete]
// CHECK:STDOUT:   %return.param_patt.f81: %pattern_type.d14 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.1dc: %pattern_type.d14 = return_slot_pattern %return.param_patt.f81, %AdaptNoncopyable [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d14 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.d14 = var_pattern %b.patt [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Noncopyable = %Noncopyable.decl
// CHECK:STDOUT:     .AdaptNoncopyable = %AdaptNoncopyable.decl
// CHECK:STDOUT:     .G = %G.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Noncopyable.decl: type = class_decl @Noncopyable [concrete = constants.%Noncopyable] {} {}
// CHECK:STDOUT:   %AdaptNoncopyable.decl: type = class_decl @AdaptNoncopyable [concrete = constants.%AdaptNoncopyable] {} {}
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.d14 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.d14 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d14 = out_param_pattern [concrete = constants.%return.param_patt.f81]
// CHECK:STDOUT:     %return.patt: %pattern_type.d14 = return_slot_pattern %return.param_patt, %AdaptNoncopyable.ref.loc12_30 [concrete = constants.%return.patt.1dc]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptNoncopyable.ref.loc12_30: type = name_ref AdaptNoncopyable, file.%AdaptNoncopyable.decl [concrete = constants.%AdaptNoncopyable]
// CHECK:STDOUT:     %.loc12: Core.Form = init_form %AdaptNoncopyable.ref.loc12_30 [concrete = constants.%.a97]
// CHECK:STDOUT:     %a.param: %AdaptNoncopyable = value_param call_param0
// CHECK:STDOUT:     %AdaptNoncopyable.ref.loc12_9: type = name_ref AdaptNoncopyable, file.%AdaptNoncopyable.decl [concrete = constants.%AdaptNoncopyable]
// CHECK:STDOUT:     %a: %AdaptNoncopyable = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref %AdaptNoncopyable = out_param call_param1
// CHECK:STDOUT:     %return: ref %AdaptNoncopyable = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Noncopyable {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Noncopyable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @AdaptNoncopyable {
// CHECK:STDOUT:   %Noncopyable.ref: type = name_ref Noncopyable, file.%Noncopyable.decl [concrete = constants.%Noncopyable]
// CHECK:STDOUT:   adapt_decl %Noncopyable.ref [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%AdaptNoncopyable
// CHECK:STDOUT:   .Noncopyable = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%a.param: %AdaptNoncopyable) -> out %return.param: %AdaptNoncopyable {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.var: ref %AdaptNoncopyable = var_storage %b.var_patt
// CHECK:STDOUT:   %a.ref: %AdaptNoncopyable = name_ref a, %a
// CHECK:STDOUT:   assign %b.var, <error>
// CHECK:STDOUT:   %AdaptNoncopyable.ref.loc27: type = name_ref AdaptNoncopyable, file.%AdaptNoncopyable.decl [concrete = constants.%AdaptNoncopyable]
// CHECK:STDOUT:   %b: ref %AdaptNoncopyable = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.d14 = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.d14 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref: ref %AdaptNoncopyable = name_ref b, %b
// CHECK:STDOUT:   %.loc41: %AdaptNoncopyable = acquire_value %b.ref
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.2(%self.param: ref %Noncopyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.3(%self.param: ref %AdaptNoncopyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_adapt_not_copyable_indirect.carbon = $fail_adapt_not_copyable_indirect
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Noncopyable: type = class_type @Noncopyable [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %AdaptNoncopyableIndirect: type = class_type @AdaptNoncopyableIndirect [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.48d: type = tuple_type (type, type, type) [concrete]
// CHECK:STDOUT:   %tuple.eac: %tuple.type.48d = tuple_value (%i32, %Noncopyable, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.71d: type = tuple_type (%i32, %Noncopyable, %i32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f14: <witness> = complete_type_witness %tuple.type.71d [concrete]
// CHECK:STDOUT:   %pattern_type.be3: type = pattern_type %AdaptNoncopyableIndirect [concrete]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.be3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.be3 = wrapper_binding_pattern a, %a.param_patt [concrete]
// CHECK:STDOUT:   %.284: Core.Form = init_form %AdaptNoncopyableIndirect [concrete]
// CHECK:STDOUT:   %return.param_patt.6c3: %pattern_type.be3 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.de6: %pattern_type.be3 = return_slot_pattern %return.param_patt.6c3, %AdaptNoncopyableIndirect [concrete]
// CHECK:STDOUT:   %H.type: type = fn_type @H [concrete]
// CHECK:STDOUT:   %H: %H.type = struct_value () [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.be3 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt: %pattern_type.be3 = var_pattern %b.patt [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Noncopyable = %Noncopyable.decl
// CHECK:STDOUT:     .AdaptNoncopyableIndirect = %AdaptNoncopyableIndirect.decl
// CHECK:STDOUT:     .H = %H.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Noncopyable.decl: type = class_decl @Noncopyable [concrete = constants.%Noncopyable] {} {}
// CHECK:STDOUT:   %AdaptNoncopyableIndirect.decl: type = class_decl @AdaptNoncopyableIndirect [concrete = constants.%AdaptNoncopyableIndirect] {} {}
// CHECK:STDOUT:   %H.decl: %H.type = fn_decl @H [concrete = constants.%H] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.be3 = value_param_pattern [concrete = constants.%a.param_patt]
// CHECK:STDOUT:     %a.patt: %pattern_type.be3 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.be3 = out_param_pattern [concrete = constants.%return.param_patt.6c3]
// CHECK:STDOUT:     %return.patt: %pattern_type.be3 = return_slot_pattern %return.param_patt, %AdaptNoncopyableIndirect.ref.loc12_38 [concrete = constants.%return.patt.de6]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptNoncopyableIndirect.ref.loc12_38: type = name_ref AdaptNoncopyableIndirect, file.%AdaptNoncopyableIndirect.decl [concrete = constants.%AdaptNoncopyableIndirect]
// CHECK:STDOUT:     %.loc12: Core.Form = init_form %AdaptNoncopyableIndirect.ref.loc12_38 [concrete = constants.%.284]
// CHECK:STDOUT:     %a.param: %AdaptNoncopyableIndirect = value_param call_param0
// CHECK:STDOUT:     %AdaptNoncopyableIndirect.ref.loc12_9: type = name_ref AdaptNoncopyableIndirect, file.%AdaptNoncopyableIndirect.decl [concrete = constants.%AdaptNoncopyableIndirect]
// CHECK:STDOUT:     %a: %AdaptNoncopyableIndirect = wrapper_binding a, %a.param
// CHECK:STDOUT:     %return.param: ref %AdaptNoncopyableIndirect = out_param call_param1
// CHECK:STDOUT:     %return: ref %AdaptNoncopyableIndirect = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Noncopyable {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Noncopyable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @AdaptNoncopyableIndirect {
// CHECK:STDOUT:   %i32.loc9_10: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Noncopyable.ref: type = name_ref Noncopyable, file.%Noncopyable.decl [concrete = constants.%Noncopyable]
// CHECK:STDOUT:   %i32.loc9_28: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc9_31: %tuple.type.48d = tuple_literal (%i32.loc9_10, %Noncopyable.ref, %i32.loc9_28) [concrete = constants.%tuple.eac]
// CHECK:STDOUT:   %.loc9_32: type = converted %.loc9_31, constants.%tuple.type.71d [concrete = constants.%tuple.type.71d]
// CHECK:STDOUT:   adapt_decl %.loc9_32 [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%tuple.type.71d [concrete = constants.%complete_type.f14]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%AdaptNoncopyableIndirect
// CHECK:STDOUT:   .Noncopyable = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @H(%a.param: %AdaptNoncopyableIndirect) -> out %return.param: %AdaptNoncopyableIndirect {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.var: ref %AdaptNoncopyableIndirect = var_storage %b.var_patt
// CHECK:STDOUT:   %a.ref: %AdaptNoncopyableIndirect = name_ref a, %a
// CHECK:STDOUT:   assign %b.var, <error>
// CHECK:STDOUT:   %AdaptNoncopyableIndirect.ref.loc27: type = name_ref AdaptNoncopyableIndirect, file.%AdaptNoncopyableIndirect.decl [concrete = constants.%AdaptNoncopyableIndirect]
// CHECK:STDOUT:   %b: ref %AdaptNoncopyableIndirect = wrapper_binding b, %b.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.be3 = ref_binding_pattern b [concrete = constants.%b.patt]
// CHECK:STDOUT:     %b.var_patt: %pattern_type.be3 = var_pattern %b.patt [concrete = constants.%b.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b.ref: ref %AdaptNoncopyableIndirect = name_ref b, %b
// CHECK:STDOUT:   %.loc41: %AdaptNoncopyableIndirect = acquire_value %b.ref
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.3(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.4(%self.param: ref %Noncopyable) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.5(%self.param: ref %tuple.type.71d) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_3.6(%self.param: ref %AdaptNoncopyableIndirect) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapt_copyable_struct.carbon = $adapt_copyable_struct
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %AdaptStruct: type = class_type @AdaptStruct [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.e.f: type = struct_type {.e: %i32, .f: %i32} [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.8c4: <witness> = complete_type_witness %struct_type.e.f [concrete]
// CHECK:STDOUT:   %pattern_type.27f: type = pattern_type %AdaptStruct [concrete]
// CHECK:STDOUT:   %g.param_patt: %pattern_type.27f = value_param_pattern [concrete]
// CHECK:STDOUT:   %g.patt: %pattern_type.27f = wrapper_binding_pattern g, %g.param_patt [concrete]
// CHECK:STDOUT:   %.ae3: Core.Form = init_form %AdaptStruct [concrete]
// CHECK:STDOUT:   %return.param_patt.427: %pattern_type.27f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.0e8: %pattern_type.27f = return_slot_pattern %return.param_patt.427, %AdaptStruct [concrete]
// CHECK:STDOUT:   %I.type: type = fn_type @I [concrete]
// CHECK:STDOUT:   %I: %I.type = struct_value () [concrete]
// CHECK:STDOUT:   %h.patt: %pattern_type.27f = ref_binding_pattern h [concrete]
// CHECK:STDOUT:   %h.var_patt: %pattern_type.27f = var_pattern %h.patt [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %UInt.type: type = parameterized_class_name_type @UInt [concrete]
// CHECK:STDOUT:   %UInt.generic: %UInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %u32: type = class_type @UInt, @UInt(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.b01: %tuple.type.315 = tuple_value (%AdaptStruct, %u32) [concrete]
// CHECK:STDOUT:   %tuple.type.7fb: type = tuple_type (%AdaptStruct, %u32) [concrete]
// CHECK:STDOUT:   %pattern_type.c91: type = pattern_type %tuple.type.7fb [concrete]
// CHECK:STDOUT:   %c.param_patt: %pattern_type.c91 = value_param_pattern [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.c91 = wrapper_binding_pattern c, %c.param_patt [concrete]
// CHECK:STDOUT:   %.618: Core.Form = init_form %tuple.type.7fb [concrete]
// CHECK:STDOUT:   %return.param_patt.e21: %pattern_type.c91 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.9c5: %pattern_type.c91 = return_slot_pattern %return.param_patt.e21, %tuple.type.7fb [concrete]
// CHECK:STDOUT:   %InTuple.type: type = fn_type @InTuple [concrete]
// CHECK:STDOUT:   %InTuple: %InTuple.type = struct_value () [concrete]
// CHECK:STDOUT:   %u32.builtin: type = int_type unsigned, %int_32 [concrete]
// CHECK:STDOUT:   %d.patt: %pattern_type.c91 = ref_binding_pattern d [concrete]
// CHECK:STDOUT:   %d.var_patt: %pattern_type.c91 = var_pattern %d.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .UInt = %Core.UInt
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/parts/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.UInt: %UInt.type = import_ref Core//prelude/parts/uint, UInt, loaded [concrete = constants.%UInt.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .AdaptStruct = %AdaptStruct.decl
// CHECK:STDOUT:     .I = %I.decl
// CHECK:STDOUT:     .InTuple = %InTuple.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %AdaptStruct.decl: type = class_decl @AdaptStruct [concrete = constants.%AdaptStruct] {} {}
// CHECK:STDOUT:   %I.decl: %I.type = fn_decl @I [concrete = constants.%I] {
// CHECK:STDOUT:     %g.param_patt: %pattern_type.27f = value_param_pattern [concrete = constants.%g.param_patt]
// CHECK:STDOUT:     %g.patt: %pattern_type.27f = wrapper_binding_pattern g, %g.param_patt [concrete = constants.%g.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.27f = out_param_pattern [concrete = constants.%return.param_patt.427]
// CHECK:STDOUT:     %return.patt: %pattern_type.27f = return_slot_pattern %return.param_patt, %AdaptStruct.ref.loc8_25 [concrete = constants.%return.patt.0e8]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptStruct.ref.loc8_25: type = name_ref AdaptStruct, file.%AdaptStruct.decl [concrete = constants.%AdaptStruct]
// CHECK:STDOUT:     %.loc8: Core.Form = init_form %AdaptStruct.ref.loc8_25 [concrete = constants.%.ae3]
// CHECK:STDOUT:     %g.param: %AdaptStruct = value_param call_param0
// CHECK:STDOUT:     %AdaptStruct.ref.loc8_9: type = name_ref AdaptStruct, file.%AdaptStruct.decl [concrete = constants.%AdaptStruct]
// CHECK:STDOUT:     %g: %AdaptStruct = wrapper_binding g, %g.param
// CHECK:STDOUT:     %return.param: ref %AdaptStruct = out_param call_param1
// CHECK:STDOUT:     %return: ref %AdaptStruct = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %InTuple.decl: %InTuple.type = fn_decl @InTuple [concrete = constants.%InTuple] {
// CHECK:STDOUT:     %c.param_patt: %pattern_type.c91 = value_param_pattern [concrete = constants.%c.param_patt]
// CHECK:STDOUT:     %c.patt: %pattern_type.c91 = wrapper_binding_pattern c, %c.param_patt [concrete = constants.%c.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c91 = out_param_pattern [concrete = constants.%return.param_patt.e21]
// CHECK:STDOUT:     %return.patt: %pattern_type.c91 = return_slot_pattern %return.param_patt, %.loc39_55.2 [concrete = constants.%return.patt.9c5]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %AdaptStruct.ref.loc39_39: type = name_ref AdaptStruct, file.%AdaptStruct.decl [concrete = constants.%AdaptStruct]
// CHECK:STDOUT:     %u32.loc39_52: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %.loc39_55.1: %tuple.type.315 = tuple_literal (%AdaptStruct.ref.loc39_39, %u32.loc39_52) [concrete = constants.%tuple.b01]
// CHECK:STDOUT:     %.loc39_55.2: type = converted %.loc39_55.1, constants.%tuple.type.7fb [concrete = constants.%tuple.type.7fb]
// CHECK:STDOUT:     %.loc39_55.3: Core.Form = init_form %.loc39_55.2 [concrete = constants.%.618]
// CHECK:STDOUT:     %c.param: %tuple.type.7fb = value_param call_param0
// CHECK:STDOUT:     %.loc39_32.1: type = splice_block %.loc39_32.3 [concrete = constants.%tuple.type.7fb] {
// CHECK:STDOUT:       %AdaptStruct.ref.loc39_16: type = name_ref AdaptStruct, file.%AdaptStruct.decl [concrete = constants.%AdaptStruct]
// CHECK:STDOUT:       %u32.loc39_29: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:       %.loc39_32.2: %tuple.type.315 = tuple_literal (%AdaptStruct.ref.loc39_16, %u32.loc39_29) [concrete = constants.%tuple.b01]
// CHECK:STDOUT:       %.loc39_32.3: type = converted %.loc39_32.2, constants.%tuple.type.7fb [concrete = constants.%tuple.type.7fb]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %c: %tuple.type.7fb = wrapper_binding c, %c.param
// CHECK:STDOUT:     %return.param: ref %tuple.type.7fb = out_param call_param1
// CHECK:STDOUT:     %return: ref %tuple.type.7fb = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @AdaptStruct {
// CHECK:STDOUT:   %i32.loc5_14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %i32.loc5_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %struct_type.e.f: type = struct_type {.e: %i32, .f: %i32} [concrete = constants.%struct_type.e.f]
// CHECK:STDOUT:   adapt_decl %struct_type.e.f [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.e.f [concrete = constants.%complete_type.8c4]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%AdaptStruct
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @I(%g.param: %AdaptStruct) -> out %return.param: %AdaptStruct {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %h.var: ref %AdaptStruct = var_storage %h.var_patt
// CHECK:STDOUT:   %g.ref: %AdaptStruct = name_ref g, %g
// CHECK:STDOUT:   assign %h.var, <error>
// CHECK:STDOUT:   %AdaptStruct.ref.loc22: type = name_ref AdaptStruct, file.%AdaptStruct.decl [concrete = constants.%AdaptStruct]
// CHECK:STDOUT:   %h: ref %AdaptStruct = wrapper_binding h, %h.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %h.patt: %pattern_type.27f = ref_binding_pattern h [concrete = constants.%h.patt]
// CHECK:STDOUT:     %h.var_patt: %pattern_type.27f = var_pattern %h.patt [concrete = constants.%h.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %h.ref: ref %AdaptStruct = name_ref h, %h
// CHECK:STDOUT:   %.loc36: %AdaptStruct = acquire_value %h.ref
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %struct_type.e.f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.4(%self.param: ref %AdaptStruct) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @InTuple(%c.param: %tuple.type.7fb) -> out %return.param: %tuple.type.7fb {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %d.var: ref %tuple.type.7fb = var_storage %d.var_patt
// CHECK:STDOUT:   %c.ref: %tuple.type.7fb = name_ref c, %c
// CHECK:STDOUT:   %tuple.elem0.loc54: %AdaptStruct = tuple_access %c.ref, element0
// CHECK:STDOUT:   assign %d.var, <error>
// CHECK:STDOUT:   %.loc54_27.1: type = splice_block %.loc54_27.3 [concrete = constants.%tuple.type.7fb] {
// CHECK:STDOUT:     %AdaptStruct.ref.loc54: type = name_ref AdaptStruct, file.%AdaptStruct.decl [concrete = constants.%AdaptStruct]
// CHECK:STDOUT:     %u32.loc54: type = type_literal constants.%u32 [concrete = constants.%u32]
// CHECK:STDOUT:     %.loc54_27.2: %tuple.type.315 = tuple_literal (%AdaptStruct.ref.loc54, %u32.loc54) [concrete = constants.%tuple.b01]
// CHECK:STDOUT:     %.loc54_27.3: type = converted %.loc54_27.2, constants.%tuple.type.7fb [concrete = constants.%tuple.type.7fb]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d: ref %tuple.type.7fb = wrapper_binding d, %d.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %d.patt: %pattern_type.c91 = ref_binding_pattern d [concrete = constants.%d.patt]
// CHECK:STDOUT:     %d.var_patt: %pattern_type.c91 = var_pattern %d.patt [concrete = constants.%d.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %d.ref: ref %tuple.type.7fb = name_ref d, %d
// CHECK:STDOUT:   %tuple.elem0.loc68: ref %AdaptStruct = tuple_access %d.ref, element0
// CHECK:STDOUT:   %.loc68: %AdaptStruct = acquire_value %tuple.elem0.loc68
// CHECK:STDOUT:   return <error> to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc54_3.1(%self.param: ref %u32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc54_3.2(%self.param: ref %u32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc54_3.3(%self.param: ref %tuple.type.7fb) = "no_op";
// CHECK:STDOUT:
