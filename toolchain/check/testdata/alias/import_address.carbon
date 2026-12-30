// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// EXTRA-ARGS: --dump-sem-ir-ranges=only
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/alias/import_address.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/alias/import_address.carbon

// --- owner.carbon

library "[[@TEST_NAME]]";

var n: i32 = 11;
var other: i32 = 11;
alias Original = &n;

class Tag(unused P: i32*) {}

fn MakeTag() -> Tag(Original) { return {}; }

fn Read(generic P: i32*) -> i32 {
  //@dump-sem-ir-begin
  alias Target = P;
  return *Target;
  //@dump-sem-ir-end
}

// --- relay.carbon

library "[[@TEST_NAME]]";

import library "owner";

alias Forwarded = Original;
alias Again = &n;

// --- same_address.carbon

library "[[@TEST_NAME]]";

import library "owner";
import library "relay";

// Rebuilding the address in the relay must give the same generic type
// as taking it in the owner. A forwarded alias also works as an argument.
fn Use() -> i32 {
  //@dump-sem-ir-begin
  var unused same: Tag(Again) = MakeTag();
  return Read(Forwarded);
  //@dump-sem-ir-end
}

// --- fail_distinct_address.carbon

library "[[@TEST_NAME]]";

import library "owner";

// Equal initial values do not make the addresses interchangeable.
overload fn Different(x: Tag(&other));
overload fn Different(x: bool);
// CHECK:STDERR:        ╭─┤ fail_distinct_address.carbon:[[@LINE+16]]:12
// CHECK:STDERR:        │ overload fn Different(x: Tag(&other));
// CHECK:STDERR:        · ────────┬─────────────────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        │ overload fn Different(x: bool);
// CHECK:STDERR:        · ────────┬──────────────────────
// CHECK:STDERR:        ·         ╰──┤ candidate has a parameter its argument cannot implicitly convert to
// CHECK:STDERR:        ·            │ [OverloadCandidateRejected]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Use() { Different(MakeTag()); }
// CHECK:STDERR:        ·            ━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: no member of overload set `Different` accepts this call
// CHECK:STDERR:        ·                 ┃        [OverloadNoMatch]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use() { Different(MakeTag()); }

// CHECK:STDOUT: --- owner.carbon = $owner
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %P.patt.c8f5a6.2: %pattern_type.7dc = symbolic_binding_pattern P, 0 [symbolic]
// CHECK:STDOUT:   %P.297aeb.2: %ptr.a17 = symbolic_binding P, 0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Read(%P.loc12_18.2: %ptr.a17) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc14: %ptr.a17 = specific_constant %P.loc12_18.2, @Read(constants.%P.297aeb.2) [symbolic = %P.loc12_18.1 (constants.%P.297aeb.2)]
// CHECK:STDOUT:     %P.ref: %ptr.a17 = name_ref P, %.loc14 [symbolic = %P.loc12_18.1 (constants.%P.297aeb.2)]
// CHECK:STDOUT:     %Target: %ptr.a17 = alias_binding Target, %P.ref [symbolic = %P.loc12_18.1 (constants.%P.297aeb.2)]
// CHECK:STDOUT:     %Target.ref: %ptr.a17 = name_ref Target, %Target [symbolic = %P.loc12_18.1 (constants.%P.297aeb.2)]
// CHECK:STDOUT:     %.loc15_10.1: ref %i32 = deref %Target.ref
// CHECK:STDOUT:     %.loc15_10.2: %i32 = acquire_value %.loc15_10.1
// CHECK:STDOUT:     %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc15_10.1: <bound method> = bound_method %.loc15_10.2, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc15_10.2: <bound method> = bound_method %.loc15_10.2, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc15_10.2(%.loc15_10.2)
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Read(constants.%P.297aeb.2) {
// CHECK:STDOUT:   %P.patt.loc12_18.2 => constants.%P.patt.c8f5a6.2
// CHECK:STDOUT:   %P.loc12_18.1 => constants.%P.297aeb.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- same_address.carbon = $same_address
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Tag.type: type = parameterized_class_name_type @Tag [concrete]
// CHECK:STDOUT:   %Tag.generic: %Tag.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete]
// CHECK:STDOUT:   %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete]
// CHECK:STDOUT:   %addr: %ptr.a17 = addr_of imports.%n.var [concrete]
// CHECK:STDOUT:   %Tag.1b3: type = class_type @Tag, @Tag(%addr) [concrete]
// CHECK:STDOUT:   %pattern_type.8f0: type = pattern_type %Tag.1b3 [concrete]
// CHECK:STDOUT:   %same.patt: %pattern_type.8f0 = ref_binding_pattern same [concrete]
// CHECK:STDOUT:   %same.var_patt: %pattern_type.8f0 = var_pattern %same.patt [concrete]
// CHECK:STDOUT:   %MakeTag.type: type = fn_type @MakeTag [concrete]
// CHECK:STDOUT:   %MakeTag: %MakeTag.type = struct_value () [concrete]
// CHECK:STDOUT:   %Read.type: type = fn_type @Read [concrete]
// CHECK:STDOUT:   %Read: %Read.type = struct_value () [concrete]
// CHECK:STDOUT:   %Read.specific_fn: <specific function> = specific_function %Read, @Read(%addr) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Tag: %Tag.type = import_ref Main//owner, Tag, loaded [concrete = constants.%Tag.generic]
// CHECK:STDOUT:   %Main.MakeTag: %MakeTag.type = import_ref Main//owner, MakeTag, loaded [concrete = constants.%MakeTag]
// CHECK:STDOUT:   %Main.Read: %Read.type = import_ref Main//owner, Read, loaded [concrete = constants.%Read]
// CHECK:STDOUT:   %Main.Forwarded: %ptr.a17 = import_ref Main//relay, Forwarded, loaded [concrete = constants.%addr]
// CHECK:STDOUT:   %Main.Again: %ptr.a17 = import_ref Main//relay, Again, loaded [concrete = constants.%addr]
// CHECK:STDOUT:   %Main.import_ref.204: %pattern_type.d94 = import_ref Main//owner, loc4_1, loaded [concrete = constants.%n.var_patt]
// CHECK:STDOUT:   %n.var: ref %i32 = var_storage %Main.import_ref.204 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %same.var: ref %Tag.1b3 = var_storage %same.var_patt
// CHECK:STDOUT:   %MakeTag.ref: %MakeTag.type = name_ref MakeTag, imports.%Main.MakeTag [concrete = constants.%MakeTag]
// CHECK:STDOUT:   %.loc11_3: ref %Tag.1b3 = splice_block %same.var {}
// CHECK:STDOUT:   %MakeTag.call: init %Tag.1b3 to %.loc11_3 = call %MakeTag.ref()
// CHECK:STDOUT:   assign %same.var, %MakeTag.call
// CHECK:STDOUT:   %.loc11_29: type = splice_block %Tag [concrete = constants.%Tag.1b3] {
// CHECK:STDOUT:     %Tag.ref: %Tag.type = name_ref Tag, imports.%Main.Tag [concrete = constants.%Tag.generic]
// CHECK:STDOUT:     %Again.ref: %ptr.a17 = name_ref Again, imports.%Main.Again [concrete = constants.%addr]
// CHECK:STDOUT:     %Tag: type = class_type @Tag, @Tag(constants.%addr) [concrete = constants.%Tag.1b3]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %same: ref %Tag.1b3 = wrapper_binding same, %same.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %same.patt: %pattern_type.8f0 = ref_binding_pattern same [concrete = constants.%same.patt]
// CHECK:STDOUT:     %same.var_patt: %pattern_type.8f0 = var_pattern %same.patt [concrete = constants.%same.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Read.ref: %Read.type = name_ref Read, imports.%Main.Read [concrete = constants.%Read]
// CHECK:STDOUT:   %Forwarded.ref: %ptr.a17 = name_ref Forwarded, imports.%Main.Forwarded [concrete = constants.%addr]
// CHECK:STDOUT:   %Read.specific_fn: <specific function> = specific_function %Read.ref, @Read(constants.%addr) [concrete = constants.%Read.specific_fn]
// CHECK:STDOUT:   %Read.call: init %i32 = call %Read.specific_fn()
// CHECK:STDOUT:   return %Read.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %Tag.1b3) = "no_op";
// CHECK:STDOUT:
