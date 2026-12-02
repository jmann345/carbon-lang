// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign.carbon

// --- assign_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  int value;
  explicit Cell(int v) : value(v) {}
  Cell(const Cell&) = default;
  Cell(Cell&&) = default;
  static auto Make(int v) -> Cell { return Cell(v); }
  auto operator=(int n) -> Cell&;
  auto operator=(const Cell& other) -> Cell&;
  auto operator=(Cell&& other) -> Cell&;
};

struct RefQual {
  int value;
  explicit RefQual(int v) : value(v) {}
  static auto Make(int v) -> RefQual { return RefQual(v); }
  auto operator=(int n) & -> RefQual&;
};
''';

fn AssignGeneric[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn TestDirectAndGeneric(x: i32) {
  //@dump-sem-ir-begin
  var c1: Cpp.Cell = Cpp.Cell.Make(1);
  var c2: Cpp.Cell = Cpp.Cell.Make(2);
  var rq: Cpp.RefQual = Cpp.RefQual.Make(3);

  c1 = 42;
  c1 = c2;
  c1 = Cpp.Cell.Make(99);
  rq = x;

  AssignGeneric(ref c1, x);
  AssignGeneric(ref rq, x);
  AssignSame(ref c1, c2);
  //@dump-sem-ir-end
}

// --- assign_carbon.carbon

library "[[@TEST_NAME]]";

class Box {
  var v: i32;

  impl as Core.AssignWith(i32) {
    fn Op(ref self, other: i32) { self.v = other; }
  }

  impl as Core.AssignWith(Self) {
    fn Op(ref self, other: Self) { self.v = other.v; }
  }
}

fn AssignGeneric[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn TestCarbon(x: i32) {
  //@dump-sem-ir-begin
  var b1: Box = {.v = 1};
  var b2: Box = {.v = 2};
  b1 = x;
  b1 = b2;
  AssignGeneric(ref b1, x);
  AssignSame(ref b1, b2);
  //@dump-sem-ir-end
}

// --- fail_deleted_assign.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Deleted {
  auto operator=(int) -> Deleted& = delete;
  auto operator=(const Deleted&) -> Deleted& = delete;
};
''';

fn TestDeleted() {
  var d1: Cpp.Deleted = {};
  var d2: Cpp.Deleted = {};
  // CHECK:STDERR: fail_deleted_assign.carbon:[[@LINE+10]]:6: error: overload resolution selected deleted operator '=' [CppInteropParseError]
  // CHECK:STDERR:    24 |   d1 = 1;
  // CHECK:STDERR:       |      ^
  // CHECK:STDERR: fail_deleted_assign.carbon:[[@LINE-11]]:8: note: candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:     6 |   auto operator=(int) -> Deleted& = delete;
  // CHECK:STDERR:       |        ^
  // CHECK:STDERR: fail_deleted_assign.carbon:[[@LINE-13]]:8: note: candidate function not viable: no known conversion from 'int' to 'const Deleted' for 1st argument [CppInteropParseNote]
  // CHECK:STDERR:     7 |   auto operator=(const Deleted&) -> Deleted& = delete;
  // CHECK:STDERR:       |        ^         ~~~~~~~~~~~~~~
  // CHECK:STDERR:
  d1 = 1;
  // CHECK:STDERR: fail_deleted_assign.carbon:[[@LINE+10]]:6: error: overload resolution selected deleted operator '=' [CppInteropParseError]
  // CHECK:STDERR:    35 |   d1 = d2;
  // CHECK:STDERR:       |      ^
  // CHECK:STDERR: fail_deleted_assign.carbon:[[@LINE-21]]:8: note: candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:     7 |   auto operator=(const Deleted&) -> Deleted& = delete;
  // CHECK:STDERR:       |        ^
  // CHECK:STDERR: fail_deleted_assign.carbon:[[@LINE-25]]:8: note: candidate function not viable: no known conversion from 'Deleted' to 'int' for 1st argument [CppInteropParseNote]
  // CHECK:STDERR:     6 |   auto operator=(int) -> Deleted& = delete;
  // CHECK:STDERR:       |        ^         ~~~
  // CHECK:STDERR:
  d1 = d2;
}

// --- fail_ambiguous_assign.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Ambiguous {
  auto operator=(char) -> Ambiguous&;
  auto operator=(short) -> Ambiguous&;
};
''';

fn TestAmbiguous() {
  var a: Cpp.Ambiguous = {};
  // CHECK:STDERR: fail_ambiguous_assign.carbon:[[@LINE+10]]:5: error: use of overloaded operator '=' is ambiguous (with operand types 'Ambiguous' and 'int') [CppInteropParseError]
  // CHECK:STDERR:    23 |   a = 1;
  // CHECK:STDERR:       |     ^
  // CHECK:STDERR: fail_ambiguous_assign.carbon:[[@LINE-10]]:8: note: candidate function [CppInteropParseNote]
  // CHECK:STDERR:     6 |   auto operator=(char) -> Ambiguous&;
  // CHECK:STDERR:       |        ^
  // CHECK:STDERR: fail_ambiguous_assign.carbon:[[@LINE-12]]:8: note: candidate function [CppInteropParseNote]
  // CHECK:STDERR:     7 |   auto operator=(short) -> Ambiguous&;
  // CHECK:STDERR:       |        ^
  // CHECK:STDERR:
  a = 1;
}

// --- fail_private_assign.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class PrivateAssign {
 public:
  PrivateAssign() = default;
 private:
  auto operator=(int) -> PrivateAssign&;
};
''';

fn TestPrivate() {
  var p: Cpp.PrivateAssign = Cpp.PrivateAssign.PrivateAssign();
  // CHECK:STDERR: fail_private_assign.carbon:[[@LINE+7]]:3: error: cannot access private member `<C++ operator>` of type `Cpp.PrivateAssign` [ClassInvalidMemberAccess]
  // CHECK:STDERR:   p = 1;
  // CHECK:STDERR:   ^~~~~
  // CHECK:STDERR: fail_private_assign.carbon:[[@LINE-9]]:8: note: declared here [ClassMemberDeclaration]
  // CHECK:STDERR:   auto operator=(int) -> PrivateAssign&;
  // CHECK:STDERR:        ^
  // CHECK:STDERR:
  p = 1;
}

// --- fail_assign_to_let.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  int value;
  static auto Make(int v) -> Cell { return Cell{v}; }
  auto operator=(int n) -> Cell&;
};
''';

fn TestAssignToLet() {
  let c: Cpp.Cell = Cpp.Cell.Make(1);
  // CHECK:STDERR: fail_assign_to_let.carbon:[[@LINE+11]]:3: error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:   c = 42;
  // CHECK:STDERR:   ^
  // CHECK:STDERR:
  // CHECK:STDERR: fail_assign_to_let.carbon:[[@LINE+7]]:3: error: cannot implicitly convert expression of type `Core.IntLiteral` to `Cpp.Cell` [ConversionFailure]
  // CHECK:STDERR:   c = 42;
  // CHECK:STDERR:   ^~~~~~
  // CHECK:STDERR: fail_assign_to_let.carbon:[[@LINE+4]]:3: note: type `Core.IntLiteral` does not implement interface `Core.ImplicitAs(Cpp.Cell)` [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:   c = 42;
  // CHECK:STDERR:   ^~~~~~
  // CHECK:STDERR:
  c = 42;
}

// --- fail_no_assign_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct NoAssign {
  auto operator=(const NoAssign&) -> NoAssign& = delete;
};
''';

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn TestNoImpl() {
  var a: Cpp.NoAssign = {};
  var b: Cpp.NoAssign = {};
  // CHECK:STDERR: fail_no_assign_impl.carbon:[[@LINE+10]]:22: error: overload resolution selected deleted operator '=' [CppInteropParseError]
  // CHECK:STDERR:    27 |   AssignSame(ref a, b);
  // CHECK:STDERR:       |                      ^
  // CHECK:STDERR: fail_no_assign_impl.carbon:[[@LINE-14]]:8: note: candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:     6 |   auto operator=(const NoAssign&) -> NoAssign& = delete;
  // CHECK:STDERR:       |        ^
  // CHECK:STDERR: fail_no_assign_impl.carbon:[[@LINE-13]]:1: note: while deducing parameters of generic declared here [DeductionGenericHere]
  // CHECK:STDERR: fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  // CHECK:STDERR: ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  // CHECK:STDERR:
  AssignSame(ref a, b);
}

// CHECK:STDOUT: --- assign_cpp.carbon
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt.3a0: %pattern_type.9a587c.1 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.7ce0d6.1: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.02f0bc.1: %AssignWith.type.7ce0d6.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.04031f.1: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e25e27.1: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.02f0bc.1) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.11090e.1: %AssignWith.WithSelf.Op.type.e25e27.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.7ce0d6.2: type = facet_type <@AssignWith, @AssignWith(%U.67d)> [symbolic]
// CHECK:STDOUT:   %pattern_type.508: type = pattern_type %AssignWith.type.7ce0d6.2 [symbolic]
// CHECK:STDOUT:   %T.patt.909: %pattern_type.508 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.02f: %AssignWith.type.7ce0d6.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.cd2: type = facet_access_type %T.02f [symbolic]
// CHECK:STDOUT:   %pattern_type.a98d1c.2: type = pattern_type %T.as_type.cd2 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.95d: %pattern_type.a98d1c.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.6bf: %pattern_type.a98d1c.2 = wrapper_binding_pattern dst, %dst.param_patt.95d [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.2: type = pattern_type %U.67d [symbolic]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d1c4.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d1c4.2 = wrapper_binding_pattern src, %src.param_patt.b14 [symbolic]
// CHECK:STDOUT:   %AssignGeneric.type: type = fn_type @AssignGeneric [concrete]
// CHECK:STDOUT:   %AssignGeneric: %AssignGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness.412: <witness> = lookup_impl_witness %T.02f, @AssignWith, @AssignWith(%U.67d) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.04031f.2: type = assoc_entity_type @AssignWith, @AssignWith(%U.67d) [symbolic]
// CHECK:STDOUT:   %assoc0.b536b8.2: %AssignWith.assoc_type.04031f.2 = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic]
// CHECK:STDOUT:   %require_complete.106: <witness> = require_complete_type %AssignWith.type.7ce0d6.2 [symbolic]
// CHECK:STDOUT:   %assoc0.7ac: %AssignWith.assoc_type.04031f.1 = assoc_entity element0, imports.%Core.import_ref.ca7 [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e25e27.3: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.67d, %T.02f) [symbolic]
// CHECK:STDOUT:   %.1f2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e25e27.3, %T.02f [symbolic]
// CHECK:STDOUT:   %impl.elem0.e79: %.1f2 = impl_witness_access %AssignWith.lookup_impl_witness.412, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a3d: <specific function> = specific_impl_function %impl.elem0.e79, @AssignWith.WithSelf.Op(%U.67d, %T.02f) [symbolic]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.2: type = pattern_type %Assign.type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f45: %Assign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.190: type = facet_access_type %T.f45 [symbolic]
// CHECK:STDOUT:   %pattern_type.86a: type = pattern_type %T.as_type.190 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.30e: %pattern_type.86a = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.9a8: %pattern_type.86a = wrapper_binding_pattern dst, %dst.param_patt.30e [symbolic]
// CHECK:STDOUT:   %src.param_patt.43e: %pattern_type.86a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.ddc: %pattern_type.86a = wrapper_binding_pattern src, %src.param_patt.43e [symbolic]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.96e7eb.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.190)> [symbolic]
// CHECK:STDOUT:   %require_complete.febf18.2: <witness> = require_complete_type %AssignWith.type.96e7eb.2 [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness.784: <witness> = lookup_impl_witness %T.f45, @AssignWith, @AssignWith(%T.as_type.190) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.66e: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.190) [symbolic]
// CHECK:STDOUT:   %assoc0.243: %AssignWith.assoc_type.66e = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.e6f: %AssignWith.type.96e7eb.2 = facet_value %T.as_type.190, (%AssignWith.lookup_impl_witness.784) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.fda: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.190, %AssignWith.facet.e6f) [symbolic]
// CHECK:STDOUT:   %.c47: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.fda, %AssignWith.facet.e6f [symbolic]
// CHECK:STDOUT:   %impl.elem0.50e: %.c47 = impl_witness_access %AssignWith.lookup_impl_witness.784, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.194: <specific function> = specific_impl_function %impl.elem0.50e, @AssignWith.WithSelf.Op(%T.as_type.190, %AssignWith.facet.e6f) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.6b6: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %Cell: type = class_type @Cell [concrete]
// CHECK:STDOUT:   %.ceb1a0.1: type = custom_layout_type {size=4, align=4, .value@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.900d31.1: <witness> = complete_type_witness %.ceb1a0.1 [concrete]
// CHECK:STDOUT:   %pattern_type.8af: type = pattern_type %Cell [concrete]
// CHECK:STDOUT:   %c1.patt: %pattern_type.8af = ref_binding_pattern c1 [concrete]
// CHECK:STDOUT:   %c1.var_patt: %pattern_type.8af = var_pattern %c1.patt [concrete]
// CHECK:STDOUT:   %Cell.Make.cpp_overload_set.type: type = cpp_overload_set_type @Cell.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Cell.Make.cpp_overload_set.value: %Cell.Make.cpp_overload_set.type = cpp_overload_set_value @Cell.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ptr.d86: type = ptr_type %Cell [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type.bd9592.1: type = fn_type @Make__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.3db92e.1: %Make__carbon_thunk.type.bd9592.1 = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.914: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e74: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0e9(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.845: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e74 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.a2a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1aa, @Core.IntLiteral.as.ImplicitAs.impl.0e9(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.2ba: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0e9(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.2ba = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.914 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.a2a) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.8eb: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b7a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.8eb, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.094: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.953: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.0c6: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %c2.patt: %pattern_type.8af = ref_binding_pattern c2 [concrete]
// CHECK:STDOUT:   %c2.var_patt: %pattern_type.8af = var_pattern %c2.patt [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9f3: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %bound_method.3cb: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.295: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %RefQual: type = class_type @RefQual [concrete]
// CHECK:STDOUT:   %.ceb1a0.2: type = custom_layout_type {size=4, align=4, .value@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.900d31.2: <witness> = complete_type_witness %.ceb1a0.2 [concrete]
// CHECK:STDOUT:   %pattern_type.db9: type = pattern_type %RefQual [concrete]
// CHECK:STDOUT:   %rq.patt: %pattern_type.db9 = ref_binding_pattern rq [concrete]
// CHECK:STDOUT:   %rq.var_patt: %pattern_type.db9 = var_pattern %rq.patt [concrete]
// CHECK:STDOUT:   %RefQual.Make.cpp_overload_set.type: type = cpp_overload_set_type @RefQual.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %RefQual.Make.cpp_overload_set.value: %RefQual.Make.cpp_overload_set.type = cpp_overload_set_value @RefQual.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %ptr.a2e: type = ptr_type %RefQual [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type.bd9592.2: type = fn_type @Make__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.3db92e.2: %Make__carbon_thunk.type.bd9592.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.485: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %bound_method.763: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.410: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.1: type = fn_type @operator_Equal__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.1: %operator_Equal__carbon_thunk.type.9c11d0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.bf3: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %bound_method.098: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_42.ac4: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %const.ab5: type = const_type %Cell [concrete]
// CHECK:STDOUT:   %ptr.c25: type = ptr_type %const.ab5 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.2: type = fn_type @operator_Equal__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.2: %operator_Equal__carbon_thunk.type.9c11d0.2 = struct_value () [concrete]
// CHECK:STDOUT:   %int_99.6d1: Core.IntLiteral = int_value 99 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.142: <bound method> = bound_method %int_99.6d1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %bound_method.fdb: <bound method> = bound_method %int_99.6d1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_99.b17: %i32 = int_value 99 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.3: type = fn_type @operator_Equal__carbon_thunk.3 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.3: %operator_Equal__carbon_thunk.type.9c11d0.3 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.type.fbceb5.1: type = fn_type @Destroy.WithSelf.SelfDestruct.2 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.db3fdb.1: %Destroy.WithSelf.SelfDestruct.type.fbceb5.1 = struct_value () [concrete]
// CHECK:STDOUT:   %self.param_patt.002: %pattern_type.db9 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.a62: %pattern_type.db9 = wrapper_binding_pattern self, %self.param_patt.002 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.4: type = fn_type @operator_Equal__carbon_thunk.4 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.4: %operator_Equal__carbon_thunk.type.9c11d0.4 = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.c9b: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.243: type = assoc_entity_type @AssignWith, @AssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.bcd: %AssignWith.assoc_type.243 = assoc_entity element0, imports.%Core.import_ref.ed5 [concrete]
// CHECK:STDOUT:   %Cell.Op.type.83af6e.1: type = fn_type @Cell.Op.1 [concrete]
// CHECK:STDOUT:   %Cell.Op.4dca31.1: %Cell.Op.type.83af6e.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5e6b4c.1: <witness> = custom_witness (%Cell.Op.4dca31.1), @AssignWith, @AssignWith(%i32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.aaa: %AssignWith.type.c9b = facet_value %Cell, (%custom_witness.5e6b4c.1) [concrete]
// CHECK:STDOUT:   %pattern_type.969: type = pattern_type %AssignWith.type.c9b [concrete]
// CHECK:STDOUT:   %T.patt.67c: %pattern_type.969 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.612: %pattern_type.8af = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.3dd: %pattern_type.8af = wrapper_binding_pattern dst, %dst.param_patt.612 [concrete]
// CHECK:STDOUT:   %src.param_patt.346: %pattern_type.6b6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.b24: %pattern_type.6b6 = wrapper_binding_pattern src, %src.param_patt.346 [concrete]
// CHECK:STDOUT:   %AssignGeneric.specific_fn.ac4: <specific function> = specific_function %AssignGeneric, @AssignGeneric(%i32, %AssignWith.facet.aaa) [concrete]
// CHECK:STDOUT:   %RefQual.Op.type: type = fn_type @RefQual.Op [concrete]
// CHECK:STDOUT:   %RefQual.Op: %RefQual.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.5e6b4c.2: <witness> = custom_witness (%RefQual.Op), @AssignWith, @AssignWith(%i32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.c5b: %AssignWith.type.c9b = facet_value %RefQual, (%custom_witness.5e6b4c.2) [concrete]
// CHECK:STDOUT:   %dst.param_patt.7db: %pattern_type.db9 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.622: %pattern_type.db9 = wrapper_binding_pattern dst, %dst.param_patt.7db [concrete]
// CHECK:STDOUT:   %AssignGeneric.specific_fn.bbd: <specific function> = specific_function %AssignGeneric, @AssignGeneric(%i32, %AssignWith.facet.c5b) [concrete]
// CHECK:STDOUT:   %AssignWith.type.5ad: type = facet_type <@AssignWith, @AssignWith(%Cell)> [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.f3c: type = assoc_entity_type @AssignWith, @AssignWith(%Cell) [concrete]
// CHECK:STDOUT:   %assoc0.347: %AssignWith.assoc_type.f3c = assoc_entity element0, imports.%Core.import_ref.ed5 [concrete]
// CHECK:STDOUT:   %complete_type.86e: <witness> = complete_type_witness %AssignWith.type.5ad [concrete]
// CHECK:STDOUT:   %Cell.Op.type.83af6e.2: type = fn_type @Cell.Op.2 [concrete]
// CHECK:STDOUT:   %Cell.Op.4dca31.2: %Cell.Op.type.83af6e.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.cbf: <witness> = custom_witness (%Cell.Op.4dca31.2), @AssignWith, @AssignWith(%Cell) [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %Cell, (%custom_witness.cbf) [concrete]
// CHECK:STDOUT:   %src.param_patt.e65: %pattern_type.8af = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.3ff: %pattern_type.8af = wrapper_binding_pattern src, %src.param_patt.e65 [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT:   %RefQual.cpp_destructor.type: type = fn_type @RefQual.cpp_destructor [concrete]
// CHECK:STDOUT:   %RefQual.cpp_destructor: %RefQual.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.type.ef016f.2: type = fn_type @Destroy.WithSelf.Op.loc40 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.403171.2: %Destroy.WithSelf.Op.type.ef016f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.type.fbceb5.2: type = fn_type @Destroy.WithSelf.SelfDestruct.loc40 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.db3fdb.2: %Destroy.WithSelf.SelfDestruct.type.fbceb5.2 = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type.8d3: <witness> = complete_type_witness %AssignWith.type.c9b [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.c99: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.aaa) [concrete]
// CHECK:STDOUT:   %.102: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.c99, %AssignWith.facet.aaa [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.7b9: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.c5b) [concrete]
// CHECK:STDOUT:   %.52d: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.7b9, %AssignWith.facet.c5b [concrete]
// CHECK:STDOUT:   %AssignWith.facet.2ad: %AssignWith.type.5ad = facet_value %Cell, (%custom_witness.cbf) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.378: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Cell, %AssignWith.facet.2ad) [concrete]
// CHECK:STDOUT:   %.e05: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.378, %AssignWith.facet.2ad [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Cell = %Cell.decl
// CHECK:STDOUT:     .RefQual = %RefQual.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.aaa: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.7ac)]
// CHECK:STDOUT:   %Core.import_ref.ed5: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.e25e27.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.11090e.1)]
// CHECK:STDOUT:   %Core.import_ref.ca7 = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Cell.decl: type = class_decl @Cell [concrete = constants.%Cell] {} {}
// CHECK:STDOUT:   %Cell.Make.cpp_overload_set.value: %Cell.Make.cpp_overload_set.type = cpp_overload_set_value @Cell.Make.cpp_overload_set [concrete = constants.%Cell.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl.51ce8e.1: %Make__carbon_thunk.type.bd9592.1 = fn_decl @Make__carbon_thunk.1 [concrete = constants.%Make__carbon_thunk.3db92e.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.edf: @Core.IntLiteral.as.ImplicitAs.impl.0e9.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e74) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0e9.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.845)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1aa = impl_witness_table (%Core.import_ref.edf), @Core.IntLiteral.as.ImplicitAs.impl.0e9 [concrete]
// CHECK:STDOUT:   %RefQual.decl: type = class_decl @RefQual [concrete = constants.%RefQual] {} {}
// CHECK:STDOUT:   %RefQual.Make.cpp_overload_set.value: %RefQual.Make.cpp_overload_set.type = cpp_overload_set_value @RefQual.Make.cpp_overload_set [concrete = constants.%RefQual.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl.51ce8e.2: %Make__carbon_thunk.type.bd9592.2 = fn_decl @Make__carbon_thunk.2 [concrete = constants.%Make__carbon_thunk.3db92e.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.1: %operator_Equal__carbon_thunk.type.9c11d0.1 = fn_decl @operator_Equal__carbon_thunk.1 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.2: %operator_Equal__carbon_thunk.type.9c11d0.2 = fn_decl @operator_Equal__carbon_thunk.2 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.3: %operator_Equal__carbon_thunk.type.9c11d0.3 = fn_decl @operator_Equal__carbon_thunk.3 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.3] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.4: %operator_Equal__carbon_thunk.type.9c11d0.4 = fn_decl @operator_Equal__carbon_thunk.4 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.4] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %RefQual.cpp_destructor.decl: %RefQual.cpp_destructor.type = fn_decl @RefQual.cpp_destructor [concrete = constants.%RefQual.cpp_destructor] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Destroy.WithSelf.Op.decl.5f94cf.2: %Destroy.WithSelf.Op.type.ef016f.2 = fn_decl @Destroy.WithSelf.Op.loc40 [concrete = constants.%Destroy.WithSelf.Op.403171.2] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.db9 = ref_param_pattern [concrete = constants.%self.param_patt.002]
// CHECK:STDOUT:     %self.patt: %pattern_type.db9 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.a62]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %RefQual = ref_param call_param0
// CHECK:STDOUT:     %self: ref %RefQual = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignGeneric(%U.loc24_19.2: type, %T.loc24_28.2: @AssignGeneric.%AssignWith.type.loc24_47.1 (%AssignWith.type.7ce0d6.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc26: <witness> = require_complete_type %AssignWith.type.loc24_47.1 [symbolic = %require_complete.loc26 (constants.%require_complete.106)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%U.loc24_19.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.04031f.2)]
// CHECK:STDOUT:   %assoc0: @AssignGeneric.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.2) = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic = %assoc0 (constants.%assoc0.b536b8.2)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.loc24_19.1, %T.loc24_28.1) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.e25e27.3)]
// CHECK:STDOUT:   %.loc26_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %T.loc24_28.1 [symbolic = %.loc26_7.2 (constants.%.1f2)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc24_28.1, @AssignWith, @AssignWith(%U.loc24_19.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness.412)]
// CHECK:STDOUT:   %impl.elem0.loc26_7.2: @AssignGeneric.%.loc26_7.2 (%.1f2) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc26_7.2 (constants.%impl.elem0.e79)]
// CHECK:STDOUT:   %specific_impl_fn.loc26_7.2: <specific function> = specific_impl_function %impl.elem0.loc26_7.2, @AssignWith.WithSelf.Op(%U.loc24_19.1, %T.loc24_28.1) [symbolic = %specific_impl_fn.loc26_7.2 (constants.%specific_impl_fn.a3d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignGeneric.%T.as_type.loc24_59.1 (%T.as_type.cd2), %src.param: @AssignGeneric.%U.loc24_19.1 (%U.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignGeneric.%T.as_type.loc24_59.1 (%T.as_type.cd2) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignGeneric.%U.loc24_19.1 (%U.67d) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc26: type = facet_type <@AssignWith, @AssignWith(constants.%U.67d)> [symbolic = %AssignWith.type.loc24_47.1 (constants.%AssignWith.type.7ce0d6.2)]
// CHECK:STDOUT:     %.loc26_7.1: @AssignGeneric.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.2) = specific_constant imports.%Core.import_ref.aaa, @AssignWith.WithSelf(constants.%U.67d, constants.%Self.02f0bc.1) [symbolic = %assoc0 (constants.%assoc0.b536b8.2)]
// CHECK:STDOUT:     %Op.ref: @AssignGeneric.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.2) = name_ref Op, %.loc26_7.1 [symbolic = %assoc0 (constants.%assoc0.b536b8.2)]
// CHECK:STDOUT:     %impl.elem0.loc26_7.1: @AssignGeneric.%.loc26_7.2 (%.1f2) = impl_witness_access constants.%AssignWith.lookup_impl_witness.412, element0 [symbolic = %impl.elem0.loc26_7.2 (constants.%impl.elem0.e79)]
// CHECK:STDOUT:     %bound_method.loc26_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc26_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc26_7.1: <specific function> = specific_impl_function %impl.elem0.loc26_7.1, @AssignWith.WithSelf.Op(constants.%U.67d, constants.%T.02f) [symbolic = %specific_impl_fn.loc26_7.2 (constants.%specific_impl_fn.a3d)]
// CHECK:STDOUT:     %bound_method.loc26_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc26_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc26_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignSame(%T.loc30_16.2: %Assign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc32_7.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.loc30_40.1)> [symbolic = %AssignWith.type.loc32_7.2 (constants.%AssignWith.type.96e7eb.2)]
// CHECK:STDOUT:   %require_complete.loc32: <witness> = require_complete_type %AssignWith.type.loc32_7.2 [symbolic = %require_complete.loc32 (constants.%require_complete.febf18.2)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.loc30_40.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.66e)]
// CHECK:STDOUT:   %assoc0: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.66e) = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic = %assoc0 (constants.%assoc0.243)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc30_16.1, @AssignWith, @AssignWith(%T.as_type.loc30_40.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness.784)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignSame.%AssignWith.type.loc32_7.2 (%AssignWith.type.96e7eb.2) = facet_value %T.as_type.loc30_40.1, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.e6f)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.loc30_40.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.fda)]
// CHECK:STDOUT:   %.loc32_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc32_7.2 (constants.%.c47)]
// CHECK:STDOUT:   %impl.elem0.loc32_7.2: @AssignSame.%.loc32_7.2 (%.c47) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc32_7.2 (constants.%impl.elem0.50e)]
// CHECK:STDOUT:   %specific_impl_fn.loc32_7.2: <specific function> = specific_impl_function %impl.elem0.loc32_7.2, @AssignWith.WithSelf.Op(%T.as_type.loc30_40.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc32_7.2 (constants.%specific_impl_fn.194)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignSame.%T.as_type.loc30_40.1 (%T.as_type.190), %src.param: @AssignSame.%T.as_type.loc30_40.1 (%T.as_type.190)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignSame.%T.as_type.loc30_40.1 (%T.as_type.190) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignSame.%T.as_type.loc30_40.1 (%T.as_type.190) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc32_7.1: type = facet_type <@AssignWith, @AssignWith(constants.%T.as_type.190)> [symbolic = %AssignWith.type.loc32_7.2 (constants.%AssignWith.type.96e7eb.2)]
// CHECK:STDOUT:     %.loc32_7.1: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.66e) = specific_constant imports.%Core.import_ref.aaa, @AssignWith.WithSelf(constants.%T.as_type.190, constants.%Self.02f0bc.1) [symbolic = %assoc0 (constants.%assoc0.243)]
// CHECK:STDOUT:     %Op.ref: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.66e) = name_ref Op, %.loc32_7.1 [symbolic = %assoc0 (constants.%assoc0.243)]
// CHECK:STDOUT:     %impl.elem0.loc32_7.1: @AssignSame.%.loc32_7.2 (%.c47) = impl_witness_access constants.%AssignWith.lookup_impl_witness.784, element0 [symbolic = %impl.elem0.loc32_7.2 (constants.%impl.elem0.50e)]
// CHECK:STDOUT:     %bound_method.loc32_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc32_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc32_7.1: <specific function> = specific_impl_function %impl.elem0.loc32_7.1, @AssignWith.WithSelf.Op(constants.%T.as_type.190, constants.%AssignWith.facet.e6f) [symbolic = %specific_impl_fn.loc32_7.2 (constants.%specific_impl_fn.194)]
// CHECK:STDOUT:     %bound_method.loc32_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc32_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc32_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestDirectAndGeneric(%x.param: %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c1.var: ref %Cell = var_storage %c1.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc38_22: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Cell.ref.loc38_25: type = name_ref Cell, imports.%Cell.decl [concrete = constants.%Cell]
// CHECK:STDOUT:   %Make.ref.loc38: %Cell.Make.cpp_overload_set.type = name_ref Make, imports.%Cell.Make.cpp_overload_set.value [concrete = constants.%Cell.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc38_3: ref %Cell = splice_block %c1.var {}
// CHECK:STDOUT:   %impl.elem0.loc38: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc38_36.1: <bound method> = bound_method %int_1, %impl.elem0.loc38 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.094]
// CHECK:STDOUT:   %specific_fn.loc38: <specific function> = specific_function %impl.elem0.loc38, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc38_36.2: <bound method> = bound_method %int_1, %specific_fn.loc38 [concrete = constants.%bound_method.953]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38: init %i32 = call %bound_method.loc38_36.2(%int_1) [concrete = constants.%int_1.0c6]
// CHECK:STDOUT:   %.loc38_36.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc38 [concrete = constants.%int_1.0c6]
// CHECK:STDOUT:   %.loc38_36.2: %i32 = converted %int_1, %.loc38_36.1 [concrete = constants.%int_1.0c6]
// CHECK:STDOUT:   %addr.loc38: %ptr.d86 = addr_of %.loc38_3
// CHECK:STDOUT:   %Make__carbon_thunk.call.loc38: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl.51ce8e.1(%.loc38_36.2, %addr.loc38)
// CHECK:STDOUT:   %.loc38_37: init %Cell to %.loc38_3 = mark_in_place_init %Make__carbon_thunk.call.loc38
// CHECK:STDOUT:   assign %c1.var, %.loc38_37
// CHECK:STDOUT:   %.loc38_14: type = splice_block %Cell.ref.loc38_14 [concrete = constants.%Cell] {
// CHECK:STDOUT:     %Cpp.ref.loc38_11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Cell.ref.loc38_14: type = name_ref Cell, imports.%Cell.decl [concrete = constants.%Cell]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c1: ref %Cell = wrapper_binding c1, %c1.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c1.patt: %pattern_type.8af = ref_binding_pattern c1 [concrete = constants.%c1.patt]
// CHECK:STDOUT:     %c1.var_patt: %pattern_type.8af = var_pattern %c1.patt [concrete = constants.%c1.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c2.var: ref %Cell = var_storage %c2.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc39_22: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Cell.ref.loc39_25: type = name_ref Cell, imports.%Cell.decl [concrete = constants.%Cell]
// CHECK:STDOUT:   %Make.ref.loc39: %Cell.Make.cpp_overload_set.type = name_ref Make, imports.%Cell.Make.cpp_overload_set.value [concrete = constants.%Cell.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc39_3: ref %Cell = splice_block %c2.var {}
// CHECK:STDOUT:   %impl.elem0.loc39: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc39_36.1: <bound method> = bound_method %int_2, %impl.elem0.loc39 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9f3]
// CHECK:STDOUT:   %specific_fn.loc39: <specific function> = specific_function %impl.elem0.loc39, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc39_36.2: <bound method> = bound_method %int_2, %specific_fn.loc39 [concrete = constants.%bound_method.3cb]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39: init %i32 = call %bound_method.loc39_36.2(%int_2) [concrete = constants.%int_2.295]
// CHECK:STDOUT:   %.loc39_36.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39 [concrete = constants.%int_2.295]
// CHECK:STDOUT:   %.loc39_36.2: %i32 = converted %int_2, %.loc39_36.1 [concrete = constants.%int_2.295]
// CHECK:STDOUT:   %addr.loc39: %ptr.d86 = addr_of %.loc39_3
// CHECK:STDOUT:   %Make__carbon_thunk.call.loc39: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl.51ce8e.1(%.loc39_36.2, %addr.loc39)
// CHECK:STDOUT:   %.loc39_37: init %Cell to %.loc39_3 = mark_in_place_init %Make__carbon_thunk.call.loc39
// CHECK:STDOUT:   assign %c2.var, %.loc39_37
// CHECK:STDOUT:   %.loc39_14: type = splice_block %Cell.ref.loc39_14 [concrete = constants.%Cell] {
// CHECK:STDOUT:     %Cpp.ref.loc39_11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Cell.ref.loc39_14: type = name_ref Cell, imports.%Cell.decl [concrete = constants.%Cell]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c2: ref %Cell = wrapper_binding c2, %c2.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c2.patt: %pattern_type.8af = ref_binding_pattern c2 [concrete = constants.%c2.patt]
// CHECK:STDOUT:     %c2.var_patt: %pattern_type.8af = var_pattern %c2.patt [concrete = constants.%c2.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %rq.var: ref %RefQual = var_storage %rq.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc40_25: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %RefQual.ref.loc40_28: type = name_ref RefQual, imports.%RefQual.decl [concrete = constants.%RefQual]
// CHECK:STDOUT:   %Make.ref.loc40: %RefQual.Make.cpp_overload_set.type = name_ref Make, imports.%RefQual.Make.cpp_overload_set.value [concrete = constants.%RefQual.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc40_3: ref %RefQual = splice_block %rq.var {}
// CHECK:STDOUT:   %impl.elem0.loc40: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc40_42.1: <bound method> = bound_method %int_3, %impl.elem0.loc40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.485]
// CHECK:STDOUT:   %specific_fn.loc40: <specific function> = specific_function %impl.elem0.loc40, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc40_42.2: <bound method> = bound_method %int_3, %specific_fn.loc40 [concrete = constants.%bound_method.763]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40: init %i32 = call %bound_method.loc40_42.2(%int_3) [concrete = constants.%int_3.410]
// CHECK:STDOUT:   %.loc40_42.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc40 [concrete = constants.%int_3.410]
// CHECK:STDOUT:   %.loc40_42.2: %i32 = converted %int_3, %.loc40_42.1 [concrete = constants.%int_3.410]
// CHECK:STDOUT:   %addr.loc40: %ptr.a2e = addr_of %.loc40_3
// CHECK:STDOUT:   %Make__carbon_thunk.call.loc40: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl.51ce8e.2(%.loc40_42.2, %addr.loc40)
// CHECK:STDOUT:   %.loc40_43: init %RefQual to %.loc40_3 = mark_in_place_init %Make__carbon_thunk.call.loc40
// CHECK:STDOUT:   assign %rq.var, %.loc40_43
// CHECK:STDOUT:   %.loc40_14: type = splice_block %RefQual.ref.loc40_14 [concrete = constants.%RefQual] {
// CHECK:STDOUT:     %Cpp.ref.loc40_11: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %RefQual.ref.loc40_14: type = name_ref RefQual, imports.%RefQual.decl [concrete = constants.%RefQual]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %rq: ref %RefQual = wrapper_binding rq, %rq.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %rq.patt: %pattern_type.db9 = ref_binding_pattern rq [concrete = constants.%rq.patt]
// CHECK:STDOUT:     %rq.var_patt: %pattern_type.db9 = var_pattern %rq.patt [concrete = constants.%rq.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c1.ref.loc42: ref %Cell = name_ref c1, %c1
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem0.loc42: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc42_8.1: <bound method> = bound_method %int_42, %impl.elem0.loc42 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.bf3]
// CHECK:STDOUT:   %specific_fn.loc42: <specific function> = specific_function %impl.elem0.loc42, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc42_8.2: <bound method> = bound_method %int_42, %specific_fn.loc42 [concrete = constants.%bound_method.098]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc42: init %i32 = call %bound_method.loc42_8.2(%int_42) [concrete = constants.%int_42.ac4]
// CHECK:STDOUT:   %.loc42_8.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc42 [concrete = constants.%int_42.ac4]
// CHECK:STDOUT:   %.loc42_8.2: %i32 = converted %int_42, %.loc42_8.1 [concrete = constants.%int_42.ac4]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc42: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.1(%c1.ref.loc42, %.loc42_8.2)
// CHECK:STDOUT:   %c1.ref.loc43: ref %Cell = name_ref c1, %c1
// CHECK:STDOUT:   %c2.ref.loc43: ref %Cell = name_ref c2, %c2
// CHECK:STDOUT:   %.loc43_8.1: %Cell = acquire_value %c2.ref.loc43
// CHECK:STDOUT:   %.loc43_8.2: ref %Cell = value_as_ref %.loc43_8.1
// CHECK:STDOUT:   %addr.loc43: %ptr.d86 = addr_of %.loc43_8.2
// CHECK:STDOUT:   %.loc43_6.1: %ptr.c25 = as_compatible %addr.loc43
// CHECK:STDOUT:   %.loc43_6.2: %ptr.c25 = converted %addr.loc43, %.loc43_6.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc43: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.2(%c1.ref.loc43, %.loc43_6.2)
// CHECK:STDOUT:   %c1.ref.loc44: ref %Cell = name_ref c1, %c1
// CHECK:STDOUT:   %Cpp.ref.loc44: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Cell.ref.loc44: type = name_ref Cell, imports.%Cell.decl [concrete = constants.%Cell]
// CHECK:STDOUT:   %Make.ref.loc44: %Cell.Make.cpp_overload_set.type = name_ref Make, imports.%Cell.Make.cpp_overload_set.value [concrete = constants.%Cell.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %int_99: Core.IntLiteral = int_value 99 [concrete = constants.%int_99.6d1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc44: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc44_22.1: <bound method> = bound_method %int_99, %impl.elem0.loc44 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.142]
// CHECK:STDOUT:   %specific_fn.loc44: <specific function> = specific_function %impl.elem0.loc44, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc44_22.2: <bound method> = bound_method %int_99, %specific_fn.loc44 [concrete = constants.%bound_method.fdb]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc44: init %i32 = call %bound_method.loc44_22.2(%int_99) [concrete = constants.%int_99.b17]
// CHECK:STDOUT:   %.loc44_22.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc44 [concrete = constants.%int_99.b17]
// CHECK:STDOUT:   %.loc44_22.2: %i32 = converted %int_99, %.loc44_22.1 [concrete = constants.%int_99.b17]
// CHECK:STDOUT:   %addr.loc44_24: %ptr.d86 = addr_of %other.var
// CHECK:STDOUT:   %Make__carbon_thunk.call.loc44: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl.51ce8e.1(%.loc44_22.2, %addr.loc44_24)
// CHECK:STDOUT:   %.loc44_24: init %Cell to %other.var = mark_in_place_init %Make__carbon_thunk.call.loc44
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc44_6: %ptr.d86 = addr_of %other.var
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc44: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.3(%c1.ref.loc44, %addr.loc44_6)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %rq.ref.loc45: ref %RefQual = name_ref rq, %rq
// CHECK:STDOUT:   %x.ref.loc45: %i32 = name_ref x, %x
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc45: ref %RefQual = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.4(%rq.ref.loc45, %x.ref.loc45)
// CHECK:STDOUT:   %AssignGeneric.ref.loc47: %AssignGeneric.type = name_ref AssignGeneric, file.%AssignGeneric.decl [concrete = constants.%AssignGeneric]
// CHECK:STDOUT:   %c1.ref.loc47: ref %Cell = name_ref c1, %c1
// CHECK:STDOUT:   %.loc47_17: %Cell = ref_tag %c1.ref.loc47
// CHECK:STDOUT:   %x.ref.loc47: %i32 = name_ref x, %x
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.facet.loc47: %AssignWith.type.c9b = facet_value constants.%Cell, (constants.%custom_witness.5e6b4c.1) [concrete = constants.%AssignWith.facet.aaa]
// CHECK:STDOUT:   %.loc47_26: %AssignWith.type.c9b = converted constants.%Cell, %AssignWith.facet.loc47 [concrete = constants.%AssignWith.facet.aaa]
// CHECK:STDOUT:   %AssignGeneric.specific_fn.loc47: <specific function> = specific_function %AssignGeneric.ref.loc47, @AssignGeneric(constants.%i32, constants.%AssignWith.facet.aaa) [concrete = constants.%AssignGeneric.specific_fn.ac4]
// CHECK:STDOUT:   %AssignGeneric.call.loc47: init %empty_tuple.type = call %AssignGeneric.specific_fn.loc47(%c1.ref.loc47, %x.ref.loc47)
// CHECK:STDOUT:   %AssignGeneric.ref.loc48: %AssignGeneric.type = name_ref AssignGeneric, file.%AssignGeneric.decl [concrete = constants.%AssignGeneric]
// CHECK:STDOUT:   %rq.ref.loc48: ref %RefQual = name_ref rq, %rq
// CHECK:STDOUT:   %.loc48_17: %RefQual = ref_tag %rq.ref.loc48
// CHECK:STDOUT:   %x.ref.loc48: %i32 = name_ref x, %x
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.facet.loc48: %AssignWith.type.c9b = facet_value constants.%RefQual, (constants.%custom_witness.5e6b4c.2) [concrete = constants.%AssignWith.facet.c5b]
// CHECK:STDOUT:   %.loc48_26: %AssignWith.type.c9b = converted constants.%RefQual, %AssignWith.facet.loc48 [concrete = constants.%AssignWith.facet.c5b]
// CHECK:STDOUT:   %AssignGeneric.specific_fn.loc48: <specific function> = specific_function %AssignGeneric.ref.loc48, @AssignGeneric(constants.%i32, constants.%AssignWith.facet.c5b) [concrete = constants.%AssignGeneric.specific_fn.bbd]
// CHECK:STDOUT:   %AssignGeneric.call.loc48: init %empty_tuple.type = call %AssignGeneric.specific_fn.loc48(%rq.ref.loc48, %x.ref.loc48)
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, file.%AssignSame.decl [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %c1.ref.loc49: ref %Cell = name_ref c1, %c1
// CHECK:STDOUT:   %.loc49_14: %Cell = ref_tag %c1.ref.loc49
// CHECK:STDOUT:   %c2.ref.loc49: ref %Cell = name_ref c2, %c2
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Assign.facet.loc49_24.1: %Assign.type = facet_value constants.%Cell, (constants.%custom_witness.cbf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc49_24.1: %Assign.type = converted constants.%Cell, %Assign.facet.loc49_24.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc49_24.2: %Assign.type = facet_value constants.%Cell, (constants.%custom_witness.cbf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc49_24.2: %Assign.type = converted constants.%Cell, %Assign.facet.loc49_24.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc49_24.3: %Assign.type = facet_value constants.%Cell, (constants.%custom_witness.cbf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc49_24.3: %Assign.type = converted constants.%Cell, %Assign.facet.loc49_24.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc49_24.4: %Assign.type = facet_value constants.%Cell, (constants.%custom_witness.cbf) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc49_24.4: %Assign.type = converted constants.%Cell, %Assign.facet.loc49_24.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %.loc49_22: %Cell = acquire_value %c2.ref.loc49
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%c1.ref.loc49, %.loc49_22)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound.loc40: <bound method> = bound_method %rq.var, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.2
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call.loc40: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound.loc40(%rq.var)
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound.loc39: <bound method> = bound_method %c2.var, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.1
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call.loc39: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound.loc39(%c2.var)
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound.loc38: <bound method> = bound_method %c1.var, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.1
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call.loc38: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound.loc38(%c1.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.Op.loc40(%self.param: ref %RefQual) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SelfDestruct.loc40(%self.param: ref %RefQual) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Destroy.WithSelf.Op.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.Op.decl.5f94cf.2(%self.param)
// CHECK:STDOUT:   %RefQual.cpp_destructor.call: init %empty_tuple.type = call imports.%RefQual.cpp_destructor.decl(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignGeneric(constants.%U.67d, constants.%T.02f) {
// CHECK:STDOUT:   %U.patt.loc24_19.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc24_19.1 => constants.%U.67d
// CHECK:STDOUT:   %AssignWith.type.loc24_47.1 => constants.%AssignWith.type.7ce0d6.2
// CHECK:STDOUT:   %pattern_type.loc24_28 => constants.%pattern_type.508
// CHECK:STDOUT:   %T.patt.loc24_28.2 => constants.%T.patt.909
// CHECK:STDOUT:   %T.loc24_28.1 => constants.%T.02f
// CHECK:STDOUT:   %T.as_type.loc24_59.1 => constants.%T.as_type.cd2
// CHECK:STDOUT:   %pattern_type.loc24_57 => constants.%pattern_type.a98d1c.2
// CHECK:STDOUT:   %dst.param_patt.loc24_57.2 => constants.%dst.param_patt.95d
// CHECK:STDOUT:   %dst.patt.loc24_57.2 => constants.%dst.patt.6bf
// CHECK:STDOUT:   %pattern_type.loc24_65 => constants.%pattern_type.51d1c4.2
// CHECK:STDOUT:   %src.param_patt.loc24_65.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc24_65.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%T.f45) {
// CHECK:STDOUT:   %T.patt.loc30_16.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc30_16.1 => constants.%T.f45
// CHECK:STDOUT:   %T.as_type.loc30_40.1 => constants.%T.as_type.190
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.86a
// CHECK:STDOUT:   %dst.param_patt.loc30_38.2 => constants.%dst.param_patt.30e
// CHECK:STDOUT:   %dst.patt.loc30_38.2 => constants.%dst.patt.9a8
// CHECK:STDOUT:   %src.param_patt.loc30_46.2 => constants.%src.param_patt.43e
// CHECK:STDOUT:   %src.patt.loc30_46.2 => constants.%src.patt.ddc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignGeneric(constants.%i32, constants.%AssignWith.facet.aaa) {
// CHECK:STDOUT:   %U.patt.loc24_19.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc24_19.1 => constants.%i32
// CHECK:STDOUT:   %AssignWith.type.loc24_47.1 => constants.%AssignWith.type.c9b
// CHECK:STDOUT:   %pattern_type.loc24_28 => constants.%pattern_type.969
// CHECK:STDOUT:   %T.patt.loc24_28.2 => constants.%T.patt.67c
// CHECK:STDOUT:   %T.loc24_28.1 => constants.%AssignWith.facet.aaa
// CHECK:STDOUT:   %T.as_type.loc24_59.1 => constants.%Cell
// CHECK:STDOUT:   %pattern_type.loc24_57 => constants.%pattern_type.8af
// CHECK:STDOUT:   %dst.param_patt.loc24_57.2 => constants.%dst.param_patt.612
// CHECK:STDOUT:   %dst.patt.loc24_57.2 => constants.%dst.patt.3dd
// CHECK:STDOUT:   %pattern_type.loc24_65 => constants.%pattern_type.6b6
// CHECK:STDOUT:   %src.param_patt.loc24_65.2 => constants.%src.param_patt.346
// CHECK:STDOUT:   %src.patt.loc24_65.2 => constants.%src.patt.b24
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc24_57 => constants.%complete_type.900d31.1
// CHECK:STDOUT:   %require_complete.loc24_65 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc26 => constants.%complete_type.8d3
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.243
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.bcd
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.c99
// CHECK:STDOUT:   %.loc26_7.2 => constants.%.102
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%custom_witness.5e6b4c.1
// CHECK:STDOUT:   %impl.elem0.loc26_7.2 => constants.%Cell.Op.4dca31.1
// CHECK:STDOUT:   %specific_impl_fn.loc26_7.2 => constants.%Cell.Op.4dca31.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignGeneric(constants.%i32, constants.%AssignWith.facet.c5b) {
// CHECK:STDOUT:   %U.patt.loc24_19.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc24_19.1 => constants.%i32
// CHECK:STDOUT:   %AssignWith.type.loc24_47.1 => constants.%AssignWith.type.c9b
// CHECK:STDOUT:   %pattern_type.loc24_28 => constants.%pattern_type.969
// CHECK:STDOUT:   %T.patt.loc24_28.2 => constants.%T.patt.67c
// CHECK:STDOUT:   %T.loc24_28.1 => constants.%AssignWith.facet.c5b
// CHECK:STDOUT:   %T.as_type.loc24_59.1 => constants.%RefQual
// CHECK:STDOUT:   %pattern_type.loc24_57 => constants.%pattern_type.db9
// CHECK:STDOUT:   %dst.param_patt.loc24_57.2 => constants.%dst.param_patt.7db
// CHECK:STDOUT:   %dst.patt.loc24_57.2 => constants.%dst.patt.622
// CHECK:STDOUT:   %pattern_type.loc24_65 => constants.%pattern_type.6b6
// CHECK:STDOUT:   %src.param_patt.loc24_65.2 => constants.%src.param_patt.346
// CHECK:STDOUT:   %src.patt.loc24_65.2 => constants.%src.patt.b24
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc24_57 => constants.%complete_type.900d31.2
// CHECK:STDOUT:   %require_complete.loc24_65 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc26 => constants.%complete_type.8d3
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.243
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.bcd
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.7b9
// CHECK:STDOUT:   %.loc26_7.2 => constants.%.52d
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%custom_witness.5e6b4c.2
// CHECK:STDOUT:   %impl.elem0.loc26_7.2 => constants.%RefQual.Op
// CHECK:STDOUT:   %specific_impl_fn.loc26_7.2 => constants.%RefQual.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%Assign.facet) {
// CHECK:STDOUT:   %T.patt.loc30_16.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc30_16.1 => constants.%Assign.facet
// CHECK:STDOUT:   %T.as_type.loc30_40.1 => constants.%Cell
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8af
// CHECK:STDOUT:   %dst.param_patt.loc30_38.2 => constants.%dst.param_patt.612
// CHECK:STDOUT:   %dst.patt.loc30_38.2 => constants.%dst.patt.3dd
// CHECK:STDOUT:   %src.param_patt.loc30_46.2 => constants.%src.param_patt.e65
// CHECK:STDOUT:   %src.patt.loc30_46.2 => constants.%src.patt.3ff
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc30 => constants.%complete_type.900d31.1
// CHECK:STDOUT:   %AssignWith.type.loc32_7.2 => constants.%AssignWith.type.5ad
// CHECK:STDOUT:   %require_complete.loc32 => constants.%complete_type.86e
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.f3c
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.347
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%custom_witness.cbf
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.2ad
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.378
// CHECK:STDOUT:   %.loc32_7.2 => constants.%.e05
// CHECK:STDOUT:   %impl.elem0.loc32_7.2 => constants.%Cell.Op.4dca31.2
// CHECK:STDOUT:   %specific_impl_fn.loc32_7.2 => constants.%Cell.Op.4dca31.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- assign_carbon.carbon
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Box: type = class_type @Box [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.6b6: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, %i32 [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.7ce0d6.1: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %Self.02f0bc.1: %AssignWith.type.7ce0d6.1 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.04031f.1: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e25e27.1: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.02f0bc.1) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.11090e.1: %AssignWith.WithSelf.Op.type.e25e27.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.c9b: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.dd2: <witness> = impl_witness @Box.as.AssignWith.impl.e04.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.243: type = assoc_entity_type @AssignWith, @AssignWith(%i32) [concrete]
// CHECK:STDOUT:   %assoc0.bcd: %AssignWith.assoc_type.243 = assoc_entity element0, imports.%Core.import_ref.ed5 [concrete]
// CHECK:STDOUT:   %pattern_type.5d3: type = pattern_type %Box [concrete]
// CHECK:STDOUT:   %self.param_patt.baa: %pattern_type.5d3 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.996: %pattern_type.5d3 = wrapper_binding_pattern self, %self.param_patt.baa [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.type.c44011.1: type = fn_type @Box.as.AssignWith.impl.Op.loc8 [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.7de922.1: %Box.as.AssignWith.impl.Op.type.c44011.1 = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.bf3: %AssignWith.type.c9b = facet_value %Box, (%AssignWith.impl_witness.dd2) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a0e: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.bf3) [concrete]
// CHECK:STDOUT:   %AssignWith.type.20e: type = facet_type <@AssignWith, @AssignWith(%Box)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.431: <witness> = impl_witness @Box.as.AssignWith.impl.bfe.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.4f9: type = assoc_entity_type @AssignWith, @AssignWith(%Box) [concrete]
// CHECK:STDOUT:   %assoc0.e86: %AssignWith.assoc_type.4f9 = assoc_entity element0, imports.%Core.import_ref.ed5 [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.type.c44011.2: type = fn_type @Box.as.AssignWith.impl.Op.loc12 [concrete]
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.7de922.2: %Box.as.AssignWith.impl.Op.type.c44011.2 = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.c24: %AssignWith.type.20e = facet_value %Box, (%AssignWith.impl_witness.431) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a17: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Box, %AssignWith.facet.c24) [concrete]
// CHECK:STDOUT:   %struct_type.v.92a: type = struct_type {.v: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.e7e: <witness> = complete_type_witness %struct_type.v.92a [concrete]
// CHECK:STDOUT:   %U.patt.3a0: %pattern_type.9a587c.1 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.7ce0d6.2: type = facet_type <@AssignWith, @AssignWith(%U.67d)> [symbolic]
// CHECK:STDOUT:   %pattern_type.508: type = pattern_type %AssignWith.type.7ce0d6.2 [symbolic]
// CHECK:STDOUT:   %T.patt.909: %pattern_type.508 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.02f: %AssignWith.type.7ce0d6.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.cd2: type = facet_access_type %T.02f [symbolic]
// CHECK:STDOUT:   %pattern_type.a98d1c.2: type = pattern_type %T.as_type.cd2 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.95d: %pattern_type.a98d1c.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.6bf: %pattern_type.a98d1c.2 = wrapper_binding_pattern dst, %dst.param_patt.95d [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.2: type = pattern_type %U.67d [symbolic]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d1c4.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d1c4.2 = wrapper_binding_pattern src, %src.param_patt.b14 [symbolic]
// CHECK:STDOUT:   %AssignGeneric.type: type = fn_type @AssignGeneric [concrete]
// CHECK:STDOUT:   %AssignGeneric: %AssignGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness.412: <witness> = lookup_impl_witness %T.02f, @AssignWith, @AssignWith(%U.67d) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.04031f.2: type = assoc_entity_type @AssignWith, @AssignWith(%U.67d) [symbolic]
// CHECK:STDOUT:   %assoc0.b536b8.2: %AssignWith.assoc_type.04031f.2 = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic]
// CHECK:STDOUT:   %require_complete.106: <witness> = require_complete_type %AssignWith.type.7ce0d6.2 [symbolic]
// CHECK:STDOUT:   %assoc0.7ac: %AssignWith.assoc_type.04031f.1 = assoc_entity element0, imports.%Core.import_ref.ca7 [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.e25e27.3: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.67d, %T.02f) [symbolic]
// CHECK:STDOUT:   %.1f2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.e25e27.3, %T.02f [symbolic]
// CHECK:STDOUT:   %impl.elem0.e79: %.1f2 = impl_witness_access %AssignWith.lookup_impl_witness.412, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.a3d: <specific function> = specific_impl_function %impl.elem0.e79, @AssignWith.WithSelf.Op(%U.67d, %T.02f) [symbolic]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.2: type = pattern_type %Assign.type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.2: %pattern_type.9a587c.2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f45: %Assign.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.190: type = facet_access_type %T.f45 [symbolic]
// CHECK:STDOUT:   %pattern_type.86a: type = pattern_type %T.as_type.190 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.30e: %pattern_type.86a = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.9a8: %pattern_type.86a = wrapper_binding_pattern dst, %dst.param_patt.30e [symbolic]
// CHECK:STDOUT:   %src.param_patt.43e: %pattern_type.86a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.ddc: %pattern_type.86a = wrapper_binding_pattern src, %src.param_patt.43e [symbolic]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.type.96e7eb.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.190)> [symbolic]
// CHECK:STDOUT:   %require_complete.febf18.2: <witness> = require_complete_type %AssignWith.type.96e7eb.2 [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness.784: <witness> = lookup_impl_witness %T.f45, @AssignWith, @AssignWith(%T.as_type.190) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.66e: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.190) [symbolic]
// CHECK:STDOUT:   %assoc0.243: %AssignWith.assoc_type.66e = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.e6f: %AssignWith.type.96e7eb.2 = facet_value %T.as_type.190, (%AssignWith.lookup_impl_witness.784) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.fda: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.190, %AssignWith.facet.e6f) [symbolic]
// CHECK:STDOUT:   %.c47: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.fda, %AssignWith.facet.e6f [symbolic]
// CHECK:STDOUT:   %impl.elem0.50e: %.c47 = impl_witness_access %AssignWith.lookup_impl_witness.784, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.194: <specific function> = specific_impl_function %impl.elem0.50e, @AssignWith.WithSelf.Op(%T.as_type.190, %AssignWith.facet.e6f) [symbolic]
// CHECK:STDOUT:   %b1.patt: %pattern_type.5d3 = ref_binding_pattern b1 [concrete]
// CHECK:STDOUT:   %b1.var_patt: %pattern_type.5d3 = var_pattern %b1.patt [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.v.ef9: type = struct_type {.v: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct.220: %struct_type.v.ef9 = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.914: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e74: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0e9(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.845: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e74 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.a2a: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.1aa, @Core.IntLiteral.as.ImplicitAs.impl.0e9(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.2ba: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0e9(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.2ba = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.914 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.a2a) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.8eb: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.b7a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.8eb, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.094: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.953: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.0c6: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Box.val.916: %Box = struct_value (%int_1.0c6) [concrete]
// CHECK:STDOUT:   %b2.patt: %pattern_type.5d3 = ref_binding_pattern b2 [concrete]
// CHECK:STDOUT:   %b2.var_patt: %pattern_type.5d3 = var_pattern %b2.patt [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %struct.5dc: %struct_type.v.ef9 = struct_value (%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9f3: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.e39 [concrete]
// CHECK:STDOUT:   %bound_method.3cb: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.295: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Box.val.76a: %Box = struct_value (%int_2.295) [concrete]
// CHECK:STDOUT:   %.2c0: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.a0e, %AssignWith.facet.bf3 [concrete]
// CHECK:STDOUT:   %.76c: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.a17, %AssignWith.facet.c24 [concrete]
// CHECK:STDOUT:   %pattern_type.969: type = pattern_type %AssignWith.type.c9b [concrete]
// CHECK:STDOUT:   %T.patt.67c: %pattern_type.969 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %dst.param_patt.371: %pattern_type.5d3 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.7e4: %pattern_type.5d3 = wrapper_binding_pattern dst, %dst.param_patt.371 [concrete]
// CHECK:STDOUT:   %src.param_patt.346: %pattern_type.6b6 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.b24: %pattern_type.6b6 = wrapper_binding_pattern src, %src.param_patt.346 [concrete]
// CHECK:STDOUT:   %AssignGeneric.specific_fn: <specific function> = specific_function %AssignGeneric, @AssignGeneric(%i32, %AssignWith.facet.bf3) [concrete]
// CHECK:STDOUT:   %complete_type.74e: <witness> = complete_type_witness %AssignWith.type.20e [concrete]
// CHECK:STDOUT:   %Assign.facet: %Assign.type = facet_value %Box, (%AssignWith.impl_witness.431) [concrete]
// CHECK:STDOUT:   %src.param_patt.1e8: %pattern_type.5d3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.62e: %pattern_type.5d3 = wrapper_binding_pattern src, %src.param_patt.1e8 [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet) [concrete]
// CHECK:STDOUT:   %self.param_patt.705: %pattern_type.6b6 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.70d: %pattern_type.6b6 = wrapper_binding_pattern self, %self.param_patt.705 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.1: type = fn_type @Destroy.WithSelf.SubobjectDestroy.loc31_3.1 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.d01daf.1: %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.type.ef016f.1: type = fn_type @Destroy.WithSelf.Op.loc31_3.1 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.403171.1: %Destroy.WithSelf.Op.type.ef016f.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.type.fbceb5.1: type = fn_type @Destroy.WithSelf.SelfDestruct.loc31_3.1 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.db3fdb.1: %Destroy.WithSelf.SelfDestruct.type.fbceb5.1 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.25f: type = pattern_type %struct_type.v.92a [concrete]
// CHECK:STDOUT:   %self.param_patt.f4d: %pattern_type.25f = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.326: %pattern_type.25f = wrapper_binding_pattern self, %self.param_patt.f4d [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.2: type = fn_type @Destroy.WithSelf.SubobjectDestroy.loc31_3.2 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.d01daf.2: %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.type.ef016f.2: type = fn_type @Destroy.WithSelf.Op.loc31_3.2 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.403171.2: %Destroy.WithSelf.Op.type.ef016f.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.3: type = fn_type @Destroy.WithSelf.SubobjectDestroy.loc31_3.3 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.d01daf.3: %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.3 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.type.ef016f.3: type = fn_type @Destroy.WithSelf.Op.loc31_3.3 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.Op.403171.3: %Destroy.WithSelf.Op.type.ef016f.3 = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.type.fbceb5.3: type = fn_type @Destroy.WithSelf.SelfDestruct.loc31_3.3 [concrete]
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.db3fdb.3: %Destroy.WithSelf.SelfDestruct.type.fbceb5.3 = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type.8d3: <witness> = complete_type_witness %AssignWith.type.c9b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.aaa: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.7ac)]
// CHECK:STDOUT:   %Core.import_ref.ed5: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.e25e27.1) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.11090e.1)]
// CHECK:STDOUT:   %Core.import_ref.ca7 = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.edf: @Core.IntLiteral.as.ImplicitAs.impl.0e9.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.e74) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0e9.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.845)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.1aa = impl_witness_table (%Core.import_ref.edf), @Core.IntLiteral.as.ImplicitAs.impl.0e9 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.decl.763c71.1: %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.1 = fn_decl @Destroy.WithSelf.SubobjectDestroy.loc31_3.1 [concrete = constants.%Destroy.WithSelf.SubobjectDestroy.d01daf.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.6b6 = ref_param_pattern [concrete = constants.%self.param_patt.705]
// CHECK:STDOUT:     %self.patt: %pattern_type.6b6 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.70d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %i32 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %i32 = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.WithSelf.Op.decl.5f94cf.1: %Destroy.WithSelf.Op.type.ef016f.1 = fn_decl @Destroy.WithSelf.Op.loc31_3.1 [concrete = constants.%Destroy.WithSelf.Op.403171.1] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.6b6 = ref_param_pattern [concrete = constants.%self.param_patt.705]
// CHECK:STDOUT:     %self.patt: %pattern_type.6b6 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.70d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %i32 = ref_param call_param0
// CHECK:STDOUT:     %self: ref %i32 = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.decl.763c71.2: %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.2 = fn_decl @Destroy.WithSelf.SubobjectDestroy.loc31_3.2 [concrete = constants.%Destroy.WithSelf.SubobjectDestroy.d01daf.2] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.25f = ref_param_pattern [concrete = constants.%self.param_patt.f4d]
// CHECK:STDOUT:     %self.patt: %pattern_type.25f = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.326]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %struct_type.v.92a = ref_param call_param0
// CHECK:STDOUT:     %self: ref %struct_type.v.92a = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.WithSelf.Op.decl.5f94cf.2: %Destroy.WithSelf.Op.type.ef016f.2 = fn_decl @Destroy.WithSelf.Op.loc31_3.2 [concrete = constants.%Destroy.WithSelf.Op.403171.2] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.25f = ref_param_pattern [concrete = constants.%self.param_patt.f4d]
// CHECK:STDOUT:     %self.patt: %pattern_type.25f = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.326]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %struct_type.v.92a = ref_param call_param0
// CHECK:STDOUT:     %self: ref %struct_type.v.92a = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.decl.763c71.3: %Destroy.WithSelf.SubobjectDestroy.type.dfcbdb.3 = fn_decl @Destroy.WithSelf.SubobjectDestroy.loc31_3.3 [concrete = constants.%Destroy.WithSelf.SubobjectDestroy.d01daf.3] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.5d3 = ref_param_pattern [concrete = constants.%self.param_patt.baa]
// CHECK:STDOUT:     %self.patt: %pattern_type.5d3 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.996]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %Box = ref_param call_param0
// CHECK:STDOUT:     %self: ref %Box = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.WithSelf.Op.decl.5f94cf.3: %Destroy.WithSelf.Op.type.ef016f.3 = fn_decl @Destroy.WithSelf.Op.loc31_3.3 [concrete = constants.%Destroy.WithSelf.Op.403171.3] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.5d3 = ref_param_pattern [concrete = constants.%self.param_patt.baa]
// CHECK:STDOUT:     %self.patt: %pattern_type.5d3 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.996]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %Box = ref_param call_param0
// CHECK:STDOUT:     %self: ref %Box = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignGeneric(%U.loc16_19.2: type, %T.loc16_28.2: @AssignGeneric.%AssignWith.type.loc16_47.1 (%AssignWith.type.7ce0d6.2)) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %AssignWith.type.loc16_47.1 [symbolic = %require_complete.loc18 (constants.%require_complete.106)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%U.loc16_19.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.04031f.2)]
// CHECK:STDOUT:   %assoc0: @AssignGeneric.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.2) = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic = %assoc0 (constants.%assoc0.b536b8.2)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.loc16_19.1, %T.loc16_28.1) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.e25e27.3)]
// CHECK:STDOUT:   %.loc18_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %T.loc16_28.1 [symbolic = %.loc18_7.2 (constants.%.1f2)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc16_28.1, @AssignWith, @AssignWith(%U.loc16_19.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness.412)]
// CHECK:STDOUT:   %impl.elem0.loc18_7.2: @AssignGeneric.%.loc18_7.2 (%.1f2) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc18_7.2 (constants.%impl.elem0.e79)]
// CHECK:STDOUT:   %specific_impl_fn.loc18_7.2: <specific function> = specific_impl_function %impl.elem0.loc18_7.2, @AssignWith.WithSelf.Op(%U.loc16_19.1, %T.loc16_28.1) [symbolic = %specific_impl_fn.loc18_7.2 (constants.%specific_impl_fn.a3d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignGeneric.%T.as_type.loc16_59.1 (%T.as_type.cd2), %src.param: @AssignGeneric.%U.loc16_19.1 (%U.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignGeneric.%T.as_type.loc16_59.1 (%T.as_type.cd2) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignGeneric.%U.loc16_19.1 (%U.67d) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc18: type = facet_type <@AssignWith, @AssignWith(constants.%U.67d)> [symbolic = %AssignWith.type.loc16_47.1 (constants.%AssignWith.type.7ce0d6.2)]
// CHECK:STDOUT:     %.loc18_7.1: @AssignGeneric.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.2) = specific_constant imports.%Core.import_ref.aaa, @AssignWith.WithSelf(constants.%U.67d, constants.%Self.02f0bc.1) [symbolic = %assoc0 (constants.%assoc0.b536b8.2)]
// CHECK:STDOUT:     %Op.ref: @AssignGeneric.%AssignWith.assoc_type (%AssignWith.assoc_type.04031f.2) = name_ref Op, %.loc18_7.1 [symbolic = %assoc0 (constants.%assoc0.b536b8.2)]
// CHECK:STDOUT:     %impl.elem0.loc18_7.1: @AssignGeneric.%.loc18_7.2 (%.1f2) = impl_witness_access constants.%AssignWith.lookup_impl_witness.412, element0 [symbolic = %impl.elem0.loc18_7.2 (constants.%impl.elem0.e79)]
// CHECK:STDOUT:     %bound_method.loc18_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc18_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc18_7.1: <specific function> = specific_impl_function %impl.elem0.loc18_7.1, @AssignWith.WithSelf.Op(constants.%U.67d, constants.%T.02f) [symbolic = %specific_impl_fn.loc18_7.2 (constants.%specific_impl_fn.a3d)]
// CHECK:STDOUT:     %bound_method.loc18_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc18_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc18_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignSame(%T.loc22_16.2: %Assign.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc24_7.2: type = facet_type <@AssignWith, @AssignWith(%T.as_type.loc22_40.1)> [symbolic = %AssignWith.type.loc24_7.2 (constants.%AssignWith.type.96e7eb.2)]
// CHECK:STDOUT:   %require_complete.loc24: <witness> = require_complete_type %AssignWith.type.loc24_7.2 [symbolic = %require_complete.loc24 (constants.%require_complete.febf18.2)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%T.as_type.loc22_40.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.66e)]
// CHECK:STDOUT:   %assoc0: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.66e) = assoc_entity element0, imports.%Core.import_ref.ed5 [symbolic = %assoc0 (constants.%assoc0.243)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc22_16.1, @AssignWith, @AssignWith(%T.as_type.loc22_40.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness.784)]
// CHECK:STDOUT:   %AssignWith.facet: @AssignSame.%AssignWith.type.loc24_7.2 (%AssignWith.type.96e7eb.2) = facet_value %T.as_type.loc22_40.1, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.e6f)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%T.as_type.loc22_40.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.fda)]
// CHECK:STDOUT:   %.loc24_7.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc24_7.2 (constants.%.c47)]
// CHECK:STDOUT:   %impl.elem0.loc24_7.2: @AssignSame.%.loc24_7.2 (%.c47) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc24_7.2 (constants.%impl.elem0.50e)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_7.2: <specific function> = specific_impl_function %impl.elem0.loc24_7.2, @AssignWith.WithSelf.Op(%T.as_type.loc22_40.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc24_7.2 (constants.%specific_impl_fn.194)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignSame.%T.as_type.loc22_40.1 (%T.as_type.190), %src.param: @AssignSame.%T.as_type.loc22_40.1 (%T.as_type.190)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignSame.%T.as_type.loc22_40.1 (%T.as_type.190) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignSame.%T.as_type.loc22_40.1 (%T.as_type.190) = name_ref src, %src
// CHECK:STDOUT:     %AssignWith.type.loc24_7.1: type = facet_type <@AssignWith, @AssignWith(constants.%T.as_type.190)> [symbolic = %AssignWith.type.loc24_7.2 (constants.%AssignWith.type.96e7eb.2)]
// CHECK:STDOUT:     %.loc24_7.1: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.66e) = specific_constant imports.%Core.import_ref.aaa, @AssignWith.WithSelf(constants.%T.as_type.190, constants.%Self.02f0bc.1) [symbolic = %assoc0 (constants.%assoc0.243)]
// CHECK:STDOUT:     %Op.ref: @AssignSame.%AssignWith.assoc_type (%AssignWith.assoc_type.66e) = name_ref Op, %.loc24_7.1 [symbolic = %assoc0 (constants.%assoc0.243)]
// CHECK:STDOUT:     %impl.elem0.loc24_7.1: @AssignSame.%.loc24_7.2 (%.c47) = impl_witness_access constants.%AssignWith.lookup_impl_witness.784, element0 [symbolic = %impl.elem0.loc24_7.2 (constants.%impl.elem0.50e)]
// CHECK:STDOUT:     %bound_method.loc24_7.1: <bound method> = bound_method %dst.ref, %impl.elem0.loc24_7.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_7.1: <specific function> = specific_impl_function %impl.elem0.loc24_7.1, @AssignWith.WithSelf.Op(constants.%T.as_type.190, constants.%AssignWith.facet.e6f) [symbolic = %specific_impl_fn.loc24_7.2 (constants.%specific_impl_fn.194)]
// CHECK:STDOUT:     %bound_method.loc24_7.2: <bound method> = bound_method %dst.ref, %specific_impl_fn.loc24_7.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc24_7.2(%dst.ref, %src.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TestCarbon(%x.param: %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b1.var: ref %Box = var_storage %b1.var_patt
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc30_24.1: %struct_type.v.ef9 = struct_literal (%int_1) [concrete = constants.%struct.220]
// CHECK:STDOUT:   %impl.elem0.loc30: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc30_24.1: <bound method> = bound_method %int_1, %impl.elem0.loc30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.094]
// CHECK:STDOUT:   %specific_fn.loc30: <specific function> = specific_function %impl.elem0.loc30, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc30_24.2: <bound method> = bound_method %int_1, %specific_fn.loc30 [concrete = constants.%bound_method.953]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30: init %i32 = call %bound_method.loc30_24.2(%int_1) [concrete = constants.%int_1.0c6]
// CHECK:STDOUT:   %.loc30_24.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30 [concrete = constants.%int_1.0c6]
// CHECK:STDOUT:   %.loc30_24.3: ref %i32 = class_element_access %b1.var, element0
// CHECK:STDOUT:   %.loc30_24.4: init %i32 to %.loc30_24.3 = in_place_init %.loc30_24.2 [concrete = constants.%int_1.0c6]
// CHECK:STDOUT:   %.loc30_24.5: init %Box to %b1.var = class_init (%.loc30_24.4) [concrete = constants.%Box.val.916]
// CHECK:STDOUT:   %.loc30_3: init %Box = converted %.loc30_24.1, %.loc30_24.5 [concrete = constants.%Box.val.916]
// CHECK:STDOUT:   assign %b1.var, %.loc30_3
// CHECK:STDOUT:   %Box.ref.loc30: type = name_ref Box, file.%Box.decl [concrete = constants.%Box]
// CHECK:STDOUT:   %b1: ref %Box = wrapper_binding b1, %b1.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b1.patt: %pattern_type.5d3 = ref_binding_pattern b1 [concrete = constants.%b1.patt]
// CHECK:STDOUT:     %b1.var_patt: %pattern_type.5d3 = var_pattern %b1.patt [concrete = constants.%b1.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b2.var: ref %Box = var_storage %b2.var_patt
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc31_24.1: %struct_type.v.ef9 = struct_literal (%int_2) [concrete = constants.%struct.5dc]
// CHECK:STDOUT:   %impl.elem0.loc31: %.b7a = impl_witness_access constants.%ImplicitAs.impl_witness.a2a, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.e39]
// CHECK:STDOUT:   %bound_method.loc31_24.1: <bound method> = bound_method %int_2, %impl.elem0.loc31 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9f3]
// CHECK:STDOUT:   %specific_fn.loc31: <specific function> = specific_function %impl.elem0.loc31, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc31_24.2: <bound method> = bound_method %int_2, %specific_fn.loc31 [concrete = constants.%bound_method.3cb]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31: init %i32 = call %bound_method.loc31_24.2(%int_2) [concrete = constants.%int_2.295]
// CHECK:STDOUT:   %.loc31_24.2: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31 [concrete = constants.%int_2.295]
// CHECK:STDOUT:   %.loc31_24.3: ref %i32 = class_element_access %b2.var, element0
// CHECK:STDOUT:   %.loc31_24.4: init %i32 to %.loc31_24.3 = in_place_init %.loc31_24.2 [concrete = constants.%int_2.295]
// CHECK:STDOUT:   %.loc31_24.5: init %Box to %b2.var = class_init (%.loc31_24.4) [concrete = constants.%Box.val.76a]
// CHECK:STDOUT:   %.loc31_3: init %Box = converted %.loc31_24.1, %.loc31_24.5 [concrete = constants.%Box.val.76a]
// CHECK:STDOUT:   assign %b2.var, %.loc31_3
// CHECK:STDOUT:   %Box.ref.loc31: type = name_ref Box, file.%Box.decl [concrete = constants.%Box]
// CHECK:STDOUT:   %b2: ref %Box = wrapper_binding b2, %b2.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b2.patt: %pattern_type.5d3 = ref_binding_pattern b2 [concrete = constants.%b2.patt]
// CHECK:STDOUT:     %b2.var_patt: %pattern_type.5d3 = var_pattern %b2.patt [concrete = constants.%b2.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b1.ref.loc32: ref %Box = name_ref b1, %b1
// CHECK:STDOUT:   %x.ref.loc32: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc32: %.2c0 = impl_witness_access constants.%AssignWith.impl_witness.dd2, element0 [concrete = constants.%Box.as.AssignWith.impl.Op.7de922.1]
// CHECK:STDOUT:   %bound_method.loc32: <bound method> = bound_method %b1.ref.loc32, %impl.elem0.loc32
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.call.loc32: init %empty_tuple.type = call %bound_method.loc32(%b1.ref.loc32, %x.ref.loc32)
// CHECK:STDOUT:   %b1.ref.loc33: ref %Box = name_ref b1, %b1
// CHECK:STDOUT:   %b2.ref.loc33: ref %Box = name_ref b2, %b2
// CHECK:STDOUT:   %impl.elem0.loc33: %.76c = impl_witness_access constants.%AssignWith.impl_witness.431, element0 [concrete = constants.%Box.as.AssignWith.impl.Op.7de922.2]
// CHECK:STDOUT:   %bound_method.loc33: <bound method> = bound_method %b1.ref.loc33, %impl.elem0.loc33
// CHECK:STDOUT:   %.loc33: %Box = acquire_value %b2.ref.loc33
// CHECK:STDOUT:   %Box.as.AssignWith.impl.Op.call.loc33: init %empty_tuple.type = call %bound_method.loc33(%b1.ref.loc33, %.loc33)
// CHECK:STDOUT:   %AssignGeneric.ref: %AssignGeneric.type = name_ref AssignGeneric, file.%AssignGeneric.decl [concrete = constants.%AssignGeneric]
// CHECK:STDOUT:   %b1.ref.loc34: ref %Box = name_ref b1, %b1
// CHECK:STDOUT:   %.loc34_17: %Box = ref_tag %b1.ref.loc34
// CHECK:STDOUT:   %x.ref.loc34: %i32 = name_ref x, %x
// CHECK:STDOUT:   %AssignWith.facet: %AssignWith.type.c9b = facet_value constants.%Box, (constants.%AssignWith.impl_witness.dd2) [concrete = constants.%AssignWith.facet.bf3]
// CHECK:STDOUT:   %.loc34_26: %AssignWith.type.c9b = converted constants.%Box, %AssignWith.facet [concrete = constants.%AssignWith.facet.bf3]
// CHECK:STDOUT:   %AssignGeneric.specific_fn: <specific function> = specific_function %AssignGeneric.ref, @AssignGeneric(constants.%i32, constants.%AssignWith.facet.bf3) [concrete = constants.%AssignGeneric.specific_fn]
// CHECK:STDOUT:   %AssignGeneric.call: init %empty_tuple.type = call %AssignGeneric.specific_fn(%b1.ref.loc34, %x.ref.loc34)
// CHECK:STDOUT:   %AssignSame.ref: %AssignSame.type = name_ref AssignSame, file.%AssignSame.decl [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %b1.ref.loc35: ref %Box = name_ref b1, %b1
// CHECK:STDOUT:   %.loc35_14: %Box = ref_tag %b1.ref.loc35
// CHECK:STDOUT:   %b2.ref.loc35: ref %Box = name_ref b2, %b2
// CHECK:STDOUT:   %Assign.facet.loc35_24.1: %Assign.type = facet_value constants.%Box, (constants.%AssignWith.impl_witness.431) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc35_24.1: %Assign.type = converted constants.%Box, %Assign.facet.loc35_24.1 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc35_24.2: %Assign.type = facet_value constants.%Box, (constants.%AssignWith.impl_witness.431) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc35_24.2: %Assign.type = converted constants.%Box, %Assign.facet.loc35_24.2 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc35_24.3: %Assign.type = facet_value constants.%Box, (constants.%AssignWith.impl_witness.431) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc35_24.3: %Assign.type = converted constants.%Box, %Assign.facet.loc35_24.3 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %Assign.facet.loc35_24.4: %Assign.type = facet_value constants.%Box, (constants.%AssignWith.impl_witness.431) [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %.loc35_24.4: %Assign.type = converted constants.%Box, %Assign.facet.loc35_24.4 [concrete = constants.%Assign.facet]
// CHECK:STDOUT:   %AssignSame.specific_fn: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet) [concrete = constants.%AssignSame.specific_fn]
// CHECK:STDOUT:   %.loc35_22: %Box = acquire_value %b2.ref.loc35
// CHECK:STDOUT:   %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn(%b1.ref.loc35, %.loc35_22)
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound.loc31: <bound method> = bound_method %b2.var, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.3
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call.loc31: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound.loc31(%b2.var)
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound.loc30: <bound method> = bound_method %b1.var, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.3
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call.loc30: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound.loc30(%b1.var)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SubobjectDestroy.loc31_3.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.Op.loc31_3.1(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SelfDestruct.loc31_3.1(%self.param: ref %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Destroy.WithSelf.Op.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.Op.decl.5f94cf.1(%self.param)
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.SubobjectDestroy.decl.763c71.1(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SubobjectDestroy.loc31_3.2(%self.param: ref %struct_type.v.92a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc31: ref %i32 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound: <bound method> = bound_method %.loc31, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.1
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound(%.loc31)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.Op.loc31_3.2(%self.param: ref %struct_type.v.92a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SelfDestruct.loc31_3.2(%self.param: ref %struct_type.v.92a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Destroy.WithSelf.Op.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.Op.decl.5f94cf.2(%self.param)
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.SubobjectDestroy.decl.763c71.2(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SubobjectDestroy.loc31_3.3(%self.param: ref %Box) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %Box.elem = name_ref v, @Box.%field_decl [concrete = @Box.%field_decl]
// CHECK:STDOUT:   %.loc31: ref %i32 = class_element_access %self.param, element0
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.bound: <bound method> = bound_method %.loc31, constants.%Destroy.WithSelf.SelfDestruct.db3fdb.1
// CHECK:STDOUT:   %Destroy.WithSelf.SelfDestruct.call: init %empty_tuple.type = call %Destroy.WithSelf.SelfDestruct.bound(%.loc31)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.Op.loc31_3.3(%self.param: ref %Box) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Destroy.WithSelf.SelfDestruct.loc31_3.3(%self.param: ref %Box) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Destroy.WithSelf.Op.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.Op.decl.5f94cf.3(%self.param)
// CHECK:STDOUT:   %Destroy.WithSelf.SubobjectDestroy.call: init %empty_tuple.type = call generated.%Destroy.WithSelf.SubobjectDestroy.decl.763c71.3(%self.param)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignGeneric(constants.%U.67d, constants.%T.02f) {
// CHECK:STDOUT:   %U.patt.loc16_19.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc16_19.1 => constants.%U.67d
// CHECK:STDOUT:   %AssignWith.type.loc16_47.1 => constants.%AssignWith.type.7ce0d6.2
// CHECK:STDOUT:   %pattern_type.loc16_28 => constants.%pattern_type.508
// CHECK:STDOUT:   %T.patt.loc16_28.2 => constants.%T.patt.909
// CHECK:STDOUT:   %T.loc16_28.1 => constants.%T.02f
// CHECK:STDOUT:   %T.as_type.loc16_59.1 => constants.%T.as_type.cd2
// CHECK:STDOUT:   %pattern_type.loc16_57 => constants.%pattern_type.a98d1c.2
// CHECK:STDOUT:   %dst.param_patt.loc16_57.2 => constants.%dst.param_patt.95d
// CHECK:STDOUT:   %dst.patt.loc16_57.2 => constants.%dst.patt.6bf
// CHECK:STDOUT:   %pattern_type.loc16_65 => constants.%pattern_type.51d1c4.2
// CHECK:STDOUT:   %src.param_patt.loc16_65.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc16_65.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%T.f45) {
// CHECK:STDOUT:   %T.patt.loc22_16.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc22_16.1 => constants.%T.f45
// CHECK:STDOUT:   %T.as_type.loc22_40.1 => constants.%T.as_type.190
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.86a
// CHECK:STDOUT:   %dst.param_patt.loc22_38.2 => constants.%dst.param_patt.30e
// CHECK:STDOUT:   %dst.patt.loc22_38.2 => constants.%dst.patt.9a8
// CHECK:STDOUT:   %src.param_patt.loc22_46.2 => constants.%src.param_patt.43e
// CHECK:STDOUT:   %src.patt.loc22_46.2 => constants.%src.patt.ddc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignGeneric(constants.%i32, constants.%AssignWith.facet.bf3) {
// CHECK:STDOUT:   %U.patt.loc16_19.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc16_19.1 => constants.%i32
// CHECK:STDOUT:   %AssignWith.type.loc16_47.1 => constants.%AssignWith.type.c9b
// CHECK:STDOUT:   %pattern_type.loc16_28 => constants.%pattern_type.969
// CHECK:STDOUT:   %T.patt.loc16_28.2 => constants.%T.patt.67c
// CHECK:STDOUT:   %T.loc16_28.1 => constants.%AssignWith.facet.bf3
// CHECK:STDOUT:   %T.as_type.loc16_59.1 => constants.%Box
// CHECK:STDOUT:   %pattern_type.loc16_57 => constants.%pattern_type.5d3
// CHECK:STDOUT:   %dst.param_patt.loc16_57.2 => constants.%dst.param_patt.371
// CHECK:STDOUT:   %dst.patt.loc16_57.2 => constants.%dst.patt.7e4
// CHECK:STDOUT:   %pattern_type.loc16_65 => constants.%pattern_type.6b6
// CHECK:STDOUT:   %src.param_patt.loc16_65.2 => constants.%src.param_patt.346
// CHECK:STDOUT:   %src.patt.loc16_65.2 => constants.%src.patt.b24
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_57 => constants.%complete_type.e7e
// CHECK:STDOUT:   %require_complete.loc16_65 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.8d3
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.243
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.bcd
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.a0e
// CHECK:STDOUT:   %.loc18_7.2 => constants.%.2c0
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.dd2
// CHECK:STDOUT:   %impl.elem0.loc18_7.2 => constants.%Box.as.AssignWith.impl.Op.7de922.1
// CHECK:STDOUT:   %specific_impl_fn.loc18_7.2 => constants.%Box.as.AssignWith.impl.Op.7de922.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignSame(constants.%Assign.facet) {
// CHECK:STDOUT:   %T.patt.loc22_16.2 => constants.%T.patt.3a0592.2
// CHECK:STDOUT:   %T.loc22_16.1 => constants.%Assign.facet
// CHECK:STDOUT:   %T.as_type.loc22_40.1 => constants.%Box
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.5d3
// CHECK:STDOUT:   %dst.param_patt.loc22_38.2 => constants.%dst.param_patt.371
// CHECK:STDOUT:   %dst.patt.loc22_38.2 => constants.%dst.patt.7e4
// CHECK:STDOUT:   %src.param_patt.loc22_46.2 => constants.%src.param_patt.1e8
// CHECK:STDOUT:   %src.patt.loc22_46.2 => constants.%src.patt.62e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc22 => constants.%complete_type.e7e
// CHECK:STDOUT:   %AssignWith.type.loc24_7.2 => constants.%AssignWith.type.20e
// CHECK:STDOUT:   %require_complete.loc24 => constants.%complete_type.74e
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.4f9
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.e86
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.431
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.c24
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.a17
// CHECK:STDOUT:   %.loc24_7.2 => constants.%.76c
// CHECK:STDOUT:   %impl.elem0.loc24_7.2 => constants.%Box.as.AssignWith.impl.Op.7de922.2
// CHECK:STDOUT:   %specific_impl_fn.loc24_7.2 => constants.%Box.as.AssignWith.impl.Op.7de922.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
