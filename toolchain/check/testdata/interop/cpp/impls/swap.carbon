// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/swap.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/swap.carbon

// --- swap_valid.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace ext {
struct AdlBox {
  int n;
};
void swap(AdlBox& a, AdlBox& b);

class FriendBox {
  int n;
  friend void swap(FriendBox& a, FriendBox& b);
};

struct MemberBox {
  int n;
  void swap(MemberBox& other);
};

template <typename T>
struct Pair {
  T x;
};
template <typename T>
void swap(Pair<T>& a, Pair<T>& b);
using IntPair = Pair<int>;

enum class Tag { A, B };
void swap(Tag& a, Tag& b);
}  // namespace ext
''';

class CarbonBox {
  var n: i32;
  impl as Core.Swap {
    fn Op(ref self, ref other: Self) {
      let t: i32 = self.n;
      self.n = other.n;
      other.n = t;
    }
  }
}

fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  //@dump-sem-ir-begin
  a.(Core.Swap.Op)(ref b);
  //@dump-sem-ir-end
}

fn TestValid(
    ref a1: Cpp.ext.AdlBox, ref a2: Cpp.ext.AdlBox,
    ref fr1: Cpp.ext.FriendBox, ref fr2: Cpp.ext.FriendBox,
    ref m1: Cpp.ext.MemberBox, ref m2: Cpp.ext.MemberBox,
    ref p1: Cpp.ext.IntPair, ref p2: Cpp.ext.IntPair,
    ref t1: Cpp.ext.Tag, ref t2: Cpp.ext.Tag,
    ref c1: CarbonBox, ref c2: CarbonBox) {
  //@dump-sem-ir-begin
  SwapPair(ref a1, ref a2);
  SwapPair(ref fr1, ref fr2);
  SwapPair(ref m1, ref m2);
  SwapPair(ref p1, ref p2);
  SwapPair(ref t1, ref t2);
  SwapPair(ref c1, ref c2);
  //@dump-sem-ir-end
}

// --- fail_no_swap.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
namespace ext {
struct NoSwap { int n; };

struct NonVoidSwap { int n; };
int swap(NonVoidSwap& a, NonVoidSwap& b);

class PrivateMemberSwap {
  void swap(PrivateMemberSwap& other);
};

struct DeletedAdlSwap { int n; };
void swap(DeletedAdlSwap& a, DeletedAdlSwap& b) = delete;
}  // namespace ext
''';

fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  a.(Core.Swap.Op)(ref b);
}

fn TestInvalid(
    ref no1: Cpp.ext.NoSwap, ref no2: Cpp.ext.NoSwap,
    ref nv1: Cpp.ext.NonVoidSwap, ref nv2: Cpp.ext.NonVoidSwap,
    ref pr1: Cpp.ext.PrivateMemberSwap, ref pr2: Cpp.ext.PrivateMemberSwap,
    ref dl1: Cpp.ext.DeletedAdlSwap, ref dl2: Cpp.ext.DeletedAdlSwap) {
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE+7]]:3: error: cannot convert type `Cpp.ext.NoSwap` into type implementing `Core.Swap` [ConversionFailureTypeToFacet]
  // CHECK:STDERR:   SwapPair(ref no1, ref no2);
  // CHECK:STDERR:   ^~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-12]]:1: note: while deducing parameters of generic declared here [DeductionGenericHere]
  // CHECK:STDERR: fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR: ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR:
  SwapPair(ref no1, ref no2);
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE+7]]:3: error: cannot convert type `Cpp.ext.NonVoidSwap` into type implementing `Core.Swap` [ConversionFailureTypeToFacet]
  // CHECK:STDERR:   SwapPair(ref nv1, ref nv2);
  // CHECK:STDERR:   ^~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-20]]:1: note: while deducing parameters of generic declared here [DeductionGenericHere]
  // CHECK:STDERR: fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR: ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR:
  SwapPair(ref nv1, ref nv2);
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE+20]]:3: error: cannot access private member `swap` of type `Cpp.ext.PrivateMemberSwap` [ClassInvalidMemberAccess]
  // CHECK:STDERR:   SwapPair(ref pr1, ref pr2);
  // CHECK:STDERR:   ^~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-36]]:8: note: declared here [ClassMemberDeclaration]
  // CHECK:STDERR:   void swap(PrivateMemberSwap& other);
  // CHECK:STDERR:        ^
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-31]]:1: note: while deducing parameters of generic declared here [DeductionGenericHere]
  // CHECK:STDERR: fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR: ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR:
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE+10]]:28: error: 'swap' is a private member of 'ext::PrivateMemberSwap' [CppInteropParseError]
  // CHECK:STDERR:    65 |   SwapPair(ref pr1, ref pr2);
  // CHECK:STDERR:       |                            ^
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-46]]:8: note: implicitly declared private here [CppInteropParseNote]
  // CHECK:STDERR:    12 |   void swap(PrivateMemberSwap& other);
  // CHECK:STDERR:       |        ^
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-41]]:1: note: while deducing parameters of generic declared here [DeductionGenericHere]
  // CHECK:STDERR: fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR: ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR:
  SwapPair(ref pr1, ref pr2);
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE+13]]:28: error: call to deleted function 'swap' [CppInteropParseError]
  // CHECK:STDERR:    79 |   SwapPair(ref dl1, ref dl2);
  // CHECK:STDERR:       |                            ^
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-53]]:6: note: candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:    16 | void swap(DeletedAdlSwap& a, DeletedAdlSwap& b) = delete;
  // CHECK:STDERR:       |      ^
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-63]]:5: note: candidate function not viable: no known conversion from 'ext::DeletedAdlSwap' to 'NonVoidSwap &' for 1st argument [CppInteropParseNote]
  // CHECK:STDERR:     9 | int swap(NonVoidSwap& a, NonVoidSwap& b);
  // CHECK:STDERR:       |     ^    ~~~~~~~~~~~~~~
  // CHECK:STDERR: fail_no_swap.carbon:[[@LINE-55]]:1: note: while deducing parameters of generic declared here [DeductionGenericHere]
  // CHECK:STDERR: fn SwapPair[T: Core.Swap](ref a: T, ref b: T) {
  // CHECK:STDERR: ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR:
  SwapPair(ref dl1, ref dl2);
}

// CHECK:STDOUT: --- swap_valid.carbon
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %CarbonBox: type = class_type @CarbonBox [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = generic_class_type @Int [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Swap.type: type = facet_type <@Swap> [concrete]
// CHECK:STDOUT:   %Self.14d: %Swap.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.8d7933.1: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Self.14d) [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.7a8bec.1: %Swap.WithSelf.Op.type.8d7933.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Swap.impl_witness: <witness> = impl_witness @CarbonBox.as.Swap.impl.%Swap.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.c10: type = pattern_type %CarbonBox [concrete]
// CHECK:STDOUT:   %CarbonBox.as.Swap.impl.Op.type: type = fn_type @CarbonBox.as.Swap.impl.Op [concrete]
// CHECK:STDOUT:   %CarbonBox.as.Swap.impl.Op: %CarbonBox.as.Swap.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Swap.facet.64e: %Swap.type = facet_value %CarbonBox, (%Swap.impl_witness) [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.996: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.64e) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.cdf: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.2cf: type = pattern_type %Swap.type [concrete]
// CHECK:STDOUT:   %T.patt.54b: %pattern_type.2cf = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.14d: %Swap.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.909: type = facet_access_type %T.14d [symbolic]
// CHECK:STDOUT:   %pattern_type.234132.2: type = pattern_type %T.as_type.909 [symbolic]
// CHECK:STDOUT:   %a.param_patt.d30: %pattern_type.234132.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.904: %pattern_type.234132.2 = wrapper_binding_pattern a, %a.param_patt.d30 [symbolic]
// CHECK:STDOUT:   %b.param_patt.1e2: %pattern_type.234132.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.b3e: %pattern_type.234132.2 = wrapper_binding_pattern b, %b.param_patt.1e2 [symbolic]
// CHECK:STDOUT:   %SwapPair.type: type = fn_type @SwapPair [concrete]
// CHECK:STDOUT:   %SwapPair: %SwapPair.type = struct_value () [concrete]
// CHECK:STDOUT:   %Swap.assoc_type: type = assoc_entity_type @Swap [concrete]
// CHECK:STDOUT:   %assoc0.c21: %Swap.assoc_type = assoc_entity element0, imports.%Core.import_ref.ba2 [concrete]
// CHECK:STDOUT:   %Swap.lookup_impl_witness: <witness> = lookup_impl_witness %T.14d, @Swap [symbolic]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.8d7933.2: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%T.14d) [symbolic]
// CHECK:STDOUT:   %.895: type = fn_type_with_self_type %Swap.WithSelf.Op.type.8d7933.2, %T.14d [symbolic]
// CHECK:STDOUT:   %impl.elem0.5cf: %.895 = impl_witness_access %Swap.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.0ec: <specific function> = specific_impl_function %impl.elem0.5cf, @Swap.WithSelf.Op(%T.14d) [symbolic]
// CHECK:STDOUT:   %AdlBox: type = class_type @AdlBox [concrete]
// CHECK:STDOUT:   %pattern_type.5f4: type = pattern_type %AdlBox [concrete]
// CHECK:STDOUT:   %FriendBox: type = class_type @FriendBox [concrete]
// CHECK:STDOUT:   %pattern_type.4b6: type = pattern_type %FriendBox [concrete]
// CHECK:STDOUT:   %MemberBox: type = class_type @MemberBox [concrete]
// CHECK:STDOUT:   %pattern_type.02f: type = pattern_type %MemberBox [concrete]
// CHECK:STDOUT:   %Pair: type = class_type @Pair [concrete]
// CHECK:STDOUT:   %pattern_type.8db: type = pattern_type %Pair [concrete]
// CHECK:STDOUT:   %Tag: type = class_type @Tag [concrete]
// CHECK:STDOUT:   %pattern_type.85d: type = pattern_type %Tag [concrete]
// CHECK:STDOUT:   %.0ca4e8.1: type = custom_layout_type {size=4, align=4, .n@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.e82bed.1: <witness> = complete_type_witness %.0ca4e8.1 [concrete]
// CHECK:STDOUT:   %.0ca4e8.2: type = custom_layout_type {size=4, align=4, .n@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.e82bed.2: <witness> = complete_type_witness %.0ca4e8.2 [concrete]
// CHECK:STDOUT:   %.0ca4e8.3: type = custom_layout_type {size=4, align=4, .n@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.e82bed.3: <witness> = complete_type_witness %.0ca4e8.3 [concrete]
// CHECK:STDOUT:   %.863: type = custom_layout_type {size=4, align=4, .x@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.2c5: <witness> = complete_type_witness %.863 [concrete]
// CHECK:STDOUT:   %a.param_patt.37e: %pattern_type.5f4 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.a2f: %pattern_type.5f4 = wrapper_binding_pattern a, %a.param_patt.37e [concrete]
// CHECK:STDOUT:   %b.param_patt.5a8: %pattern_type.5f4 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3b2: %pattern_type.5f4 = wrapper_binding_pattern b, %b.param_patt.5a8 [concrete]
// CHECK:STDOUT:   %Op.type.f51e3b.1: type = fn_type @Op.1 [concrete]
// CHECK:STDOUT:   %Op.737d00.1: %Op.type.f51e3b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ce4e20.1: <witness> = custom_witness (%Op.737d00.1), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.d15: %Swap.type = facet_value %AdlBox, (%custom_witness.ce4e20.1) [concrete]
// CHECK:STDOUT:   %SwapPair.specific_fn.92d: <specific function> = specific_function %SwapPair, @SwapPair(%Swap.facet.d15) [concrete]
// CHECK:STDOUT:   %a.param_patt.837: %pattern_type.4b6 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.5d3: %pattern_type.4b6 = wrapper_binding_pattern a, %a.param_patt.837 [concrete]
// CHECK:STDOUT:   %b.param_patt.c15: %pattern_type.4b6 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.1d2: %pattern_type.4b6 = wrapper_binding_pattern b, %b.param_patt.c15 [concrete]
// CHECK:STDOUT:   %Op.type.f51e3b.2: type = fn_type @Op.2 [concrete]
// CHECK:STDOUT:   %Op.737d00.2: %Op.type.f51e3b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ce4e20.2: <witness> = custom_witness (%Op.737d00.2), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.d6a: %Swap.type = facet_value %FriendBox, (%custom_witness.ce4e20.2) [concrete]
// CHECK:STDOUT:   %SwapPair.specific_fn.895: <specific function> = specific_function %SwapPair, @SwapPair(%Swap.facet.d6a) [concrete]
// CHECK:STDOUT:   %MemberBox.Op.type: type = fn_type @MemberBox.Op [concrete]
// CHECK:STDOUT:   %MemberBox.Op: %MemberBox.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.4aa: <witness> = custom_witness (%MemberBox.Op), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.36b: %Swap.type = facet_value %MemberBox, (%custom_witness.4aa) [concrete]
// CHECK:STDOUT:   %a.param_patt.573: %pattern_type.02f = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.fc4: %pattern_type.02f = wrapper_binding_pattern a, %a.param_patt.573 [concrete]
// CHECK:STDOUT:   %b.param_patt.194: %pattern_type.02f = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.bfa: %pattern_type.02f = wrapper_binding_pattern b, %b.param_patt.194 [concrete]
// CHECK:STDOUT:   %SwapPair.specific_fn.f03: <specific function> = specific_function %SwapPair, @SwapPair(%Swap.facet.36b) [concrete]
// CHECK:STDOUT:   %a.param_patt.420: %pattern_type.8db = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.446: %pattern_type.8db = wrapper_binding_pattern a, %a.param_patt.420 [concrete]
// CHECK:STDOUT:   %b.param_patt.7ea: %pattern_type.8db = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.6d8: %pattern_type.8db = wrapper_binding_pattern b, %b.param_patt.7ea [concrete]
// CHECK:STDOUT:   %Op.type.f51e3b.3: type = fn_type @Op.3 [concrete]
// CHECK:STDOUT:   %Op.737d00.3: %Op.type.f51e3b.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ce4e20.3: <witness> = custom_witness (%Op.737d00.3), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.f1a: %Swap.type = facet_value %Pair, (%custom_witness.ce4e20.3) [concrete]
// CHECK:STDOUT:   %SwapPair.specific_fn.fa6: <specific function> = specific_function %SwapPair, @SwapPair(%Swap.facet.f1a) [concrete]
// CHECK:STDOUT:   %a.param_patt.d91: %pattern_type.85d = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.c1c: %pattern_type.85d = wrapper_binding_pattern a, %a.param_patt.d91 [concrete]
// CHECK:STDOUT:   %b.param_patt.e59: %pattern_type.85d = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.113: %pattern_type.85d = wrapper_binding_pattern b, %b.param_patt.e59 [concrete]
// CHECK:STDOUT:   %Op.type.f51e3b.4: type = fn_type @Op.4 [concrete]
// CHECK:STDOUT:   %Op.737d00.4: %Op.type.f51e3b.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.ce4e20.4: <witness> = custom_witness (%Op.737d00.4), @Swap [concrete]
// CHECK:STDOUT:   %Swap.facet.f40: %Swap.type = facet_value %Tag, (%custom_witness.ce4e20.4) [concrete]
// CHECK:STDOUT:   %SwapPair.specific_fn.6de: <specific function> = specific_function %SwapPair, @SwapPair(%Swap.facet.f40) [concrete]
// CHECK:STDOUT:   %a.param_patt.48c: %pattern_type.c10 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.354: %pattern_type.c10 = wrapper_binding_pattern a, %a.param_patt.48c [concrete]
// CHECK:STDOUT:   %b.param_patt.324: %pattern_type.c10 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.3bc: %pattern_type.c10 = wrapper_binding_pattern b, %b.param_patt.324 [concrete]
// CHECK:STDOUT:   %SwapPair.specific_fn.bfc: <specific function> = specific_function %SwapPair, @SwapPair(%Swap.facet.64e) [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.129: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.d15) [concrete]
// CHECK:STDOUT:   %.144: type = fn_type_with_self_type %Swap.WithSelf.Op.type.129, %Swap.facet.d15 [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.212: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.d6a) [concrete]
// CHECK:STDOUT:   %.f24: type = fn_type_with_self_type %Swap.WithSelf.Op.type.212, %Swap.facet.d6a [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.115: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.36b) [concrete]
// CHECK:STDOUT:   %.288: type = fn_type_with_self_type %Swap.WithSelf.Op.type.115, %Swap.facet.36b [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.f04: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.f1a) [concrete]
// CHECK:STDOUT:   %.40a: type = fn_type_with_self_type %Swap.WithSelf.Op.type.f04, %Swap.facet.f1a [concrete]
// CHECK:STDOUT:   %Swap.WithSelf.Op.type.581: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%Swap.facet.f40) [concrete]
// CHECK:STDOUT:   %.38c: type = fn_type_with_self_type %Swap.WithSelf.Op.type.581, %Swap.facet.f40 [concrete]
// CHECK:STDOUT:   %.aaf: type = fn_type_with_self_type %Swap.WithSelf.Op.type.996, %Swap.facet.64e [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .Swap = %Core.Swap
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.Swap: type = import_ref Core//prelude/swap, Swap, loaded [concrete = constants.%Swap.type]
// CHECK:STDOUT:   %Core.import_ref.2bf: %Swap.assoc_type = import_ref Core//prelude/swap, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.c21]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.ba2: @Swap.WithSelf.%Swap.WithSelf.Op.type (%Swap.WithSelf.Op.type.8d7933.1) = import_ref Core//prelude/swap, loc{{\d+_\d+}}, loaded [symbolic = @Swap.WithSelf.%Swap.WithSelf.Op (constants.%Swap.WithSelf.Op.7a8bec.1)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @SwapPair(%T.loc45_14.2: %Swap.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.WithSelf.Op.type: type = fn_type @Swap.WithSelf.Op, @Swap.WithSelf(%T.loc45_14.1) [symbolic = %Swap.WithSelf.Op.type (constants.%Swap.WithSelf.Op.type.8d7933.2)]
// CHECK:STDOUT:   %.loc47_4: type = fn_type_with_self_type %Swap.WithSelf.Op.type, %T.loc45_14.1 [symbolic = %.loc47_4 (constants.%.895)]
// CHECK:STDOUT:   %Swap.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc45_14.1, @Swap [symbolic = %Swap.lookup_impl_witness (constants.%Swap.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc47_4.2: @SwapPair.%.loc47_4 (%.895) = impl_witness_access %Swap.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc47_4.2 (constants.%impl.elem0.5cf)]
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2: <specific function> = specific_impl_function %impl.elem0.loc47_4.2, @Swap.WithSelf.Op(%T.loc45_14.1) [symbolic = %specific_impl_fn.loc47_4.2 (constants.%specific_impl_fn.0ec)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @SwapPair.%T.as_type.loc45_34.1 (%T.as_type.909), %b.param: ref @SwapPair.%T.as_type.loc45_34.1 (%T.as_type.909)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.ref: ref @SwapPair.%T.as_type.loc45_34.1 (%T.as_type.909) = name_ref a, %a
// CHECK:STDOUT:     %Core.ref.loc47: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:     %Swap.ref.loc47: type = name_ref Swap, imports.%Core.Swap [concrete = constants.%Swap.type]
// CHECK:STDOUT:     %Op.ref: %Swap.assoc_type = name_ref Op, imports.%Core.import_ref.2bf [concrete = constants.%assoc0.c21]
// CHECK:STDOUT:     %impl.elem0.loc47_4.1: @SwapPair.%.loc47_4 (%.895) = impl_witness_access constants.%Swap.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc47_4.2 (constants.%impl.elem0.5cf)]
// CHECK:STDOUT:     %bound_method.loc47_4: <bound method> = bound_method %a.ref, %impl.elem0.loc47_4.1
// CHECK:STDOUT:     %b.ref: ref @SwapPair.%T.as_type.loc45_34.1 (%T.as_type.909) = name_ref b, %b
// CHECK:STDOUT:     %.loc47_20: @SwapPair.%T.as_type.loc45_34.1 (%T.as_type.909) = ref_tag %b.ref
// CHECK:STDOUT:     %.loc47_25.1: %Swap.type = converted constants.%T.as_type.909, constants.%T.14d [symbolic = %T.loc45_14.1 (constants.%T.14d)]
// CHECK:STDOUT:     %.loc47_25.2: %Swap.type = converted constants.%T.as_type.909, constants.%T.14d [symbolic = %T.loc45_14.1 (constants.%T.14d)]
// CHECK:STDOUT:     %.loc47_25.3: %Swap.type = converted constants.%T.as_type.909, constants.%T.14d [symbolic = %T.loc45_14.1 (constants.%T.14d)]
// CHECK:STDOUT:     %.loc47_25.4: %Swap.type = converted constants.%T.as_type.909, constants.%T.14d [symbolic = %T.loc45_14.1 (constants.%T.14d)]
// CHECK:STDOUT:     %specific_impl_fn.loc47_4.1: <specific function> = specific_impl_function %impl.elem0.loc47_4.1, @Swap.WithSelf.Op(constants.%T.14d) [symbolic = %specific_impl_fn.loc47_4.2 (constants.%specific_impl_fn.0ec)]
// CHECK:STDOUT:     %bound_method.loc47_25: <bound method> = bound_method %a.ref, %specific_impl_fn.loc47_4.1
// CHECK:STDOUT:     %Swap.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc47_25(%a.ref, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestValid(%a1.param: ref %AdlBox, %a2.param: ref %AdlBox, %fr1.param: ref %FriendBox, %fr2.param: ref %FriendBox, %m1.param: ref %MemberBox, %m2.param: ref %MemberBox, %p1.param: ref %Pair, %p2.param: ref %Pair, %t1.param: ref %Tag, %t2.param: ref %Tag, %c1.param: ref %CarbonBox, %c2.param: ref %CarbonBox) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %SwapPair.ref.loc59: %SwapPair.type = name_ref SwapPair, file.%SwapPair.decl [concrete = constants.%SwapPair]
// CHECK:STDOUT:   %a1.ref: ref %AdlBox = name_ref a1, %a1
// CHECK:STDOUT:   %.loc59_12: %AdlBox = ref_tag %a1.ref
// CHECK:STDOUT:   %a2.ref: ref %AdlBox = name_ref a2, %a2
// CHECK:STDOUT:   %.loc59_20: %AdlBox = ref_tag %a2.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.facet.loc59_26.1: %Swap.type = facet_value constants.%AdlBox, (constants.%custom_witness.ce4e20.1) [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %.loc59_26.1: %Swap.type = converted constants.%AdlBox, %Swap.facet.loc59_26.1 [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %Swap.facet.loc59_26.2: %Swap.type = facet_value constants.%AdlBox, (constants.%custom_witness.ce4e20.1) [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %.loc59_26.2: %Swap.type = converted constants.%AdlBox, %Swap.facet.loc59_26.2 [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %Swap.facet.loc59_26.3: %Swap.type = facet_value constants.%AdlBox, (constants.%custom_witness.ce4e20.1) [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %.loc59_26.3: %Swap.type = converted constants.%AdlBox, %Swap.facet.loc59_26.3 [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %Swap.facet.loc59_26.4: %Swap.type = facet_value constants.%AdlBox, (constants.%custom_witness.ce4e20.1) [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %.loc59_26.4: %Swap.type = converted constants.%AdlBox, %Swap.facet.loc59_26.4 [concrete = constants.%Swap.facet.d15]
// CHECK:STDOUT:   %SwapPair.specific_fn.loc59: <specific function> = specific_function %SwapPair.ref.loc59, @SwapPair(constants.%Swap.facet.d15) [concrete = constants.%SwapPair.specific_fn.92d]
// CHECK:STDOUT:   %SwapPair.call.loc59: init %empty_tuple.type = call %SwapPair.specific_fn.loc59(%a1.ref, %a2.ref)
// CHECK:STDOUT:   %SwapPair.ref.loc60: %SwapPair.type = name_ref SwapPair, file.%SwapPair.decl [concrete = constants.%SwapPair]
// CHECK:STDOUT:   %fr1.ref: ref %FriendBox = name_ref fr1, %fr1
// CHECK:STDOUT:   %.loc60_12: %FriendBox = ref_tag %fr1.ref
// CHECK:STDOUT:   %fr2.ref: ref %FriendBox = name_ref fr2, %fr2
// CHECK:STDOUT:   %.loc60_21: %FriendBox = ref_tag %fr2.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.facet.loc60_28.1: %Swap.type = facet_value constants.%FriendBox, (constants.%custom_witness.ce4e20.2) [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %.loc60_28.1: %Swap.type = converted constants.%FriendBox, %Swap.facet.loc60_28.1 [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %Swap.facet.loc60_28.2: %Swap.type = facet_value constants.%FriendBox, (constants.%custom_witness.ce4e20.2) [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %.loc60_28.2: %Swap.type = converted constants.%FriendBox, %Swap.facet.loc60_28.2 [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %Swap.facet.loc60_28.3: %Swap.type = facet_value constants.%FriendBox, (constants.%custom_witness.ce4e20.2) [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %.loc60_28.3: %Swap.type = converted constants.%FriendBox, %Swap.facet.loc60_28.3 [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %Swap.facet.loc60_28.4: %Swap.type = facet_value constants.%FriendBox, (constants.%custom_witness.ce4e20.2) [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %.loc60_28.4: %Swap.type = converted constants.%FriendBox, %Swap.facet.loc60_28.4 [concrete = constants.%Swap.facet.d6a]
// CHECK:STDOUT:   %SwapPair.specific_fn.loc60: <specific function> = specific_function %SwapPair.ref.loc60, @SwapPair(constants.%Swap.facet.d6a) [concrete = constants.%SwapPair.specific_fn.895]
// CHECK:STDOUT:   %SwapPair.call.loc60: init %empty_tuple.type = call %SwapPair.specific_fn.loc60(%fr1.ref, %fr2.ref)
// CHECK:STDOUT:   %SwapPair.ref.loc61: %SwapPair.type = name_ref SwapPair, file.%SwapPair.decl [concrete = constants.%SwapPair]
// CHECK:STDOUT:   %m1.ref: ref %MemberBox = name_ref m1, %m1
// CHECK:STDOUT:   %.loc61_12: %MemberBox = ref_tag %m1.ref
// CHECK:STDOUT:   %m2.ref: ref %MemberBox = name_ref m2, %m2
// CHECK:STDOUT:   %.loc61_20: %MemberBox = ref_tag %m2.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.facet.loc61_26.1: %Swap.type = facet_value constants.%MemberBox, (constants.%custom_witness.4aa) [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %.loc61_26.1: %Swap.type = converted constants.%MemberBox, %Swap.facet.loc61_26.1 [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %Swap.facet.loc61_26.2: %Swap.type = facet_value constants.%MemberBox, (constants.%custom_witness.4aa) [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %.loc61_26.2: %Swap.type = converted constants.%MemberBox, %Swap.facet.loc61_26.2 [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %Swap.facet.loc61_26.3: %Swap.type = facet_value constants.%MemberBox, (constants.%custom_witness.4aa) [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %.loc61_26.3: %Swap.type = converted constants.%MemberBox, %Swap.facet.loc61_26.3 [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %Swap.facet.loc61_26.4: %Swap.type = facet_value constants.%MemberBox, (constants.%custom_witness.4aa) [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %.loc61_26.4: %Swap.type = converted constants.%MemberBox, %Swap.facet.loc61_26.4 [concrete = constants.%Swap.facet.36b]
// CHECK:STDOUT:   %SwapPair.specific_fn.loc61: <specific function> = specific_function %SwapPair.ref.loc61, @SwapPair(constants.%Swap.facet.36b) [concrete = constants.%SwapPair.specific_fn.f03]
// CHECK:STDOUT:   %SwapPair.call.loc61: init %empty_tuple.type = call %SwapPair.specific_fn.loc61(%m1.ref, %m2.ref)
// CHECK:STDOUT:   %SwapPair.ref.loc62: %SwapPair.type = name_ref SwapPair, file.%SwapPair.decl [concrete = constants.%SwapPair]
// CHECK:STDOUT:   %p1.ref: ref %Pair = name_ref p1, %p1
// CHECK:STDOUT:   %.loc62_12: %Pair = ref_tag %p1.ref
// CHECK:STDOUT:   %p2.ref: ref %Pair = name_ref p2, %p2
// CHECK:STDOUT:   %.loc62_20: %Pair = ref_tag %p2.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.facet.loc62_26.1: %Swap.type = facet_value constants.%Pair, (constants.%custom_witness.ce4e20.3) [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %.loc62_26.1: %Swap.type = converted constants.%Pair, %Swap.facet.loc62_26.1 [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %Swap.facet.loc62_26.2: %Swap.type = facet_value constants.%Pair, (constants.%custom_witness.ce4e20.3) [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %.loc62_26.2: %Swap.type = converted constants.%Pair, %Swap.facet.loc62_26.2 [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %Swap.facet.loc62_26.3: %Swap.type = facet_value constants.%Pair, (constants.%custom_witness.ce4e20.3) [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %.loc62_26.3: %Swap.type = converted constants.%Pair, %Swap.facet.loc62_26.3 [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %Swap.facet.loc62_26.4: %Swap.type = facet_value constants.%Pair, (constants.%custom_witness.ce4e20.3) [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %.loc62_26.4: %Swap.type = converted constants.%Pair, %Swap.facet.loc62_26.4 [concrete = constants.%Swap.facet.f1a]
// CHECK:STDOUT:   %SwapPair.specific_fn.loc62: <specific function> = specific_function %SwapPair.ref.loc62, @SwapPair(constants.%Swap.facet.f1a) [concrete = constants.%SwapPair.specific_fn.fa6]
// CHECK:STDOUT:   %SwapPair.call.loc62: init %empty_tuple.type = call %SwapPair.specific_fn.loc62(%p1.ref, %p2.ref)
// CHECK:STDOUT:   %SwapPair.ref.loc63: %SwapPair.type = name_ref SwapPair, file.%SwapPair.decl [concrete = constants.%SwapPair]
// CHECK:STDOUT:   %t1.ref: ref %Tag = name_ref t1, %t1
// CHECK:STDOUT:   %.loc63_12: %Tag = ref_tag %t1.ref
// CHECK:STDOUT:   %t2.ref: ref %Tag = name_ref t2, %t2
// CHECK:STDOUT:   %.loc63_20: %Tag = ref_tag %t2.ref
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Swap.facet.loc63_26.1: %Swap.type = facet_value constants.%Tag, (constants.%custom_witness.ce4e20.4) [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %.loc63_26.1: %Swap.type = converted constants.%Tag, %Swap.facet.loc63_26.1 [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %Swap.facet.loc63_26.2: %Swap.type = facet_value constants.%Tag, (constants.%custom_witness.ce4e20.4) [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %.loc63_26.2: %Swap.type = converted constants.%Tag, %Swap.facet.loc63_26.2 [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %Swap.facet.loc63_26.3: %Swap.type = facet_value constants.%Tag, (constants.%custom_witness.ce4e20.4) [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %.loc63_26.3: %Swap.type = converted constants.%Tag, %Swap.facet.loc63_26.3 [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %Swap.facet.loc63_26.4: %Swap.type = facet_value constants.%Tag, (constants.%custom_witness.ce4e20.4) [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %.loc63_26.4: %Swap.type = converted constants.%Tag, %Swap.facet.loc63_26.4 [concrete = constants.%Swap.facet.f40]
// CHECK:STDOUT:   %SwapPair.specific_fn.loc63: <specific function> = specific_function %SwapPair.ref.loc63, @SwapPair(constants.%Swap.facet.f40) [concrete = constants.%SwapPair.specific_fn.6de]
// CHECK:STDOUT:   %SwapPair.call.loc63: init %empty_tuple.type = call %SwapPair.specific_fn.loc63(%t1.ref, %t2.ref)
// CHECK:STDOUT:   %SwapPair.ref.loc64: %SwapPair.type = name_ref SwapPair, file.%SwapPair.decl [concrete = constants.%SwapPair]
// CHECK:STDOUT:   %c1.ref: ref %CarbonBox = name_ref c1, %c1
// CHECK:STDOUT:   %.loc64_12: %CarbonBox = ref_tag %c1.ref
// CHECK:STDOUT:   %c2.ref: ref %CarbonBox = name_ref c2, %c2
// CHECK:STDOUT:   %.loc64_20: %CarbonBox = ref_tag %c2.ref
// CHECK:STDOUT:   %Swap.facet.loc64_26.1: %Swap.type = facet_value constants.%CarbonBox, (constants.%Swap.impl_witness) [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %.loc64_26.1: %Swap.type = converted constants.%CarbonBox, %Swap.facet.loc64_26.1 [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %Swap.facet.loc64_26.2: %Swap.type = facet_value constants.%CarbonBox, (constants.%Swap.impl_witness) [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %.loc64_26.2: %Swap.type = converted constants.%CarbonBox, %Swap.facet.loc64_26.2 [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %Swap.facet.loc64_26.3: %Swap.type = facet_value constants.%CarbonBox, (constants.%Swap.impl_witness) [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %.loc64_26.3: %Swap.type = converted constants.%CarbonBox, %Swap.facet.loc64_26.3 [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %Swap.facet.loc64_26.4: %Swap.type = facet_value constants.%CarbonBox, (constants.%Swap.impl_witness) [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %.loc64_26.4: %Swap.type = converted constants.%CarbonBox, %Swap.facet.loc64_26.4 [concrete = constants.%Swap.facet.64e]
// CHECK:STDOUT:   %SwapPair.specific_fn.loc64: <specific function> = specific_function %SwapPair.ref.loc64, @SwapPair(constants.%Swap.facet.64e) [concrete = constants.%SwapPair.specific_fn.bfc]
// CHECK:STDOUT:   %SwapPair.call.loc64: init %empty_tuple.type = call %SwapPair.specific_fn.loc64(%c1.ref, %c2.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%T.14d) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%T.14d
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%T.as_type.909
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.234132.2
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.d30
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.904
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.1e2
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.b3e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%Swap.facet.d15) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%Swap.facet.d15
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%AdlBox
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5f4
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.37e
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.a2f
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.5a8
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.3b2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.e82bed.1
// CHECK:STDOUT:   %Swap.WithSelf.Op.type => constants.%Swap.WithSelf.Op.type.129
// CHECK:STDOUT:   %.loc47_4 => constants.%.144
// CHECK:STDOUT:   %Swap.lookup_impl_witness => constants.%custom_witness.ce4e20.1
// CHECK:STDOUT:   %impl.elem0.loc47_4.2 => constants.%Op.737d00.1
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2 => constants.%Op.737d00.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%Swap.facet.d6a) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%Swap.facet.d6a
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%FriendBox
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4b6
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.837
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.5d3
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.c15
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.1d2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.e82bed.2
// CHECK:STDOUT:   %Swap.WithSelf.Op.type => constants.%Swap.WithSelf.Op.type.212
// CHECK:STDOUT:   %.loc47_4 => constants.%.f24
// CHECK:STDOUT:   %Swap.lookup_impl_witness => constants.%custom_witness.ce4e20.2
// CHECK:STDOUT:   %impl.elem0.loc47_4.2 => constants.%Op.737d00.2
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2 => constants.%Op.737d00.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%Swap.facet.36b) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%Swap.facet.36b
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%MemberBox
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.02f
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.573
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.fc4
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.194
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.bfa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.e82bed.3
// CHECK:STDOUT:   %Swap.WithSelf.Op.type => constants.%Swap.WithSelf.Op.type.115
// CHECK:STDOUT:   %.loc47_4 => constants.%.288
// CHECK:STDOUT:   %Swap.lookup_impl_witness => constants.%custom_witness.4aa
// CHECK:STDOUT:   %impl.elem0.loc47_4.2 => constants.%MemberBox.Op
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2 => constants.%MemberBox.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%Swap.facet.f1a) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%Swap.facet.f1a
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%Pair
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8db
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.420
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.446
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.7ea
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.6d8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.2c5
// CHECK:STDOUT:   %Swap.WithSelf.Op.type => constants.%Swap.WithSelf.Op.type.f04
// CHECK:STDOUT:   %.loc47_4 => constants.%.40a
// CHECK:STDOUT:   %Swap.lookup_impl_witness => constants.%custom_witness.ce4e20.3
// CHECK:STDOUT:   %impl.elem0.loc47_4.2 => constants.%Op.737d00.3
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2 => constants.%Op.737d00.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%Swap.facet.f40) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%Swap.facet.f40
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%Tag
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.85d
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.d91
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.c1c
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.e59
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.113
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %Swap.WithSelf.Op.type => constants.%Swap.WithSelf.Op.type.581
// CHECK:STDOUT:   %.loc47_4 => constants.%.38c
// CHECK:STDOUT:   %Swap.lookup_impl_witness => constants.%custom_witness.ce4e20.4
// CHECK:STDOUT:   %impl.elem0.loc47_4.2 => constants.%Op.737d00.4
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2 => constants.%Op.737d00.4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @SwapPair(constants.%Swap.facet.64e) {
// CHECK:STDOUT:   %T.patt.loc45_14.2 => constants.%T.patt.54b
// CHECK:STDOUT:   %T.loc45_14.1 => constants.%Swap.facet.64e
// CHECK:STDOUT:   %T.as_type.loc45_34.1 => constants.%CarbonBox
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c10
// CHECK:STDOUT:   %a.param_patt.loc45_32.2 => constants.%a.param_patt.48c
// CHECK:STDOUT:   %a.patt.loc45_32.2 => constants.%a.patt.354
// CHECK:STDOUT:   %b.param_patt.loc45_42.2 => constants.%b.param_patt.324
// CHECK:STDOUT:   %b.patt.loc45_42.2 => constants.%b.patt.3bc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.cdf
// CHECK:STDOUT:   %Swap.WithSelf.Op.type => constants.%Swap.WithSelf.Op.type.996
// CHECK:STDOUT:   %.loc47_4 => constants.%.aaf
// CHECK:STDOUT:   %Swap.lookup_impl_witness => constants.%Swap.impl_witness
// CHECK:STDOUT:   %impl.elem0.loc47_4.2 => constants.%CarbonBox.as.Swap.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc47_4.2 => constants.%CarbonBox.as.Swap.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
