// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/cpp_contiguous_range.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/cpp_contiguous_range.carbon

// Fork (SL-2, fork/slices/plan.md §4.B; D-SL-9): the synthesized
// `Core.CppContiguousRange` witness (check/cpp/impl_lookup.cpp
// `BuildCppContiguousRangeWitness`), in the cpp_range_for_iterate.carbon
// shape: a test prelude declares the interface so the synthesis fires for it.
// `data()` returns `_Nonnull` pointers here because the primitives prelude has
// no `Core.Optional` for a nullable pointer to map to; the nullable (real
// `std::vector`) shape is stdlib/vector_view.carbon's. `--target` pins
// `unsigned long` to `u64`: on x86_64-linux-gnu `uint64_t` IS `unsigned long`
// (import.cpp `MapBuiltinIntegerType` maps the `uintN_t` type of each width to
// `uN` first; `Core.CppCompat.ULong64` is reached only where `uint64_t` is
// `unsigned long long`, that is Darwin -- primitive_types/long_and_long_long.
// {lp64,darwin,llp64}.carbon pin all three targets). The primitives prelude
// declares `u64` (prelude/parts/uint), so no `CppCompat` name is needed.
//
// Why this golden carried no CHECK lines after the first two hosted fills: the
// check component runs with `--dump-sem-ir-ranges=only`, so a file with no
// `//@dump-sem-ir-begin` range prints no SemIR, and a run with no diagnostics
// prints no stderr -- a clean PASS writes nothing (the precedent's positive
// splits are the same; its CHECK lines are all in `fail_todo_` splits).
//
// Why the two positive splits still have NO dump range (SL-2 round 3): the
// fill that first dumped them (hosted run 37367343836, on 58c08be07) HUNG in
// the file_test run -- 32+ minutes against ~40 s for all 1898 tests the fill
// before, no `Stack dump:`, cancelled -- and the formatter runs only when a
// range exists, so dumping is what changed. The same witness dumps fine in
// stdlib/vector_view.carbon (`custom_witness (%Optional.f0c, %u64,
// %VectorLike.Data, %VectorLike.Size), @CppContiguousRange`), so what is
// first dumped HERE is a `let` facet value typed `CppContiguousRange where
// .DataType = ... and .SizeType = ...` over a synthesized witness and the
// `final impl forall [T: CppContiguousRange]` specific whose argument is that
// witness's facet value. No loop was found by reading (W-121; the inst
// namer's fingerprint worklist, sem_ir/inst_fingerprinter.cpp `Run`, is the
// one unbounded walk on that path and has no cycle guard). Until the hang is
// reproduced the witness evidence stays with vector_view.carbon and only the
// negative split below is dumped; a clean PASS of the positive splits writes
// nothing, as before.

// --- cpp_contiguous_range.carbon
package Core library "cpp_contiguous_range";

import library "prelude/parts/bool";

interface CppContiguousRange {
  let DataType: type;
  let SizeType: type;

  // TODO: self must be ref-qualified
  fn Data(self) -> DataType;
  fn Size(self) -> SizeType;
}

interface IsContiguous {
  let Result: bool;
}

final impl forall [T: CppContiguousRange] T as IsContiguous where .Result = true {}
impl forall [T: type] T as IsContiguous where .Result = false {}

fn AssertIsContiguous(unused generic R: IsContiguous where .Result = true) {}
fn AssertIsNotContiguous(unused generic S: IsContiguous where .Result = false) {}

// --- member_data_size.carbon
library "[[@TEST_NAME]]";

import Core library "cpp_contiguous_range";

import Cpp inline '''c++
class V {
 public:
  const int* _Nonnull data() const;
  int* _Nonnull data();
  unsigned long size() const;
};
''';

// Predicted: the witness is built (a `custom_witness` constant naming the two
// member decls); with two `data` overloads the const filter (impl_lookup.cpp
// `LookupCppMethod`) picks `data() const`, so `DataType` is `const i32*`, and
// `SizeType` is `u64` under the `--target` pin. No dump range (see the
// header): a clean PASS writes nothing.
fn Test() {
  Core.AssertIsContiguous(Cpp.V);
  let _: Core.CppContiguousRange where
    .DataType = const i32* and .SizeType = u64 = Cpp.V;
}

// --- missing_size.carbon
library "[[@TEST_NAME]]";

import Core library "cpp_contiguous_range";

import Cpp inline '''c++
class N {
 public:
  int* _Nonnull data();
};
''';

// Predicted: no `size` member, no witness: the `final impl` does not match
// and the blanket `impl forall [T: type]` supplies `.Result = false`. The one
// dump range of this golden (see the header).
//@dump-sem-ir-begin
fn Test() {
  Core.AssertIsNotContiguous(Cpp.N);
}
//@dump-sem-ir-end

// --- template_specialization.carbon
library "[[@TEST_NAME]]";

import Core library "cpp_contiguous_range";

import Cpp inline '''c++
template <typename T>
class Vec {
 public:
  const T* _Nonnull data() const;
  unsigned long size() const;
};
using VecInt = Vec<int>;
''';

// Nothing instantiates `Vec<int>` before the query, so the witness completes
// it before it looks for member `data` and `size`. No dump range (see the
// header): a clean PASS writes nothing.
fn Test() {
  Core.AssertIsContiguous(Cpp.VecInt);
}

// --- incomplete_not_contiguous.carbon
library "[[@TEST_NAME]]";

import Core library "cpp_contiguous_range";

import Cpp inline '''c++
class Fwd;
''';

// A class that cannot be completed is not contiguous, with no diagnostic. No
// dump range (see the header): a clean PASS writes nothing.
fn Test() {
  Core.AssertIsNotContiguous(Cpp.Fwd);
}

// --- undefined_template_not_contiguous.carbon
library "[[@TEST_NAME]]";

import Core library "cpp_contiguous_range";

import Cpp inline '''c++
template <typename T> class UndefinedVec;
using UndefinedVecInt = UndefinedVec<int>;

template <typename T>
class Vec2 {
 public:
  const T* _Nonnull data() const;
  unsigned long size() const;
};
template <> class Vec2<char>;
using Vec2Char = Vec2<char>;
''';

// Neither type can be completed, so neither is contiguous, with no
// diagnostic. No dump range (see the header).
fn Test() {
  Core.AssertIsNotContiguous(Cpp.UndefinedVecInt);
  Core.AssertIsNotContiguous(Cpp.Vec2Char);
}

// --- non_const_only.carbon
library "[[@TEST_NAME]]";

import Core library "cpp_contiguous_range";

import Cpp inline '''c++
class M {
 public:
  int* _Nonnull data();
  unsigned long size();
};
''';

// Predicted: single non-const overloads are taken as-is, so `DataType` is
// `i32*`. No dump range (see the header): a clean PASS writes nothing.
fn Test() {
  Core.AssertIsContiguous(Cpp.M);
  let _: Core.CppContiguousRange where
    .DataType = i32* and .SizeType = u64 = Cpp.M;
}

// CHECK:STDOUT: --- missing_size.carbon = $missing_size
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Test.type: type = fn_type @Test [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Test: %Test.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssertIsNotContiguous.type: type = fn_type @AssertIsNotContiguous [concrete]
// CHECK:STDOUT:   %AssertIsNotContiguous: %AssertIsNotContiguous.type = struct_value () [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %IsContiguous.type: type = facet_type <@IsContiguous> [concrete]
// CHECK:STDOUT:   %.Self: %IsContiguous.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.773: bool = rewrite_target %.Self, @IsContiguous, element0 [symbolic_self]
// CHECK:STDOUT:   %IsContiguous_where.type.eed: type = facet_type <@IsContiguous where %rewrite.elem0.773 = %false> [concrete]
// CHECK:STDOUT:   %N.531: type = class_type @N [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %IsContiguous.impl_witness.f4d: <witness> = impl_witness imports.%IsContiguous.impl_witness_table.cd5, @T.as.IsContiguous.impl(%N.531) [concrete]
// CHECK:STDOUT:   %facet_value: %IsContiguous_where.type.eed = facet_value %N.531, (%IsContiguous.impl_witness.f4d) [concrete]
// CHECK:STDOUT:   %AssertIsNotContiguous.specific_fn: <specific function> = specific_function %AssertIsNotContiguous, @AssertIsNotContiguous(%facet_value) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .AssertIsNotContiguous = %Core.AssertIsNotContiguous
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//cpp_contiguous_range
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .N = %N.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.AssertIsNotContiguous: %AssertIsNotContiguous.type = import_ref Core//cpp_contiguous_range, AssertIsNotContiguous, loaded [concrete = constants.%AssertIsNotContiguous]
// CHECK:STDOUT:   %N.decl: type = class_decl @N [concrete = constants.%N.531] {} {}
// CHECK:STDOUT:   %Core.import_ref.d18: bool = import_ref Core//cpp_contiguous_range, loc{{\d+_\d+}}, loaded [concrete = constants.%false]
// CHECK:STDOUT:   %IsContiguous.impl_witness_table.cd5 = impl_witness_table (%Core.import_ref.d18), @T.as.IsContiguous.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/parts/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Test.decl: %Test.type = fn_decl @Test [concrete = constants.%Test] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Test() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:   %AssertIsNotContiguous.ref: %AssertIsNotContiguous.type = name_ref AssertIsNotContiguous, imports.%Core.AssertIsNotContiguous [concrete = constants.%AssertIsNotContiguous]
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %N.ref: type = name_ref N, imports.%N.decl [concrete = constants.%N.531]
// CHECK:STDOUT:   %facet_value: %IsContiguous_where.type.eed = facet_value %N.ref, (constants.%IsContiguous.impl_witness.f4d) [concrete = constants.%facet_value]
// CHECK:STDOUT:   %.loc17: %IsContiguous_where.type.eed = converted %N.ref, %facet_value [concrete = constants.%facet_value]
// CHECK:STDOUT:   %AssertIsNotContiguous.specific_fn: <specific function> = specific_function %AssertIsNotContiguous.ref, @AssertIsNotContiguous(constants.%facet_value) [concrete = constants.%AssertIsNotContiguous.specific_fn]
// CHECK:STDOUT:   %AssertIsNotContiguous.call: init %empty_tuple.type = call %AssertIsNotContiguous.specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
