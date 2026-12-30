// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/template.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/template.carbon

// --- class_template.h

struct Base {};

template<typename T> struct A : Base {
  void f() const;
  T n;
};

using Ai32 = A<int>;
using Ai16 = A<short>;

// --- use_class_template.carbon

library "[[@TEST_NAME]]";

import Cpp library "class_template.h";

fn F(x: Cpp.Ai32) -> i32 {
  // Trigger instantiation through name lookup.
  //@dump-sem-ir-begin
  x.f();
  return x.n;
  //@dump-sem-ir-end
}

fn G(p: Cpp.Ai16*) -> Cpp.Base* {
  // Trigger instantiation through type completion.
  //@dump-sem-ir-begin
  return p;
  //@dump-sem-ir-end
}

// --- instantiation_error.h

template<typename T> struct X {
  // CHECK:STDERR:        ╷ ╭── included from: fail_use_instantiation_error.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./instantiation_error.h:[[@LINE+19]]:25
  // CHECK:STDERR:        │ template<typename T> struct X {
  // CHECK:STDERR:        ·                             ┬
  // CHECK:STDERR:        ·                             ╰──┤ in instantiation of template class 'X<int>'
  // CHECK:STDERR:        ·                                │ requested here
  // CHECK:STDERR:        ·                                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   using type = typename T::member;
  // CHECK:STDERR:        ·                         ┳
  // CHECK:STDERR:        ·                         ┗━━┫ error: type 'int' cannot be used prior to '::'
  // CHECK:STDERR:        ·                            ┃        because it has no members
  // CHECK:STDERR:        ·                            ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_use_instantiation_error.carbon
  // CHECK:STDERR:        │ var y: Cpp.Xint.r#type = 0;
  // CHECK:STDERR:        ·        ───────┬───────
  // CHECK:STDERR:        ·               ╰──┤ in completion of type `Cpp.X` here [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  using type = typename T::member;
};

struct Y {
  using member = int;
};

using XY = X<Y>;
using Xint = X<int>;

// --- fail_use_instantiation_error.carbon

library "[[@TEST_NAME]]";

import Cpp library "instantiation_error.h";

//@dump-sem-ir-begin
var x: Cpp.XY.r#type = 0;

var y: Cpp.Xint.r#type = 0;
//@dump-sem-ir-end

// --- use_indirect_class_template.carbon

library "[[@TEST_NAME]]";

import Cpp;
inline Cpp '''
template<typename T> struct wrap_iter {};
template<typename T> struct vector {
  using iterator = wrap_iter<T*>;
  iterator begin();
};
''';

fn F() {
  var v: Cpp.vector(i32);
  v.begin();
}

// --- use_carbon_class_generic_in_cpp_template_param.carbon

library "[[@TEST_NAME]]";
import Cpp inline '''
template<typename T>
struct C {
  T t;
};
''';

//@dump-sem-ir-begin
class B(T: type) {
  var a: Cpp.C(T);
}

fn F(ref b: B(i32)) {
  b.a.t = 123;
}
//@dump-sem-ir-end

// --- let_cpp_template_constructor.carbon

library "[[@TEST_NAME]]";
import Cpp inline '''
template<typename T>
struct D {};
''';

//@dump-sem-ir-begin
fn F(generic T: type) {
  let unused a: Cpp.D(T) = Cpp.D(T).D();
}

fn G() {
  F(i32);
}
//@dump-sem-ir-end

// --- var_cpp_template_constructor.carbon

library "[[@TEST_NAME]]";
import Cpp inline '''
template<typename T>
struct E {};
''';

//@dump-sem-ir-begin
fn F(generic T: type) {
  var unused a: Cpp.E(T) = Cpp.E(T).E();
}
//@dump-sem-ir-end

fn G() {
  F(i32);
}

// CHECK:STDOUT: --- use_class_template.carbon = $use_class_template
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A.614: type = class_type @A.1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Base: type = class_type @Base [concrete]
// CHECK:STDOUT:   %A.elem.c38: type = unbound_element_type %A.614, %i32 [concrete]
// CHECK:STDOUT:   %A.f.cpp_overload_set.type: type = cpp_overload_set_type @A.f.cpp_overload_set [concrete]
// CHECK:STDOUT:   %A.f.cpp_overload_set.value: %A.f.cpp_overload_set.type = cpp_overload_set_value @A.f.cpp_overload_set [concrete]
// CHECK:STDOUT:   %f__carbon_thunk.type: type = fn_type @f__carbon_thunk [concrete]
// CHECK:STDOUT:   %f__carbon_thunk: %f__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %A.e3f: type = class_type @A.2 [concrete]
// CHECK:STDOUT:   %ptr.bc0: type = ptr_type %A.e3f [concrete]
// CHECK:STDOUT:   %ptr.0e0: type = ptr_type %Base [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.69b: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%Base) [concrete]
// CHECK:STDOUT:   %Copy.facet.6c9: %Copy.type = facet_value %ptr.0e0, (%Copy.impl_witness.69b) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.3eb: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.6c9) [concrete]
// CHECK:STDOUT:   %.0ff: type = fn_type_with_self_type %Copy.WithSelf.Op.type.3eb, %Copy.facet.6c9 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.1bd: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%Base) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.4c5: %ptr.as.Copy.impl.Op.type.1bd = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %ptr.as.Copy.impl.Op.4c5, @ptr.as.Copy.impl.Op(%Base) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %A.f.cpp_overload_set.value: %A.f.cpp_overload_set.type = cpp_overload_set_value @A.f.cpp_overload_set [concrete = constants.%A.f.cpp_overload_set.value]
// CHECK:STDOUT:   %f__carbon_thunk.decl: %f__carbon_thunk.type = fn_decl @f__carbon_thunk [concrete = constants.%f__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/parts/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: %A.614) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %x.ref.loc9: %A.614 = name_ref x, %x
// CHECK:STDOUT:   %f.ref: %A.f.cpp_overload_set.type = name_ref f, imports.%A.f.cpp_overload_set.value [concrete = constants.%A.f.cpp_overload_set.value]
// CHECK:STDOUT:   %bound_method.loc9: <bound method> = bound_method %x.ref.loc9, %f.ref
// CHECK:STDOUT:   %f__carbon_thunk.call: init %empty_tuple.type = call imports.%f__carbon_thunk.decl(%x.ref.loc9)
// CHECK:STDOUT:   %x.ref.loc10: %A.614 = name_ref x, %x
// CHECK:STDOUT:   %n.ref: %A.elem.c38 = name_ref n, @A.1.%field_decl [concrete = @A.1.%field_decl]
// CHECK:STDOUT:   %.loc10_11.1: ref %i32 = class_element_access %x.ref.loc10, element1
// CHECK:STDOUT:   %.loc10_11.2: %i32 = acquire_value %.loc10_11.1
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc10_11.1: <bound method> = bound_method %.loc10_11.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_11.2: <bound method> = bound_method %.loc10_11.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_11.2(%.loc10_11.2)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G(%p.param: %ptr.bc0) -> out %return.param: %ptr.0e0 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.bc0 = name_ref p, %p
// CHECK:STDOUT:   %.loc17_11.1: ref %A.e3f = deref %p.ref
// CHECK:STDOUT:   %.loc17_11.2: ref %Base = class_element_access %.loc17_11.1, element0
// CHECK:STDOUT:   %addr: %ptr.0e0 = addr_of %.loc17_11.2
// CHECK:STDOUT:   %.loc17_11.3: %ptr.0e0 = converted %p.ref, %addr
// CHECK:STDOUT:   %impl.elem0: %.0ff = impl_witness_access constants.%Copy.impl_witness.69b, element0 [concrete = constants.%ptr.as.Copy.impl.Op.4c5]
// CHECK:STDOUT:   %bound_method.loc17_11.1: <bound method> = bound_method %.loc17_11.3, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%Base) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_11.2: <bound method> = bound_method %.loc17_11.3, %specific_fn
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.0e0 = call %bound_method.loc17_11.2(%.loc17_11.3)
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- fail_use_instantiation_error.carbon = $fail_use_instantiation_error
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %X.816: type = class_type @X.1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.d94 = ref_binding_pattern x [concrete]
// CHECK:STDOUT:   %x.var_patt: %pattern_type.d94 = var_pattern %x.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %X.c92: type = class_type @X.2 [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.d94 = ref_binding_pattern y [concrete]
// CHECK:STDOUT:   %y.var_patt: %pattern_type.d94 = var_pattern %y.patt [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .XY = %X.decl.8c4
// CHECK:STDOUT:     .Xint = %X.decl.b67
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %X.decl.8c4: type = class_decl @X.1 [concrete = constants.%X.816] {} {}
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %X.decl.b67: type = class_decl @X.2 [concrete = constants.%X.c92] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %x.var: ref %i32 = var_storage %x.var_patt [concrete]
// CHECK:STDOUT:   %.loc7: type = splice_block %type.ref.loc7 [concrete = constants.%i32] {
// CHECK:STDOUT:     %Cpp.ref.loc7: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %XY.ref: type = name_ref XY, imports.%X.decl.8c4 [concrete = constants.%X.816]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %type.ref.loc7: type = name_ref r#type, %i32.4 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %x: ref %i32 = wrapper_binding x, %x.var [concrete = %x.var]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = ref_binding_pattern x [concrete = constants.%x.patt]
// CHECK:STDOUT:     %x.var_patt: %pattern_type.d94 = var_pattern %x.patt [concrete = constants.%x.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %y.var: ref %i32 = var_storage %y.var_patt [concrete]
// CHECK:STDOUT:   %.loc9: type = splice_block %type.ref.loc9 [concrete = constants.%i32] {
// CHECK:STDOUT:     %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Xint.ref: type = name_ref Xint, imports.%X.decl.b67 [concrete = constants.%X.c92]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %type.ref.loc9: type = name_ref r#type, %i32.2 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %y: ref %i32 = wrapper_binding y, %y.var [concrete = %y.var]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %y.patt: %pattern_type.d94 = ref_binding_pattern y [concrete = constants.%y.patt]
// CHECK:STDOUT:     %y.var_patt: %pattern_type.d94 = var_pattern %y.patt [concrete = constants.%y.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0.loc7: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc7: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc7_1.1: <bound method> = bound_method %int_0.loc7, %impl.elem0.loc7 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc7: <specific function> = specific_function %impl.elem0.loc7, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc7_1.2: <bound method> = bound_method %int_0.loc7, %specific_fn.loc7 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7: init %i32 = call %bound_method.loc7_1.2(%int_0.loc7) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc7: init %i32 = converted %int_0.loc7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc7 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   assign file.%x.var, %.loc7
// CHECK:STDOUT:   %int_0.loc9: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc9: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_1.1: <bound method> = bound_method %int_0.loc9, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_1.2: <bound method> = bound_method %int_0.loc9, %specific_fn.loc9 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_1.2(%int_0.loc9) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc9: init %i32 = converted %int_0.loc9, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   assign file.%y.var, %.loc9
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use_carbon_class_generic_in_cpp_template_param.carbon = $use_carbon_class_generic_in_cpp_template_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %B.type: type = parameterized_class_name_type @B [concrete]
// CHECK:STDOUT:   %B.generic: %B.type = struct_value () [concrete]
// CHECK:STDOUT:   %B.a05: type = class_type @B, @B(%T.d9f) [symbolic]
// CHECK:STDOUT:   %C.type: type = cpp_type_template_type C [concrete]
// CHECK:STDOUT:   %C.template: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a3c: type = template_inst %T.d9f [template]
// CHECK:STDOUT:   %.fef: type = type_of_inst @B.%.loc12_17.4 [template]
// CHECK:STDOUT:   %.af5: %.fef = splice_inst @B.%.loc12_17.4 [template]
// CHECK:STDOUT:   %.942: type = splice_inst @B.%.loc12_17.7 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942 [template]
// CHECK:STDOUT:   %B.elem.46a: type = unbound_element_type %B.a05, %.942 [template]
// CHECK:STDOUT:   %struct_type.a.9d9: type = struct_type {.a: %.942} [template]
// CHECK:STDOUT:   %complete_type.2e7: <witness> = complete_type_witness %struct_type.a.9d9 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %B.6f4: type = class_type @B, @B(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.d2f: type = pattern_type %B.6f4 [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.d2f = ref_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.d2f = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.792: type = splice_block imports.%C.decl [concrete = %C] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3e0: type = splice_block %C [concrete = %C] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %C.elem: type = unbound_element_type %C, %i32 [concrete]
// CHECK:STDOUT:   %.0fe: type = custom_layout_type {size=4, align=4, .t@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.4fc: <witness> = complete_type_witness %.0fe [concrete]
// CHECK:STDOUT:   %B.elem.409: type = unbound_element_type %B.6f4, %C [concrete]
// CHECK:STDOUT:   %struct_type.a.9d2: type = struct_type {.a: %C} [concrete]
// CHECK:STDOUT:   %complete_type.12b: <witness> = complete_type_witness %struct_type.a.9d2 [concrete]
// CHECK:STDOUT:   %int_123.fff: Core.IntLiteral = int_value 123 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_123.fff, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_123.fff, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_123.c07: %i32 = int_value 123 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.template
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.template: %C.type = struct_value () [concrete = constants.%C.template]
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %B.decl: %B.type = class_decl @B [concrete = constants.%B.generic] {
// CHECK:STDOUT:     %T.patt.loc11_10.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_10.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_12.1: type = splice_block %.loc11_12.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc11_12.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc11_10.2: type = symbolic_binding T, 0 [symbolic = %T.loc11_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.d2f = ref_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.d2f = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %b.param: ref %B.6f4 = ref_param call_param0
// CHECK:STDOUT:     %.loc15: type = splice_block %B [concrete = constants.%B.6f4] {
// CHECK:STDOUT:       %B.ref: %B.type = name_ref B, file.%B.decl [concrete = constants.%B.generic]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %B: type = class_type @B, @B(constants.%i32) [concrete = constants.%B.6f4]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: ref %B.6f4 = wrapper_binding b, %b.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @B(%T.loc11_10.2: type) {
// CHECK:STDOUT:   %T.patt.loc11_10.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_10.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc11_10.1: type = symbolic_binding T, 0 [symbolic = %T.loc11_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc12_16.2: type = template_inst %T.loc11_10.1 [template = %.loc12_16.2 (constants.%.a3c)]
// CHECK:STDOUT:   %.loc12_17.4: <instruction> = call_action (%C.ref, %.loc12_16.1), false [template]
// CHECK:STDOUT:   %.loc12_17.5: type = type_of_inst %.loc12_17.4 [template = %.loc12_17.5 (constants.%.fef)]
// CHECK:STDOUT:   %.loc12_17.6: @B.%.loc12_17.5 (%.fef) = splice_inst %.loc12_17.4 [template = %.loc12_17.6 (constants.%.af5)]
// CHECK:STDOUT:   %.loc12_17.7: <instruction> = convert_to_value_action %.loc12_17.2, type [template]
// CHECK:STDOUT:   %.loc12_17.8: type = splice_inst %.loc12_17.7 [template = %.loc12_17.8 (constants.%.942)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc12_17.8 [template = %require_complete (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %B: type = class_type @B, @B(%T.loc11_10.1) [symbolic = %B (constants.%B.a05)]
// CHECK:STDOUT:   %B.elem: type = unbound_element_type %B, %.loc12_17.8 [template = %B.elem (constants.%B.elem.46a)]
// CHECK:STDOUT:   %struct_type.a: type = struct_type {.a: @B.%.loc12_17.8 (%.942)} [template = %struct_type.a (constants.%struct_type.a.9d9)]
// CHECK:STDOUT:   %complete_type.loc13_1.2: <witness> = complete_type_witness %struct_type.a [template = %complete_type.loc13_1.2 (constants.%complete_type.2e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %field_decl: @B.%B.elem (%B.elem.46a) = field_decl a, element0, %.loc12_17.3 [concrete] in {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %C.ref: %C.type = name_ref C, imports.%C.template [concrete = constants.%C.template]
// CHECK:STDOUT:       %T.ref: type = name_ref T, %T.loc11_10.2 [symbolic = %T.loc11_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc12_16.1: type = template_inst %T.ref [template = %.loc12_16.2 (constants.%.a3c)]
// CHECK:STDOUT:       %.loc12_17.1: type = type_of_inst %.loc12_17.4 [template = %.loc12_17.5 (constants.%.fef)]
// CHECK:STDOUT:       %.loc12_17.2: @B.%.loc12_17.5 (%.fef) = splice_inst %.loc12_17.4 [template = %.loc12_17.6 (constants.%.af5)]
// CHECK:STDOUT:       %.loc12_17.3: type = splice_inst %.loc12_17.7 [template = %.loc12_17.8 (constants.%.942)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %complete_type.loc13_1.1: <witness> = complete_type_witness constants.%struct_type.a.9d9 [template = %complete_type.loc13_1.2 (constants.%complete_type.2e7)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc13_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%B.a05
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .a = %field_decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%b.param: ref %B.6f4) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: ref %B.6f4 = name_ref b, %b
// CHECK:STDOUT:   %a.ref: %B.elem.409 = name_ref a, @B.%field_decl [concrete = @B.%field_decl]
// CHECK:STDOUT:   %.loc16_4: ref %C = class_element_access %b.ref, element0
// CHECK:STDOUT:   %t.ref: %C.elem = name_ref t, @C.%field_decl [concrete = @C.%field_decl]
// CHECK:STDOUT:   %.loc16_6: ref %i32 = class_element_access %.loc16_4, element0
// CHECK:STDOUT:   %int_123: Core.IntLiteral = int_value 123 [concrete = constants.%int_123.fff]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc16_9.1: <bound method> = bound_method %int_123, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_9.2: <bound method> = bound_method %int_123, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc16_9.2(%int_123) [concrete = constants.%int_123.c07]
// CHECK:STDOUT:   %.loc16_9: init %i32 = converted %int_123, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_123.c07]
// CHECK:STDOUT:   assign %.loc16_6, %.loc16_9
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_6.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_6.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc11_10.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc11_10.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc11_10.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc11_10.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc12_16.2 => constants.%i32
// CHECK:STDOUT:   %.loc12_17.4 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc12_17.5 => type
// CHECK:STDOUT:   %.loc12_17.6 => constants.%C
// CHECK:STDOUT:   %.loc12_17.7 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc12_17.8 => constants.%C
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4fc
// CHECK:STDOUT:   %B => constants.%B.6f4
// CHECK:STDOUT:   %B.elem => constants.%B.elem.409
// CHECK:STDOUT:   %struct_type.a => constants.%struct_type.a.9d2
// CHECK:STDOUT:   %complete_type.loc13_1.2 => constants.%complete_type.12b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- let_cpp_template_constructor.carbon = $let_cpp_template_constructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %D.type: type = cpp_type_template_type D [concrete]
// CHECK:STDOUT:   %D.template: %D.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a3c: type = template_inst %T.d9f [template]
// CHECK:STDOUT:   %.ac9ad9.1: type = type_of_inst @F.%.loc10_24.5 [template]
// CHECK:STDOUT:   %.176981.1: %.ac9ad9.1 = splice_inst @F.%.loc10_24.5 [template]
// CHECK:STDOUT:   %.942: type = splice_inst @F.%.loc10_24.8 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942 [template]
// CHECK:STDOUT:   %pattern_type.23a: type = pattern_type %.942 [template]
// CHECK:STDOUT:   %a.patt.5c1: %pattern_type.23a = value_binding_pattern a [template]
// CHECK:STDOUT:   %.ac9ad9.2: type = type_of_inst @F.%.loc10_35.3 [template]
// CHECK:STDOUT:   %.176981.2: %.ac9ad9.2 = splice_inst @F.%.loc10_35.3 [template]
// CHECK:STDOUT:   %.588: type = type_of_inst @F.%D [template]
// CHECK:STDOUT:   %.f78: %.588 = splice_inst @F.%D [template]
// CHECK:STDOUT:   %.e26: type = type_of_inst @F.%.loc10_39.5 [template]
// CHECK:STDOUT:   %.60e: %.e26 = splice_inst @F.%.loc10_39.5 [template]
// CHECK:STDOUT:   %.294: %.942 = splice_inst @F.%.loc10_39.8 [template]
// CHECK:STDOUT:   %.40f: %empty_tuple.type = splice_inst @F.%.loc10_39.10 [template]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F, @F(%i32) [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0fe0af.1: type = splice_block imports.%D.decl [concrete = %D] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b94: type = splice_block %D [concrete = %D] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.af5: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %a.patt.2c7: %pattern_type.af5 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0fe0af.2: type = splice_block imports.%D.decl [concrete = %D] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.D.cpp_overload_set.type: type = cpp_overload_set_type @D.D.cpp_overload_set [concrete]
// CHECK:STDOUT:   %D.D.cpp_overload_set.value: %D.D.cpp_overload_set.type = cpp_overload_set_value @D.D.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %D.ref: %D.D.cpp_overload_set.type = name_ref D, imports.%D.D.cpp_overload_set.value [concrete = %D.D.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.342: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %D__carbon_thunk.type: type = fn_type @D__carbon_thunk [concrete]
// CHECK:STDOUT:   %D__carbon_thunk: %D__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6a7: init %D = splice_block %.d90 {
// CHECK:STDOUT:       %.f50: ref %D = temporary_storage
// CHECK:STDOUT:       %addr: %ptr.342 = addr_of %.f50
// CHECK:STDOUT:       %D__carbon_thunk.call: init %empty_tuple.type = call imports.%D__carbon_thunk.decl(%addr)
// CHECK:STDOUT:       %.d90: init %D to %.f50 = mark_in_place_init %D__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0ee: %D = splice_block %.2f1 {
// CHECK:STDOUT:       %.715: ref %D = temporary %.f50, %.6a7
// CHECK:STDOUT:       %.2f1: %D = acquire_value %.715
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .D = %D.template
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.template: %D.type = struct_value () [concrete = constants.%D.template]
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   %D.D.cpp_overload_set.value: %D.D.cpp_overload_set.type = cpp_overload_set_value @D.D.cpp_overload_set [concrete = constants.%D.D.cpp_overload_set.value]
// CHECK:STDOUT:   %D__carbon_thunk.decl: %D__carbon_thunk.type = fn_decl @D__carbon_thunk [concrete = constants.%D__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc9_15.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_15.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_17.1: type = splice_block %.loc9_17.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc9_17.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_15.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc9_15.2: type) {
// CHECK:STDOUT:   %T.patt.loc9_15.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_15.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc9_15.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc10_23.2: type = template_inst %T.loc9_15.1 [template = %.loc10_23.2 (constants.%.a3c)]
// CHECK:STDOUT:   %.loc10_24.5: <instruction> = call_action (%D.ref.loc10_20, %.loc10_23.1), false [template]
// CHECK:STDOUT:   %.loc10_24.6: type = type_of_inst %.loc10_24.5 [template = %.loc10_24.6 (constants.%.ac9ad9.1)]
// CHECK:STDOUT:   %.loc10_24.7: @F.%.loc10_24.6 (%.ac9ad9.1) = splice_inst %.loc10_24.5 [template = %.loc10_24.7 (constants.%.176981.1)]
// CHECK:STDOUT:   %.loc10_24.8: <instruction> = convert_to_value_action %.loc10_24.3, type [template]
// CHECK:STDOUT:   %.loc10_24.9: type = splice_inst %.loc10_24.8 [template = %.loc10_24.9 (constants.%.942)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc10_24.9 [template = %require_complete (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.loc10_24.9 [template = %pattern_type (constants.%pattern_type.23a)]
// CHECK:STDOUT:   %a.patt.loc10_15.2: @F.%pattern_type (%pattern_type.23a) = value_binding_pattern a [template = %a.patt.loc10_15.2 (constants.%a.patt.5c1)]
// CHECK:STDOUT:   %.loc10_35.3: <instruction> = call_action (%D.ref.loc10_31, %.loc10_34), false [template]
// CHECK:STDOUT:   %.loc10_35.4: type = type_of_inst %.loc10_35.3 [template = %.loc10_35.4 (constants.%.ac9ad9.2)]
// CHECK:STDOUT:   %.loc10_35.5: @F.%.loc10_35.4 (%.ac9ad9.2) = splice_inst %.loc10_35.3 [template = %.loc10_35.5 (constants.%.176981.2)]
// CHECK:STDOUT:   %D: <instruction> = access_member_action %.loc10_35.2, D [template]
// CHECK:STDOUT:   %.loc10_36.3: type = type_of_inst %D [template = %.loc10_36.3 (constants.%.588)]
// CHECK:STDOUT:   %.loc10_36.4: @F.%.loc10_36.3 (%.588) = splice_inst %D [template = %.loc10_36.4 (constants.%.f78)]
// CHECK:STDOUT:   %.loc10_39.5: <instruction> = call_action (%.loc10_36.2), false [template]
// CHECK:STDOUT:   %.loc10_39.6: type = type_of_inst %.loc10_39.5 [template = %.loc10_39.6 (constants.%.e26)]
// CHECK:STDOUT:   %.loc10_39.7: @F.%.loc10_39.6 (%.e26) = splice_inst %.loc10_39.5 [template = %.loc10_39.7 (constants.%.60e)]
// CHECK:STDOUT:   %.loc10_39.8: <instruction> = convert_to_value_action %.loc10_39.2, %.loc10_24.9 [template]
// CHECK:STDOUT:   %.loc10_39.9: @F.%.loc10_24.9 (%.942) = splice_inst %.loc10_39.8 [template = %.loc10_39.9 (constants.%.294)]
// CHECK:STDOUT:   %.loc10_39.10: <instruction> = destroy_temporaries_action (%.loc10_39.8, %.loc10_39.5, %D, %.loc10_35.3, %.loc10_24.5), invalid [template]
// CHECK:STDOUT:   %.loc10_39.11: %empty_tuple.type = splice_inst %.loc10_39.10 [template = %.loc10_39.11 (constants.%.40f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Cpp.ref.loc10_28: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %D.ref.loc10_31: %D.type = name_ref D, imports.%D.template [concrete = constants.%D.template]
// CHECK:STDOUT:     %T.ref.loc10_34: type = name_ref T, %T.loc9_15.2 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc10_34: type = template_inst %T.ref.loc10_34 [template = %.loc10_23.2 (constants.%.a3c)]
// CHECK:STDOUT:     %.loc10_35.1: type = type_of_inst %.loc10_35.3 [template = %.loc10_35.4 (constants.%.ac9ad9.2)]
// CHECK:STDOUT:     %.loc10_35.2: @F.%.loc10_35.4 (%.ac9ad9.2) = splice_inst %.loc10_35.3 [template = %.loc10_35.5 (constants.%.176981.2)]
// CHECK:STDOUT:     %.loc10_36.1: type = type_of_inst %D [template = %.loc10_36.3 (constants.%.588)]
// CHECK:STDOUT:     %.loc10_36.2: @F.%.loc10_36.3 (%.588) = splice_inst %D [template = %.loc10_36.4 (constants.%.f78)]
// CHECK:STDOUT:     %.loc10_39.1: type = type_of_inst %.loc10_39.5 [template = %.loc10_39.6 (constants.%.e26)]
// CHECK:STDOUT:     %.loc10_39.2: @F.%.loc10_39.6 (%.e26) = splice_inst %.loc10_39.5 [template = %.loc10_39.7 (constants.%.60e)]
// CHECK:STDOUT:     %.loc10_39.3: @F.%.loc10_24.9 (%.942) = splice_inst %.loc10_39.8 [template = %.loc10_39.9 (constants.%.294)]
// CHECK:STDOUT:     %.loc10_24.1: type = splice_block %.loc10_24.4 [template = %.loc10_24.9 (constants.%.942)] {
// CHECK:STDOUT:       %Cpp.ref.loc10_17: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %D.ref.loc10_20: %D.type = name_ref D, imports.%D.template [concrete = constants.%D.template]
// CHECK:STDOUT:       %T.ref.loc10_23: type = name_ref T, %T.loc9_15.2 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc10_23.1: type = template_inst %T.ref.loc10_23 [template = %.loc10_23.2 (constants.%.a3c)]
// CHECK:STDOUT:       %.loc10_24.2: type = type_of_inst %.loc10_24.5 [template = %.loc10_24.6 (constants.%.ac9ad9.1)]
// CHECK:STDOUT:       %.loc10_24.3: @F.%.loc10_24.6 (%.ac9ad9.1) = splice_inst %.loc10_24.5 [template = %.loc10_24.7 (constants.%.176981.1)]
// CHECK:STDOUT:       %.loc10_24.4: type = splice_inst %.loc10_24.8 [template = %.loc10_24.9 (constants.%.942)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @F.%.loc10_24.9 (%.942) = wrapper_binding a, %.loc10_39.3
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %a.patt.loc10_15.1: @F.%pattern_type (%pattern_type.23a) = value_binding_pattern a [template = %a.patt.loc10_15.2 (constants.%a.patt.5c1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc10_39.4: %empty_tuple.type = splice_inst %.loc10_39.10 [template = %.loc10_39.11 (constants.%.40f)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%i32) [concrete = constants.%F.specific_fn]
// CHECK:STDOUT:   %F.call: init %empty_tuple.type = call %F.specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc9_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_15.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc9_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_15.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc10_23.2 => constants.%i32
// CHECK:STDOUT:   %.loc10_24.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc10_24.6 => type
// CHECK:STDOUT:   %.loc10_24.7 => constants.%D
// CHECK:STDOUT:   %.loc10_24.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc10_24.9 => constants.%D
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.af5
// CHECK:STDOUT:   %a.patt.loc10_15.2 => constants.%a.patt.2c7
// CHECK:STDOUT:   %.loc10_35.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc10_35.4 => type
// CHECK:STDOUT:   %.loc10_35.5 => constants.%D
// CHECK:STDOUT:   %D => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc10_36.3 => constants.%D.D.cpp_overload_set.type
// CHECK:STDOUT:   %.loc10_36.4 => constants.%D.D.cpp_overload_set.value
// CHECK:STDOUT:   %.loc10_39.5 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc10_39.6 => constants.%D
// CHECK:STDOUT:   %.loc10_39.7 => <not constant>
// CHECK:STDOUT:   %.loc10_39.8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc10_39.9 => <not constant>
// CHECK:STDOUT:   %.loc10_39.10 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc10_39.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- var_cpp_template_constructor.carbon = $var_cpp_template_constructor
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %E.type: type = cpp_type_template_type E [concrete]
// CHECK:STDOUT:   %E.template: %E.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a3c: type = template_inst %T.d9f [template]
// CHECK:STDOUT:   %.ce9a47.1: type = type_of_inst @F.%.loc10_24.6 [template]
// CHECK:STDOUT:   %.fda78f.1: %.ce9a47.1 = splice_inst @F.%.loc10_24.6 [template]
// CHECK:STDOUT:   %.942: type = splice_inst @F.%.loc10_24.9 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942 [template]
// CHECK:STDOUT:   %pattern_type.23a: type = pattern_type %.942 [template]
// CHECK:STDOUT:   %a.patt.f04: %pattern_type.23a = ref_binding_pattern a [template]
// CHECK:STDOUT:   %a.var_patt.45e: %pattern_type.23a = var_pattern %a.patt.f04 [template]
// CHECK:STDOUT:   %.ce9a47.2: type = type_of_inst @F.%.loc10_35.3 [template]
// CHECK:STDOUT:   %.fda78f.2: %.ce9a47.2 = splice_inst @F.%.loc10_35.3 [template]
// CHECK:STDOUT:   %.9f0: type = type_of_inst @F.%E [template]
// CHECK:STDOUT:   %.e5d: %.9f0 = splice_inst @F.%E [template]
// CHECK:STDOUT:   %.5d0: type = type_of_inst @F.%.loc10_39.3 [template]
// CHECK:STDOUT:   %.e0a: %.5d0 = splice_inst @F.%.loc10_39.3 [template]
// CHECK:STDOUT:   %.ecf: %.942 = splice_inst @F.%.loc10_3.5 [template]
// CHECK:STDOUT:   %.ce7: %empty_tuple.type = splice_inst @F.%.loc10_3.7 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.be7: type = type_of_inst @F.%.loc10_3.9 [template]
// CHECK:STDOUT:   %.ef3: %.be7 = splice_inst @F.%.loc10_3.9 [template]
// CHECK:STDOUT:   %.bca: %empty_tuple.type = splice_inst @F.%.loc10_24.11 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %E: type = class_type @E [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ee0935.1: type = splice_block imports.%E.decl [concrete = %E] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.928: type = splice_block %E [concrete = %E] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.9ed: type = pattern_type %E [concrete]
// CHECK:STDOUT:   %a.patt.aa1: %pattern_type.9ed = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt.77c: %pattern_type.9ed = var_pattern %a.patt.aa1 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ee0935.2: type = splice_block imports.%E.decl [concrete = %E] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %E.E.cpp_overload_set.type: type = cpp_overload_set_type @E.E.cpp_overload_set [concrete]
// CHECK:STDOUT:   %E.E.cpp_overload_set.value: %E.E.cpp_overload_set.type = cpp_overload_set_value @E.E.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %E.ref: %E.E.cpp_overload_set.type = name_ref E, imports.%E.E.cpp_overload_set.value [concrete = %E.E.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.db1: type = ptr_type %E [concrete]
// CHECK:STDOUT:   %E__carbon_thunk.type: type = fn_type @E__carbon_thunk [concrete]
// CHECK:STDOUT:   %E__carbon_thunk: %E__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.daa: init %E = splice_block %.805 {
// CHECK:STDOUT:       %.9bdc5b.2: ref %E = specific_inst @F.%a.var, @F(%i32)
// CHECK:STDOUT:       %addr: %ptr.db1 = addr_of %.9bdc5b.2
// CHECK:STDOUT:       %E__carbon_thunk.call: init %empty_tuple.type = call imports.%E__carbon_thunk.decl(%addr)
// CHECK:STDOUT:       %.805: init %E to %.9bdc5b.2 = mark_in_place_init %E__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.597: init %E = splice_block %.daa {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %E.cpp_destructor.type: type = fn_type @E.cpp_destructor [concrete]
// CHECK:STDOUT:   %E.cpp_destructor: %E.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.6f0: <witness> = custom_witness (%E.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.798: %SubobjectDestroy.type = facet_value %E, (%custom_witness.6f0) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.74a: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.798) [concrete]
// CHECK:STDOUT:   %Destroy.facet.cc962f.1: %Destroy.type = facet_value %E, (%DestroyImpl.impl_witness.74a, %custom_witness.6f0) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.da9: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.9bdc5b.1: ref %E = specific_inst @F.%a.var, @F(%i32)
// CHECK:STDOUT:       %Destroy.facet.cc962f.2: %Destroy.type = facet_value %E, (%DestroyImpl.impl_witness.74a, %custom_witness.6f0) [concrete = %Destroy.facet.cc962f.1]
// CHECK:STDOUT:       %.304d7e.1: %Destroy.type = converted %E, %Destroy.facet.cc962f.2 [concrete = %Destroy.facet.cc962f.1]
// CHECK:STDOUT:       %Destroy.facet.cc962f.3: %Destroy.type = facet_value %E, (%DestroyImpl.impl_witness.74a, %custom_witness.6f0) [concrete = %Destroy.facet.cc962f.1]
// CHECK:STDOUT:       %.304d7e.2: %Destroy.type = converted %E, %Destroy.facet.cc962f.3 [concrete = %Destroy.facet.cc962f.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.6830b6.2(%.9bdc5b.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .E = %E.template
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %E.template: %E.type = struct_value () [concrete = constants.%E.template]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %E.decl: type = class_decl @E [concrete = constants.%E] {} {}
// CHECK:STDOUT:   %E.E.cpp_overload_set.value: %E.E.cpp_overload_set.type = cpp_overload_set_value @E.E.cpp_overload_set [concrete = constants.%E.E.cpp_overload_set.value]
// CHECK:STDOUT:   %E__carbon_thunk.decl: %E__carbon_thunk.type = fn_decl @E__carbon_thunk [concrete = constants.%E__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc9_15.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_15.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_17.1: type = splice_block %.loc9_17.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc9_17.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_15.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc9_15.2: type) {
// CHECK:STDOUT:   %T.patt.loc9_15.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_15.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc9_15.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc10_23.2: type = template_inst %T.loc9_15.1 [template = %.loc10_23.2 (constants.%.a3c)]
// CHECK:STDOUT:   %.loc10_24.6: <instruction> = call_action (%E.ref.loc10_20, %.loc10_23.1), false [template]
// CHECK:STDOUT:   %.loc10_24.7: type = type_of_inst %.loc10_24.6 [template = %.loc10_24.7 (constants.%.ce9a47.1)]
// CHECK:STDOUT:   %.loc10_24.8: @F.%.loc10_24.7 (%.ce9a47.1) = splice_inst %.loc10_24.6 [template = %.loc10_24.8 (constants.%.fda78f.1)]
// CHECK:STDOUT:   %.loc10_24.9: <instruction> = convert_to_value_action %.loc10_24.4, type [template]
// CHECK:STDOUT:   %.loc10_24.10: type = splice_inst %.loc10_24.9 [template = %.loc10_24.10 (constants.%.942)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc10_24.10 [template = %require_complete (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.loc10_24.10 [template = %pattern_type (constants.%pattern_type.23a)]
// CHECK:STDOUT:   %a.patt.loc10_15.2: @F.%pattern_type (%pattern_type.23a) = ref_binding_pattern a [template = %a.patt.loc10_15.2 (constants.%a.patt.f04)]
// CHECK:STDOUT:   %a.var_patt.loc10_3.2: @F.%pattern_type (%pattern_type.23a) = var_pattern %a.patt.loc10_15.2 [template = %a.var_patt.loc10_3.2 (constants.%a.var_patt.45e)]
// CHECK:STDOUT:   %.loc10_35.3: <instruction> = call_action (%E.ref.loc10_31, %.loc10_34), false [template]
// CHECK:STDOUT:   %.loc10_35.4: type = type_of_inst %.loc10_35.3 [template = %.loc10_35.4 (constants.%.ce9a47.2)]
// CHECK:STDOUT:   %.loc10_35.5: @F.%.loc10_35.4 (%.ce9a47.2) = splice_inst %.loc10_35.3 [template = %.loc10_35.5 (constants.%.fda78f.2)]
// CHECK:STDOUT:   %E: <instruction> = access_member_action %.loc10_35.2, E [template]
// CHECK:STDOUT:   %.loc10_36.3: type = type_of_inst %E [template = %.loc10_36.3 (constants.%.9f0)]
// CHECK:STDOUT:   %.loc10_36.4: @F.%.loc10_36.3 (%.9f0) = splice_inst %E [template = %.loc10_36.4 (constants.%.e5d)]
// CHECK:STDOUT:   %.loc10_39.3: <instruction> = call_action (%.loc10_36.2), false [template]
// CHECK:STDOUT:   %.loc10_39.4: type = type_of_inst %.loc10_39.3 [template = %.loc10_39.4 (constants.%.5d0)]
// CHECK:STDOUT:   %.loc10_39.5: @F.%.loc10_39.4 (%.5d0) = splice_inst %.loc10_39.3 [template = %.loc10_39.5 (constants.%.e0a)]
// CHECK:STDOUT:   %.loc10_3.5: <instruction> = initialize_action %.loc10_39.2, %.loc10_24.10, %a.var, none, false [template]
// CHECK:STDOUT:   %.loc10_3.6: @F.%.loc10_24.10 (%.942) = splice_inst %.loc10_3.5 [template = %.loc10_3.6 (constants.%.ecf)]
// CHECK:STDOUT:   %.loc10_3.7: <instruction> = destroy_temporaries_action (%.loc10_3.5, %.loc10_39.3, %E, %.loc10_35.3), invalid [template]
// CHECK:STDOUT:   %.loc10_3.8: %empty_tuple.type = splice_inst %.loc10_3.7 [template = %.loc10_3.8 (constants.%.ce7)]
// CHECK:STDOUT:   %.loc10_3.9: <instruction> = call_action (constants.%SelfDestruct, %a.var), true [template]
// CHECK:STDOUT:   %.loc10_3.10: type = type_of_inst %.loc10_3.9 [template = %.loc10_3.10 (constants.%.be7)]
// CHECK:STDOUT:   %.loc10_3.11: @F.%.loc10_3.10 (%.be7) = splice_inst %.loc10_3.9 [template = %.loc10_3.11 (constants.%.ef3)]
// CHECK:STDOUT:   %.loc10_24.11: <instruction> = destroy_temporaries_action (%.loc10_24.6), invalid [template]
// CHECK:STDOUT:   %.loc10_24.12: %empty_tuple.type = splice_inst %.loc10_24.11 [template = %.loc10_24.12 (constants.%.bca)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %a.var: ref @F.%.loc10_24.10 (%.942) = var_storage %a.var_patt.loc10_3.1
// CHECK:STDOUT:     %Cpp.ref.loc10_28: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %E.ref.loc10_31: %E.type = name_ref E, imports.%E.template [concrete = constants.%E.template]
// CHECK:STDOUT:     %T.ref.loc10_34: type = name_ref T, %T.loc9_15.2 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc10_34: type = template_inst %T.ref.loc10_34 [template = %.loc10_23.2 (constants.%.a3c)]
// CHECK:STDOUT:     %.loc10_35.1: type = type_of_inst %.loc10_35.3 [template = %.loc10_35.4 (constants.%.ce9a47.2)]
// CHECK:STDOUT:     %.loc10_35.2: @F.%.loc10_35.4 (%.ce9a47.2) = splice_inst %.loc10_35.3 [template = %.loc10_35.5 (constants.%.fda78f.2)]
// CHECK:STDOUT:     %.loc10_36.1: type = type_of_inst %E [template = %.loc10_36.3 (constants.%.9f0)]
// CHECK:STDOUT:     %.loc10_36.2: @F.%.loc10_36.3 (%.9f0) = splice_inst %E [template = %.loc10_36.4 (constants.%.e5d)]
// CHECK:STDOUT:     %.loc10_39.1: type = type_of_inst %.loc10_39.3 [template = %.loc10_39.4 (constants.%.5d0)]
// CHECK:STDOUT:     %.loc10_39.2: @F.%.loc10_39.4 (%.5d0) = splice_inst %.loc10_39.3 [template = %.loc10_39.5 (constants.%.e0a)]
// CHECK:STDOUT:     %.loc10_3.1: @F.%.loc10_24.10 (%.942) = splice_inst %.loc10_3.5 [template = %.loc10_3.6 (constants.%.ecf)]
// CHECK:STDOUT:     assign %a.var, %.loc10_3.1
// CHECK:STDOUT:     %.loc10_24.1: type = splice_block %.loc10_24.5 [template = %.loc10_24.10 (constants.%.942)] {
// CHECK:STDOUT:       %Cpp.ref.loc10_17: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %E.ref.loc10_20: %E.type = name_ref E, imports.%E.template [concrete = constants.%E.template]
// CHECK:STDOUT:       %T.ref.loc10_23: type = name_ref T, %T.loc9_15.2 [symbolic = %T.loc9_15.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc10_23.1: type = template_inst %T.ref.loc10_23 [template = %.loc10_23.2 (constants.%.a3c)]
// CHECK:STDOUT:       %.loc10_24.3: type = type_of_inst %.loc10_24.6 [template = %.loc10_24.7 (constants.%.ce9a47.1)]
// CHECK:STDOUT:       %.loc10_24.4: @F.%.loc10_24.7 (%.ce9a47.1) = splice_inst %.loc10_24.6 [template = %.loc10_24.8 (constants.%.fda78f.1)]
// CHECK:STDOUT:       %.loc10_24.5: type = splice_inst %.loc10_24.9 [template = %.loc10_24.10 (constants.%.942)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: ref @F.%.loc10_24.10 (%.942) = wrapper_binding a, %a.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %a.patt.loc10_15.1: @F.%pattern_type (%pattern_type.23a) = ref_binding_pattern a [template = %a.patt.loc10_15.2 (constants.%a.patt.f04)]
// CHECK:STDOUT:       %a.var_patt.loc10_3.1: @F.%pattern_type (%pattern_type.23a) = var_pattern %a.patt.loc10_15.1 [template = %a.var_patt.loc10_3.2 (constants.%a.var_patt.45e)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc10_3.2: %empty_tuple.type = splice_inst %.loc10_3.7 [template = %.loc10_3.8 (constants.%.ce7)]
// CHECK:STDOUT:     %.loc10_3.3: type = type_of_inst %.loc10_3.9 [template = %.loc10_3.10 (constants.%.be7)]
// CHECK:STDOUT:     %.loc10_3.4: @F.%.loc10_3.10 (%.be7) = splice_inst %.loc10_3.9 [template = %.loc10_3.11 (constants.%.ef3)]
// CHECK:STDOUT:     %.loc10_24.2: %empty_tuple.type = splice_inst %.loc10_24.11 [template = %.loc10_24.12 (constants.%.bca)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc9_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_15.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc9_15.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_15.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %.loc10_23.2 => constants.%i32
// CHECK:STDOUT:   %.loc10_24.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc10_24.7 => type
// CHECK:STDOUT:   %.loc10_24.8 => constants.%E
// CHECK:STDOUT:   %.loc10_24.9 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc10_24.10 => constants.%E
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9ed
// CHECK:STDOUT:   %a.patt.loc10_15.2 => constants.%a.patt.aa1
// CHECK:STDOUT:   %a.var_patt.loc10_3.2 => constants.%a.var_patt.77c
// CHECK:STDOUT:   %.loc10_35.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc10_35.4 => type
// CHECK:STDOUT:   %.loc10_35.5 => constants.%E
// CHECK:STDOUT:   %E => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc10_36.3 => constants.%E.E.cpp_overload_set.type
// CHECK:STDOUT:   %.loc10_36.4 => constants.%E.E.cpp_overload_set.value
// CHECK:STDOUT:   %.loc10_39.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc10_39.4 => constants.%E
// CHECK:STDOUT:   %.loc10_39.5 => <not constant>
// CHECK:STDOUT:   %.loc10_3.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc10_3.6 => <not constant>
// CHECK:STDOUT:   %.loc10_3.7 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc10_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc10_3.9 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc10_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc10_3.11 => <not constant>
// CHECK:STDOUT:   %.loc10_24.11 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc10_24.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
