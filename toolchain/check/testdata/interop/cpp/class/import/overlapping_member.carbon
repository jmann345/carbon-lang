// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/overlapping_member.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/overlapping_member.carbon

// --- records.h

struct Tag {};

inline int made = 0;
inline Tag MakeTag() {
  ++made;
  return {};
}

struct alignas(16) Holder {
  [[no_unique_address]] Tag tag = MakeTag();
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
static_assert(sizeof(Holder) == 16 && alignof(Holder) == 16);

inline Holder MakeHolder() { return {}; }

// --- factory.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Tag really is fieldless.
fn Empty() -> Cpp.Tag {
  return {};
}

// C++ initializes the member. Its presence must survive import even
// though Clang classifies Holder as empty.
fn Pair() -> array(Cpp.Holder, 2) {
  return (Cpp.MakeHolder(), Cpp.MakeHolder());
}

fn Member(p: Cpp.Holder*) -> Cpp.Tag* {
  //@dump-sem-ir-begin
  return &p->tag;
  //@dump-sem-ir-end
}

// --- fail_empty_braces.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Treating Holder as fieldless would silently skip MakeTag().
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_empty_braces.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused holder: Cpp.Holder = {};
  // CHECK:STDERR:        ·   ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Holder`
  // CHECK:STDERR:        ·       ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused holder: Cpp.Holder = {};
}

// --- fail_named_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// A named initializer is supported for a C++ union, but Holder is a
// non-union aggregate with a field.
fn F(tag: Cpp.Tag) {
  // CHECK:STDERR:        ╭─┤ fail_named_member.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused holder: Cpp.Holder = {.tag = tag};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{.tag: Cpp.Tag}` to
  // CHECK:STDERR:        ·      ┃        `Cpp.Holder`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused holder: Cpp.Holder = {.tag = tag};
}

// CHECK:STDOUT: --- factory.carbon = $factory
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Tag: type = class_type @Tag [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Holder.elem: type = unbound_element_type %Holder, %Tag [concrete]
// CHECK:STDOUT:   %ptr.faa: type = ptr_type %Holder [concrete]
// CHECK:STDOUT:   %ptr.1ce: type = ptr_type %Tag [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.9bb: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%Tag) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %ptr.1ce, (%Copy.impl_witness.9bb) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.54b: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.646: type = fn_type_with_self_type %Copy.WithSelf.Op.type.54b, %Copy.facet [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.d56: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Tag) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.ac4: %ptr.as.Copy.impl.Op.type.d56 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.ac4, @ptr.as.Copy.impl.Op(%Tag) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Member(%p.param: %ptr.faa) -> out %return.param: %ptr.1ce {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.faa = name_ref p, %p
// CHECK:STDOUT:   %.loc19_12.1: ref %Holder = deref %p.ref
// CHECK:STDOUT:   %tag.ref: %Holder.elem = name_ref tag, @Holder.%field_decl [concrete = @Holder.%field_decl]
// CHECK:STDOUT:   %.loc19_12.2: ref %Tag = class_element_access %.loc19_12.1, element0
// CHECK:STDOUT:   %addr: %ptr.1ce = addr_of %.loc19_12.2
// CHECK:STDOUT:   %impl.elem0: %.646 = impl_witness_access constants.%Copy.impl_witness.9bb, element0 [concrete = constants.%ptr.as.Copy.impl.Op.ac4]
// CHECK:STDOUT:   %bound_method.loc19_10.1: <bound method> = bound_method %addr, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%Tag) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_10.2: <bound method> = bound_method %addr, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.1ce = call %bound_method.loc19_10.2(%addr)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
