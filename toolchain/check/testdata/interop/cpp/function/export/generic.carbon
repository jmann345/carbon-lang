// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/export/generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/export/generic.carbon

// --- generic_facet.carbon
library "[[@TEST_NAME]]";
import Cpp;

//@dump-sem-ir-begin
interface Z {}

class D { adapt {}; }
impl D as Z {}
fn MakeD() -> D { return {} as D; }

class C(T: Z) { adapt {}; }
fn MakeC[T: Z](unused t: T) -> C(T) {
  return {} as C(T);
}

inline Cpp '''
auto CallMake() -> Carbon::C<Carbon::D> {
  return Carbon::MakeC(Carbon::MakeD());
}
''';
//@dump-sem-ir-end

// --- generic_type_impls_interface.carbon
library "[[@TEST_NAME]]";
import Cpp;

//@dump-sem-ir-begin
interface I {
  fn Doit(self) -> Self;
}

class A {
  impl as I {
    fn Doit(unused self) -> Self {
      return {};
    }
  }
}
class B {
  impl as I {
    fn Doit(unused self) -> Self {
      return {};
    }
  }
}

fn F[T: I](t: T) -> T {
  return t.Doit();
}

inline Cpp '''
Carbon::B CallInterfaceF() {
  Carbon::A a;
  Carbon::B b;
  Carbon::F(a);
  return Carbon::F(b);
}
''';
//@dump-sem-ir-end

// --- non_type_generic.carbon
library "[[@TEST_NAME]]";
import Cpp;

fn NonTypeF[unused N: i32]() {}

inline Cpp '''
void CallNonTypeF() {
  Carbon::NonTypeF<3>();
}
''';

// --- generic_pointer.carbon
library "[[@TEST_NAME]]";
import Cpp;

fn PointerF[T: type](unused t: T*) {}

inline Cpp '''
void CallPointerF() {
  int x = 0;
  int* _Nonnull p = &x;
  Carbon::PointerF(p);
}
''';

// --- fail_todo_enclosing_generic.carbon
library "[[@TEST_NAME]]";
import Cpp;

class EnclosingA(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_todo_enclosing_generic.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   fn MemberF[U: type](x: T, y: U);
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: semantics TODO: `support exporting generic member functions`
  // CHECK:STDERR:        ·            ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn MemberF[U: type](x: T, y: U);
}
alias EnclosingB = EnclosingA(i32);

inline Cpp '''
void CallEnclosingF() {
  // TODO: this currently fails because `EnclosingB` can't be imported, but the intent
  // is to test a generic function within an enclosing generic scope.
  //
  Carbon::EnclosingB b;
  // CHECK:STDERR:        ╭─┤ fail_todo_enclosing_generic.carbon:[[@LINE+14]]:5
  // CHECK:STDERR:        │   fn MemberF[U: type](x: T, y: U);
  // CHECK:STDERR:        ·                                  ┬
  // CHECK:STDERR:        ·                                  ╰──┤ 'MemberF' has been explicitly marked
  // CHECK:STDERR:        ·                                     │ deleted here
  // CHECK:STDERR:        ·                                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   b.MemberF(1, 2);
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: attempt to use a deleted function: Carbon declares this name for
  // CHECK:STDERR:        ·        ┃        something that is not supported in C++
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  b.MemberF(1, 2);
}
''';

// --- fail_generic_unsupported_type.carbon
library "[[@TEST_NAME]]";
import Cpp;

// CHECK:STDERR:        ╭─┤ fail_generic_unsupported_type.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn UnsupportedF[T: type](unused t: T) {}
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                    ┗━━┫ error: semantics TODO: `failed to import C++ type`
// CHECK:STDERR:        ·                       ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn UnsupportedF[T: type](unused t: T) {}

inline Cpp '''
void CallUnsupportedF() {
  volatile int x;
  // CHECK:STDERR:        ╭─┤ fail_generic_unsupported_type.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │ fn UnsupportedF[T: type](unused t: T) {}
  // CHECK:STDERR:        ·                                       ┬
  // CHECK:STDERR:        ·                                       ╰──┤ candidate template ignored:
  // CHECK:STDERR:        ·                                          │ substitution failure [with T =
  // CHECK:STDERR:        ·                                          │ volatile int]
  // CHECK:STDERR:        ·                                          │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::UnsupportedF(x);
  // CHECK:STDERR:        ·   ━━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: no matching function for call to 'UnsupportedF'
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::UnsupportedF(x);
}
''';

// --- generic_class_param.carbon
library "[[@TEST_NAME]]";
import Cpp;

class A {}

class C(T: type) {}

fn F[T: type](unused c: C(T)) {}

inline Cpp '''
void G() {
  Carbon::C<Carbon::A> c;
  Carbon::F(c);
}
''';

// --- fail_todo_static_generic_member.carbon
library "[[@TEST_NAME]]";
import Cpp;

class A {
  // CHECK:STDERR:        ╭─┤ fail_todo_static_generic_member.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   fn F[U: type](unused x: U) {}
  // CHECK:STDERR:        ·   ━━━━━━┳━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·         ┗━━┫ error: semantics TODO: `support exporting generic member functions`
  // CHECK:STDERR:        ·            ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F[U: type](unused x: U) {}
}

inline Cpp '''
void G() {
  // CHECK:STDERR:        ╭─┤ fail_todo_static_generic_member.carbon:[[@LINE+13]]:14
  // CHECK:STDERR:        │   fn F[U: type](unused x: U) {}
  // CHECK:STDERR:        ·                              ┬
  // CHECK:STDERR:        ·                              ╰──┤ 'F' has been explicitly marked deleted here
  // CHECK:STDERR:        ·                                 │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Carbon::A::F(1);
  // CHECK:STDERR:        ·              ┳
  // CHECK:STDERR:        ·              ┗━━┫ error: attempt to use a deleted function: Carbon declares this
  // CHECK:STDERR:        ·                 ┃        name for something that is not supported in C++
  // CHECK:STDERR:        ·                 ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Carbon::A::F(1);
}
''';

// CHECK:STDOUT: --- generic_facet.carbon = $generic_facet
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Z.type: type = facet_type <@Z> [concrete]
// CHECK:STDOUT:   %Self.100: %Z.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.822: <witness> = impl_self_witness %D, @Z [symbolic_self]
// CHECK:STDOUT:   %Z.impl_witness: <witness> = impl_witness @D.as.Z.impl.%Z.impl_witness_table [concrete]
// CHECK:STDOUT:   %Z.facet: %Z.type = facet_value %D, (%Z.impl_witness) [concrete]
// CHECK:STDOUT:   %.592: Core.Form = init_form %D [concrete]
// CHECK:STDOUT:   %pattern_type.d8d: type = pattern_type %D [concrete]
// CHECK:STDOUT:   %return.param_patt.eae: %pattern_type.d8d = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e38: %pattern_type.d8d = return_slot_pattern %return.param_patt.eae, %D [concrete]
// CHECK:STDOUT:   %MakeD.type: type = fn_type @MakeD [concrete]
// CHECK:STDOUT:   %MakeD: %MakeD.type = struct_value () [concrete]
// CHECK:STDOUT:   %D.val: %D = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.073: type = pattern_type %Z.type [concrete]
// CHECK:STDOUT:   %T.patt.85e: %pattern_type.073 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.100: %Z.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %C.type: type = parameterized_class_name_type @C [concrete]
// CHECK:STDOUT:   %C.generic: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.81a: type = class_type @C, @C(%T.100) [symbolic]
// CHECK:STDOUT:   %T.as_type.67d: type = facet_access_type %T.100 [symbolic]
// CHECK:STDOUT:   %pattern_type.f0f: type = pattern_type %T.as_type.67d [symbolic]
// CHECK:STDOUT:   %t.param_patt.6fa: %pattern_type.f0f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.021: %pattern_type.f0f = wrapper_binding_pattern t, %t.param_patt.6fa [symbolic]
// CHECK:STDOUT:   %.69b: Core.Form = init_form %C.81a [symbolic]
// CHECK:STDOUT:   %pattern_type.613: type = pattern_type %C.81a [symbolic]
// CHECK:STDOUT:   %return.param_patt.73a: %pattern_type.613 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.1d8: %pattern_type.613 = return_slot_pattern %return.param_patt.73a, %C.81a [symbolic]
// CHECK:STDOUT:   %MakeC.type: type = fn_type @MakeC [concrete]
// CHECK:STDOUT:   %MakeC: %MakeC.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.de0: <witness> = require_complete_type %T.as_type.67d [symbolic]
// CHECK:STDOUT:   %require_complete.07b: <witness> = require_complete_type %C.81a [symbolic]
// CHECK:STDOUT:   %C.val.d1e: %C.81a = struct_value () [symbolic]
// CHECK:STDOUT:   %C.fe6: type = class_type @C, @C(%Z.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.b6d: type = pattern_type %C.fe6 [concrete]
// CHECK:STDOUT:   %t.param_patt.862: %pattern_type.d8d = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.0d1: %pattern_type.d8d = wrapper_binding_pattern t, %t.param_patt.862 [concrete]
// CHECK:STDOUT:   %.3ff: Core.Form = init_form %C.fe6 [concrete]
// CHECK:STDOUT:   %return.param_patt.f5f: %pattern_type.b6d = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c89: %pattern_type.b6d = return_slot_pattern %return.param_patt.f5f, %C.fe6 [concrete]
// CHECK:STDOUT:   %MakeC.specific_fn: <specific function> = specific_function %MakeC, @MakeC(%Z.facet) [concrete]
// CHECK:STDOUT:   %C.val.3e2: %C.fe6 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Z.decl: type = interface_decl @Z [concrete = constants.%Z.type] {} {}
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   impl_decl @D.as.Z.impl [concrete] {} {
// CHECK:STDOUT:     %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:     %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc8: <witness> = impl_self_witness @D.as.Z.impl.%D.ref, @Z [symbolic_self = constants.%.822]
// CHECK:STDOUT:   %MakeD.decl: %MakeD.type = fn_decl @MakeD [concrete = constants.%MakeD] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d8d = out_param_pattern [concrete = constants.%return.param_patt.eae]
// CHECK:STDOUT:     %return.patt: %pattern_type.d8d = return_slot_pattern %return.param_patt, %D.ref.loc9_15 [concrete = constants.%return.patt.e38]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %D.ref.loc9_15: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:     %.loc9_15: Core.Form = init_form %D.ref.loc9_15 [concrete = constants.%.592]
// CHECK:STDOUT:     %return.param: ref %D = out_param call_param0
// CHECK:STDOUT:     %return: ref %D = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: %C.type = class_decl @C [concrete = constants.%C.generic] {
// CHECK:STDOUT:     %T.patt.loc11_10.1: %pattern_type.073 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_10.2 (constants.%T.patt.85e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_12: type = splice_block %Z.ref [concrete = constants.%Z.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc11_10.2: %Z.type = symbolic_binding T, 0 [symbolic = %T.loc11_10.1 (constants.%T.100)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeC.decl: %MakeC.type = fn_decl @MakeC [concrete = constants.%MakeC] {
// CHECK:STDOUT:     %T.patt.loc12_11.1: %pattern_type.073 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_11.2 (constants.%T.patt.85e)]
// CHECK:STDOUT:     %t.param_patt.loc12_24.1: @MakeC.%pattern_type.loc12_24 (%pattern_type.f0f) = value_param_pattern [symbolic = %t.param_patt.loc12_24.2 (constants.%t.param_patt.6fa)]
// CHECK:STDOUT:     %t.patt.loc12_24.1: @MakeC.%pattern_type.loc12_24 (%pattern_type.f0f) = wrapper_binding_pattern t, %t.param_patt.loc12_24.1 [symbolic = %t.patt.loc12_24.2 (constants.%t.patt.021)]
// CHECK:STDOUT:     %return.param_patt.loc12_35.1: @MakeC.%pattern_type.loc12_35 (%pattern_type.613) = out_param_pattern [symbolic = %return.param_patt.loc12_35.2 (constants.%return.param_patt.73a)]
// CHECK:STDOUT:     %return.patt.loc12_29.1: @MakeC.%pattern_type.loc12_35 (%pattern_type.613) = return_slot_pattern %return.param_patt.loc12_35.1, %C.loc12_35.2 [symbolic = %return.patt.loc12_29.2 (constants.%return.patt.1d8)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref.loc12: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:     %T.ref.loc12_34: %Z.type = name_ref T, %T.loc12_11.2 [symbolic = %T.loc12_11.1 (constants.%T.100)]
// CHECK:STDOUT:     %C.loc12_35.2: type = class_type @C, @C(constants.%T.100) [symbolic = %C.loc12_35.1 (constants.%C.81a)]
// CHECK:STDOUT:     %.loc12_35.2: Core.Form = init_form %C.loc12_35.2 [symbolic = %.loc12_35.1 (constants.%.69b)]
// CHECK:STDOUT:     %.loc12_13: type = splice_block %Z.ref [concrete = constants.%Z.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Z.ref: type = name_ref Z, file.%Z.decl [concrete = constants.%Z.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_11.2: %Z.type = symbolic_binding T, 0 [symbolic = %T.loc12_11.1 (constants.%T.100)]
// CHECK:STDOUT:     %t.param: @MakeC.%T.as_type.loc12_26.1 (%T.as_type.67d) = value_param call_param0
// CHECK:STDOUT:     %.loc12_26.1: type = splice_block %.loc12_26.2 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.67d)] {
// CHECK:STDOUT:       %T.ref.loc12_26: %Z.type = name_ref T, %T.loc12_11.2 [symbolic = %T.loc12_11.1 (constants.%T.100)]
// CHECK:STDOUT:       %T.as_type.loc12_26.2: type = facet_access_type %T.ref.loc12_26 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.67d)]
// CHECK:STDOUT:       %.loc12_26.2: type = converted %T.ref.loc12_26, %T.as_type.loc12_26.2 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.67d)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @MakeC.%T.as_type.loc12_26.1 (%T.as_type.67d) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref @MakeC.%C.loc12_35.1 (%C.81a) = out_param call_param1
// CHECK:STDOUT:     %return: ref @MakeC.%C.loc12_35.1 (%C.81a) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Z.facet.loc11: %Z.type = facet_value %D.decl, (constants.%Z.impl_witness) [concrete = constants.%Z.facet]
// CHECK:STDOUT:   %.loc11: %Z.type = converted %D.decl, %Z.facet.loc11 [concrete = constants.%Z.facet]
// CHECK:STDOUT:   %Z.facet.loc12: %Z.type = facet_value %D.decl, (constants.%Z.impl_witness) [concrete = constants.%Z.facet]
// CHECK:STDOUT:   %.loc12: %Z.type = converted %D.decl, %Z.facet.loc12 [concrete = constants.%Z.facet]
// CHECK:STDOUT:   inline_cpp "auto CallMake() -> Carbon::C<Carbon::D> {\n  return Carbon::MakeC(Carbon::MakeD());\n}\n"
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @Z {
// CHECK:STDOUT:   %Self: %Z.type = symbolic_binding Self, 0 [symbolic = constants.%Self.100]
// CHECK:STDOUT:   %Z.WithSelf.decl = interface_with_self_decl @Z [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @D.as.Z.impl: %D.ref as %Z.ref {
// CHECK:STDOUT:   %Z.impl_witness_table = impl_witness_table (), @D.as.Z.impl [concrete]
// CHECK:STDOUT:   %Z.impl_witness: <witness> = impl_witness %Z.impl_witness_table [concrete = constants.%Z.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   extend %Z.ref
// CHECK:STDOUT:   witness = %Z.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %.loc7_18: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc7_19: type = converted %.loc7_18, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:   adapt_decl %.loc7_19, false [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT:   .D = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @C(%T.loc11_10.2: %Z.type) {
// CHECK:STDOUT:   %T.patt.loc11_10.2: %pattern_type.073 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_10.2 (constants.%T.patt.85e)]
// CHECK:STDOUT:   %T.loc11_10.1: %Z.type = symbolic_binding T, 0 [symbolic = %T.loc11_10.1 (constants.%T.100)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %.loc11_24: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc11_25: type = converted %.loc11_24, constants.%empty_struct_type [concrete = constants.%empty_struct_type]
// CHECK:STDOUT:     adapt_decl %.loc11_25, false [concrete]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%C.81a
// CHECK:STDOUT:     .C = <poisoned>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeD() -> out %return.param: %D {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc9_27: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %D.ref.loc9_32: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc9_29.1: %D = as_compatible %empty_struct [concrete = constants.%D.val]
// CHECK:STDOUT:   %.loc9_29.2: %D = converted %.loc9_27, %.loc9_29.1 [concrete = constants.%D.val]
// CHECK:STDOUT:   %.loc9_33.1: %empty_struct_type = as_compatible %.loc9_29.2 [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc9_33.2: init %empty_struct_type = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc9_33.3: init %D = as_compatible %.loc9_33.2 [concrete = constants.%D.val]
// CHECK:STDOUT:   %.loc9_33.4: init %D = converted %.loc9_29.2, %.loc9_33.3 [concrete = constants.%D.val]
// CHECK:STDOUT:   return %.loc9_33.4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @MakeC(%T.loc12_11.2: %Z.type) {
// CHECK:STDOUT:   %T.patt.loc12_11.2: %pattern_type.073 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_11.2 (constants.%T.patt.85e)]
// CHECK:STDOUT:   %T.loc12_11.1: %Z.type = symbolic_binding T, 0 [symbolic = %T.loc12_11.1 (constants.%T.100)]
// CHECK:STDOUT:   %T.as_type.loc12_26.1: type = facet_access_type %T.loc12_11.1 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.67d)]
// CHECK:STDOUT:   %pattern_type.loc12_24: type = pattern_type %T.as_type.loc12_26.1 [symbolic = %pattern_type.loc12_24 (constants.%pattern_type.f0f)]
// CHECK:STDOUT:   %t.param_patt.loc12_24.2: @MakeC.%pattern_type.loc12_24 (%pattern_type.f0f) = value_param_pattern [symbolic = %t.param_patt.loc12_24.2 (constants.%t.param_patt.6fa)]
// CHECK:STDOUT:   %t.patt.loc12_24.2: @MakeC.%pattern_type.loc12_24 (%pattern_type.f0f) = wrapper_binding_pattern t, %t.param_patt.loc12_24.2 [symbolic = %t.patt.loc12_24.2 (constants.%t.patt.021)]
// CHECK:STDOUT:   %C.loc12_35.1: type = class_type @C, @C(%T.loc12_11.1) [symbolic = %C.loc12_35.1 (constants.%C.81a)]
// CHECK:STDOUT:   %.loc12_35.1: Core.Form = init_form %C.loc12_35.1 [symbolic = %.loc12_35.1 (constants.%.69b)]
// CHECK:STDOUT:   %pattern_type.loc12_35: type = pattern_type %C.loc12_35.1 [symbolic = %pattern_type.loc12_35 (constants.%pattern_type.613)]
// CHECK:STDOUT:   %return.param_patt.loc12_35.2: @MakeC.%pattern_type.loc12_35 (%pattern_type.613) = out_param_pattern [symbolic = %return.param_patt.loc12_35.2 (constants.%return.param_patt.73a)]
// CHECK:STDOUT:   %return.patt.loc12_29.2: @MakeC.%pattern_type.loc12_35 (%pattern_type.613) = return_slot_pattern %return.param_patt.loc12_35.2, %C.loc12_35.1 [symbolic = %return.patt.loc12_29.2 (constants.%return.patt.1d8)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12_24: <witness> = require_complete_type %T.as_type.loc12_26.1 [symbolic = %require_complete.loc12_24 (constants.%require_complete.de0)]
// CHECK:STDOUT:   %require_complete.loc12_29: <witness> = require_complete_type %C.loc12_35.1 [symbolic = %require_complete.loc12_29 (constants.%require_complete.07b)]
// CHECK:STDOUT:   %C.val: @MakeC.%C.loc12_35.1 (%C.81a) = struct_value () [symbolic = %C.val (constants.%C.val.d1e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @MakeC.%T.as_type.loc12_26.1 (%T.as_type.67d)) -> out %return.param: @MakeC.%C.loc12_35.1 (%C.81a) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc13_11: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %C.ref.loc13: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:     %T.ref.loc13: %Z.type = name_ref T, %T.loc12_11.2 [symbolic = %T.loc12_11.1 (constants.%T.100)]
// CHECK:STDOUT:     %C.loc13: type = class_type @C, @C(constants.%T.100) [symbolic = %C.loc12_35.1 (constants.%C.81a)]
// CHECK:STDOUT:     %empty_struct: %empty_struct_type = struct_value () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc13_13.1: @MakeC.%C.loc12_35.1 (%C.81a) = as_compatible %empty_struct [symbolic = %C.val (constants.%C.val.d1e)]
// CHECK:STDOUT:     %.loc13_13.2: @MakeC.%C.loc12_35.1 (%C.81a) = converted %.loc13_11, %.loc13_13.1 [symbolic = %C.val (constants.%C.val.d1e)]
// CHECK:STDOUT:     %.loc13_20.1: %empty_struct_type = as_compatible %.loc13_13.2 [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc13_20.2: init %empty_struct_type = struct_init () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc13_20.3: init @MakeC.%C.loc12_35.1 (%C.81a) = as_compatible %.loc13_20.2 [symbolic = %C.val (constants.%C.val.d1e)]
// CHECK:STDOUT:     %.loc13_20.4: init @MakeC.%C.loc12_35.1 (%C.81a) = converted %.loc13_13.2, %.loc13_20.3 [symbolic = %C.val (constants.%C.val.d1e)]
// CHECK:STDOUT:     return %.loc13_20.4
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_15.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc11_15.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_15.2(%self.param: ref %C.fe6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc11_15.2(%self.param: ref %C.fe6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeD.cpp_thunk(%_.param: ref %D) [cpp_thunk file.%MakeD.decl] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MakeD.ref: %MakeD.type = name_ref MakeD, file.%MakeD.decl [concrete = constants.%MakeD]
// CHECK:STDOUT:   %MakeD.call: init %D = call %MakeD.ref()
// CHECK:STDOUT:   assign %_.param, %MakeD.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc7(%self.param: ref %D) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeC.cpp_thunk(%_.param.loc12_37.1: ref %D, %_.param.loc12_37.2: ref %C.fe6) [cpp_thunk file.%MakeC.decl, @MakeC(constants.%Z.facet)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MakeC.ref: %MakeC.type = name_ref MakeC, file.%MakeC.decl [concrete = constants.%MakeC]
// CHECK:STDOUT:   %MakeC.specific_fn: <specific function> = specific_function %MakeC.ref, @MakeC(constants.%Z.facet) [concrete = constants.%MakeC.specific_fn]
// CHECK:STDOUT:   %.loc12_37.1: ref %empty_struct_type = as_compatible %_.param.loc12_37.1
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc12_37.2: %D = as_compatible %empty_struct [concrete = constants.%D.val]
// CHECK:STDOUT:   %.loc12_37.3: %D = converted %_.param.loc12_37.1, %.loc12_37.2 [concrete = constants.%D.val]
// CHECK:STDOUT:   %MakeC.call: init %C.fe6 = call %MakeC.specific_fn(%.loc12_37.3)
// CHECK:STDOUT:   assign %_.param.loc12_37.2, %MakeC.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Z.WithSelf(constants.%Self.100) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Z.WithSelf(constants.%Z.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%T.100) {
// CHECK:STDOUT:   %T.patt.loc11_10.2 => constants.%T.patt.85e
// CHECK:STDOUT:   %T.loc11_10.1 => constants.%T.100
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MakeC(constants.%T.100) {
// CHECK:STDOUT:   %T.patt.loc12_11.2 => constants.%T.patt.85e
// CHECK:STDOUT:   %T.loc12_11.1 => constants.%T.100
// CHECK:STDOUT:   %T.as_type.loc12_26.1 => constants.%T.as_type.67d
// CHECK:STDOUT:   %pattern_type.loc12_24 => constants.%pattern_type.f0f
// CHECK:STDOUT:   %t.param_patt.loc12_24.2 => constants.%t.param_patt.6fa
// CHECK:STDOUT:   %t.patt.loc12_24.2 => constants.%t.patt.021
// CHECK:STDOUT:   %C.loc12_35.1 => constants.%C.81a
// CHECK:STDOUT:   %.loc12_35.1 => constants.%.69b
// CHECK:STDOUT:   %pattern_type.loc12_35 => constants.%pattern_type.613
// CHECK:STDOUT:   %return.param_patt.loc12_35.2 => constants.%return.param_patt.73a
// CHECK:STDOUT:   %return.patt.loc12_29.2 => constants.%return.patt.1d8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%Z.facet) {
// CHECK:STDOUT:   %T.patt.loc11_10.2 => constants.%T.patt.85e
// CHECK:STDOUT:   %T.loc11_10.1 => constants.%Z.facet
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MakeC(constants.%Z.facet) {
// CHECK:STDOUT:   %T.patt.loc12_11.2 => constants.%T.patt.85e
// CHECK:STDOUT:   %T.loc12_11.1 => constants.%Z.facet
// CHECK:STDOUT:   %T.as_type.loc12_26.1 => constants.%D
// CHECK:STDOUT:   %pattern_type.loc12_24 => constants.%pattern_type.d8d
// CHECK:STDOUT:   %t.param_patt.loc12_24.2 => constants.%t.param_patt.862
// CHECK:STDOUT:   %t.patt.loc12_24.2 => constants.%t.patt.0d1
// CHECK:STDOUT:   %C.loc12_35.1 => constants.%C.fe6
// CHECK:STDOUT:   %.loc12_35.1 => constants.%.3ff
// CHECK:STDOUT:   %pattern_type.loc12_35 => constants.%pattern_type.b6d
// CHECK:STDOUT:   %return.param_patt.loc12_35.2 => constants.%return.param_patt.f5f
// CHECK:STDOUT:   %return.patt.loc12_29.2 => constants.%return.patt.c89
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12_24 => constants.%complete_type
// CHECK:STDOUT:   %require_complete.loc12_29 => constants.%complete_type
// CHECK:STDOUT:   %C.val => constants.%C.val.3e2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic_type_impls_interface.carbon = $generic_type_impls_interface
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Self.as_type.501: type = facet_access_type %Self.185 [symbolic]
// CHECK:STDOUT:   %pattern_type.2a6a03.1: type = pattern_type %Self.as_type.501 [symbolic]
// CHECK:STDOUT:   %self.param_patt.1f3d56.1: %pattern_type.2a6a03.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.2c9165.1: %pattern_type.2a6a03.1 = wrapper_binding_pattern self, %self.param_patt.1f3d56.1 [symbolic]
// CHECK:STDOUT:   %.b122e5.1: Core.Form = init_form %Self.as_type.501 [symbolic]
// CHECK:STDOUT:   %return.param_patt.4cc57d.1: %pattern_type.2a6a03.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.25cfd8.1: %pattern_type.2a6a03.1 = return_slot_pattern %return.param_patt.4cc57d.1, %Self.as_type.501 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Doit.type.1825eb.1: type = fn_type @I.WithSelf.Doit, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Doit.82b6e3.1: %I.WithSelf.Doit.type.1825eb.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.eeb: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.Doit.decl [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %.b03: <witness> = impl_self_witness %A, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.8d2: <witness> = impl_witness @A.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %self.param_patt.04e: %pattern_type.9ef = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.7cd: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt.04e [concrete]
// CHECK:STDOUT:   %.cbf: Core.Form = init_form %A [concrete]
// CHECK:STDOUT:   %return.param_patt.f0c: %pattern_type.9ef = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.a6d: %pattern_type.9ef = return_slot_pattern %return.param_patt.f0c, %A [concrete]
// CHECK:STDOUT:   %A.as.I.impl.Doit.type: type = fn_type @A.as.I.impl.Doit [concrete]
// CHECK:STDOUT:   %A.as.I.impl.Doit: %A.as.I.impl.Doit.type = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet.3be: %I.type = facet_value %A, (%I.impl_witness.8d2) [concrete]
// CHECK:STDOUT:   %I.WithSelf.Doit.type.eb2: type = fn_type @I.WithSelf.Doit, @I.WithSelf(%I.facet.3be) [concrete]
// CHECK:STDOUT:   %I.WithSelf.Doit.b80: %I.WithSelf.Doit.type.eb2 = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %A.val: %A = struct_value () [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %.d64: <witness> = impl_self_witness %B, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.fed: <witness> = impl_witness @B.as.I.impl.%I.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.e39: type = pattern_type %B [concrete]
// CHECK:STDOUT:   %self.param_patt.f1f: %pattern_type.e39 = value_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.4c3: %pattern_type.e39 = wrapper_binding_pattern self, %self.param_patt.f1f [concrete]
// CHECK:STDOUT:   %.d83: Core.Form = init_form %B [concrete]
// CHECK:STDOUT:   %return.param_patt.934: %pattern_type.e39 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.911: %pattern_type.e39 = return_slot_pattern %return.param_patt.934, %B [concrete]
// CHECK:STDOUT:   %B.as.I.impl.Doit.type: type = fn_type @B.as.I.impl.Doit [concrete]
// CHECK:STDOUT:   %B.as.I.impl.Doit: %B.as.I.impl.Doit.type = struct_value () [concrete]
// CHECK:STDOUT:   %I.facet.112: %I.type = facet_value %B, (%I.impl_witness.fed) [concrete]
// CHECK:STDOUT:   %I.WithSelf.Doit.type.2b1: type = fn_type @I.WithSelf.Doit, @I.WithSelf(%I.facet.112) [concrete]
// CHECK:STDOUT:   %I.WithSelf.Doit.090: %I.WithSelf.Doit.type.2b1 = struct_value () [concrete]
// CHECK:STDOUT:   %B.val: %B = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.f4e: type = pattern_type %I.type [concrete]
// CHECK:STDOUT:   %T.patt.c58: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.185: %I.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.185 [symbolic]
// CHECK:STDOUT:   %pattern_type.2a6a03.2: type = pattern_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %t.param_patt.c12: %pattern_type.2a6a03.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.678: %pattern_type.2a6a03.2 = wrapper_binding_pattern t, %t.param_patt.c12 [symbolic]
// CHECK:STDOUT:   %.b122e5.2: Core.Form = init_form %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %return.param_patt.4cc57d.2: %pattern_type.2a6a03.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.25cfd8.2: %pattern_type.2a6a03.2 = return_slot_pattern %return.param_patt.4cc57d.2, %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.d96: <witness> = require_complete_type %T.as_type.501 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Doit.type.1825eb.2: type = fn_type @I.WithSelf.Doit, @I.WithSelf(%T.185) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.Doit.82b6e3.2: %I.WithSelf.Doit.type.1825eb.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %T.185, @I [symbolic]
// CHECK:STDOUT:   %.6cc: type = fn_type_with_self_type %I.WithSelf.Doit.type.1825eb.2, %T.185 [symbolic]
// CHECK:STDOUT:   %impl.elem0.40f: %.6cc = impl_witness_access %I.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %self.param_patt.1f3d56.2: %pattern_type.2a6a03.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %self.patt.2c9165.2: %pattern_type.2a6a03.2 = wrapper_binding_pattern self, %self.param_patt.1f3d56.2 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.f47: <specific function> = specific_impl_function %impl.elem0.40f, @I.WithSelf.Doit(%T.185) [symbolic]
// CHECK:STDOUT:   %t.param_patt.169: %pattern_type.9ef = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.490: %pattern_type.9ef = wrapper_binding_pattern t, %t.param_patt.169 [concrete]
// CHECK:STDOUT:   %F.specific_fn.171: <specific function> = specific_function %F, @F(%I.facet.3be) [concrete]
// CHECK:STDOUT:   %t.param_patt.267: %pattern_type.e39 = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.614: %pattern_type.e39 = wrapper_binding_pattern t, %t.param_patt.267 [concrete]
// CHECK:STDOUT:   %F.specific_fn.eca: <specific function> = specific_function %F, @F(%I.facet.112) [concrete]
// CHECK:STDOUT:   %.4a3: type = fn_type_with_self_type %I.WithSelf.Doit.type.eb2, %I.facet.3be [concrete]
// CHECK:STDOUT:   %.d77: type = fn_type_with_self_type %I.WithSelf.Doit.type.2b1, %I.facet.112 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %I.decl: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   %A.decl: type = class_decl @A [concrete = constants.%A] {} {}
// CHECK:STDOUT:   %B.decl: type = class_decl @B [concrete = constants.%B] {} {}
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc24_7.1: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc24_7.2 (constants.%T.patt.c58)]
// CHECK:STDOUT:     %t.param_patt.loc24_13.1: @F.%pattern_type (%pattern_type.2a6a03.2) = value_param_pattern [symbolic = %t.param_patt.loc24_13.2 (constants.%t.param_patt.c12)]
// CHECK:STDOUT:     %t.patt.loc24_13.1: @F.%pattern_type (%pattern_type.2a6a03.2) = wrapper_binding_pattern t, %t.param_patt.loc24_13.1 [symbolic = %t.patt.loc24_13.2 (constants.%t.patt.678)]
// CHECK:STDOUT:     %return.param_patt.loc24_21.1: @F.%pattern_type (%pattern_type.2a6a03.2) = out_param_pattern [symbolic = %return.param_patt.loc24_21.2 (constants.%return.param_patt.4cc57d.2)]
// CHECK:STDOUT:     %return.patt.loc24_18.1: @F.%pattern_type (%pattern_type.2a6a03.2) = return_slot_pattern %return.param_patt.loc24_21.1, %.loc24_21.3 [symbolic = %return.patt.loc24_18.2 (constants.%return.patt.25cfd8.2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc24_21: %I.type = name_ref T, %T.loc24_7.2 [symbolic = %T.loc24_7.1 (constants.%T.185)]
// CHECK:STDOUT:     %T.as_type.loc24_21: type = facet_access_type %T.ref.loc24_21 [symbolic = %T.as_type.loc24_15.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:     %.loc24_21.3: type = converted %T.ref.loc24_21, %T.as_type.loc24_21 [symbolic = %T.as_type.loc24_15.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:     %.loc24_21.4: Core.Form = init_form %.loc24_21.3 [symbolic = %.loc24_21.2 (constants.%.b122e5.2)]
// CHECK:STDOUT:     %.loc24_9: type = splice_block %I.ref [concrete = constants.%I.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc24_7.2: %I.type = symbolic_binding T, 0 [symbolic = %T.loc24_7.1 (constants.%T.185)]
// CHECK:STDOUT:     %t.param: @F.%T.as_type.loc24_15.1 (%T.as_type.501) = value_param call_param0
// CHECK:STDOUT:     %.loc24_15.1: type = splice_block %.loc24_15.2 [symbolic = %T.as_type.loc24_15.1 (constants.%T.as_type.501)] {
// CHECK:STDOUT:       %T.ref.loc24_15: %I.type = name_ref T, %T.loc24_7.2 [symbolic = %T.loc24_7.1 (constants.%T.185)]
// CHECK:STDOUT:       %T.as_type.loc24_15.2: type = facet_access_type %T.ref.loc24_15 [symbolic = %T.as_type.loc24_15.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:       %.loc24_15.2: type = converted %T.ref.loc24_15, %T.as_type.loc24_15.2 [symbolic = %T.as_type.loc24_15.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @F.%T.as_type.loc24_15.1 (%T.as_type.501) = wrapper_binding t, %t.param
// CHECK:STDOUT:     %return.param: ref @F.%T.as_type.loc24_15.1 (%T.as_type.501) = out_param call_param1
// CHECK:STDOUT:     %return: ref @F.%T.as_type.loc24_15.1 (%T.as_type.501) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %I.facet.loc24_23.1: %I.type = facet_value %A.decl, (constants.%I.impl_witness.8d2) [concrete = constants.%I.facet.3be]
// CHECK:STDOUT:   %.loc24_23.1: %I.type = converted %A.decl, %I.facet.loc24_23.1 [concrete = constants.%I.facet.3be]
// CHECK:STDOUT:   %I.facet.loc24_23.2: %I.type = facet_value %B.decl, (constants.%I.impl_witness.fed) [concrete = constants.%I.facet.112]
// CHECK:STDOUT:   %.loc24_23.2: %I.type = converted %B.decl, %I.facet.loc24_23.2 [concrete = constants.%I.facet.112]
// CHECK:STDOUT:   inline_cpp "Carbon::B CallInterfaceF() {\n  Carbon::A a;\n  Carbon::B b;\n  Carbon::F(a);\n  return Carbon::F(b);\n}\n"
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @I {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = constants.%Self.185]
// CHECK:STDOUT:   %I.WithSelf.decl = interface_with_self_decl @I [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %I.WithSelf.Doit.decl: @I.WithSelf.%I.WithSelf.Doit.type (%I.WithSelf.Doit.type.1825eb.1) = fn_decl @I.WithSelf.Doit [symbolic = @I.WithSelf.%I.WithSelf.Doit (constants.%I.WithSelf.Doit.82b6e3.1)] {
// CHECK:STDOUT:     %self.param_patt.loc6_11.1: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = value_param_pattern [symbolic = %self.param_patt.loc6_11.2 (constants.%self.param_patt.1f3d56.1)]
// CHECK:STDOUT:     %self.patt.loc6_11.1: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = wrapper_binding_pattern self, %self.param_patt.loc6_11.1 [symbolic = %self.patt.loc6_11.2 (constants.%self.patt.2c9165.1)]
// CHECK:STDOUT:     %return.param_patt.loc6_20.1: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = out_param_pattern [symbolic = %return.param_patt.loc6_20.2 (constants.%return.param_patt.4cc57d.1)]
// CHECK:STDOUT:     %return.patt.loc6_17.1: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = return_slot_pattern %return.param_patt.loc6_20.1, %.loc6_20.2 [symbolic = %return.patt.loc6_17.2 (constants.%return.patt.25cfd8.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref.loc6_20: %I.type = name_ref Self, @I.%Self [symbolic = %Self (constants.%Self.185)]
// CHECK:STDOUT:     %Self.as_type.loc6_20: type = facet_access_type %Self.ref.loc6_20 [symbolic = %Self.as_type.loc6_11.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:     %.loc6_20.2: type = converted %Self.ref.loc6_20, %Self.as_type.loc6_20 [symbolic = %Self.as_type.loc6_11.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:     %.loc6_20.3: Core.Form = init_form %.loc6_20.2 [symbolic = %.loc6_20.1 (constants.%.b122e5.1)]
// CHECK:STDOUT:     %self.param: @I.WithSelf.Doit.%Self.as_type.loc6_11.1 (%Self.as_type.501) = value_param call_param0
// CHECK:STDOUT:     %.loc6_11.1: type = splice_block %.loc6_11.2 [symbolic = %Self.as_type.loc6_11.1 (constants.%Self.as_type.501)] {
// CHECK:STDOUT:       %Self.ref.loc6_11: %I.type = name_ref Self, @I.%Self [symbolic = %Self (constants.%Self.185)]
// CHECK:STDOUT:       %Self.as_type.loc6_11.2: type = facet_access_type %Self.ref.loc6_11 [symbolic = %Self.as_type.loc6_11.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:       %.loc6_11.2: type = converted %Self.ref.loc6_11, %Self.as_type.loc6_11.2 [symbolic = %Self.as_type.loc6_11.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %self: @I.WithSelf.Doit.%Self.as_type.loc6_11.1 (%Self.as_type.501) = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref @I.WithSelf.Doit.%Self.as_type.loc6_11.1 (%Self.as_type.501) = out_param call_param1
// CHECK:STDOUT:     %return: ref @I.WithSelf.Doit.%Self.as_type.loc6_11.1 (%Self.as_type.501) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, %I.WithSelf.Doit.decl [concrete = constants.%assoc0.eeb]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .Doit = @I.WithSelf.%assoc0
// CHECK:STDOUT:   witness = (@I.WithSelf.%I.WithSelf.Doit.decl)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @A.as.I.impl: %Self.ref as %I.ref {
// CHECK:STDOUT:   %A.as.I.impl.Doit.decl: %A.as.I.impl.Doit.type = fn_decl @A.as.I.impl.Doit [concrete = constants.%A.as.I.impl.Doit] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.9ef = value_param_pattern [concrete = constants.%self.param_patt.04e]
// CHECK:STDOUT:     %self.patt: %pattern_type.9ef = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.7cd]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.9ef = out_param_pattern [concrete = constants.%return.param_patt.f0c]
// CHECK:STDOUT:     %return.patt: %pattern_type.9ef = return_slot_pattern %return.param_patt, %Self.ref.loc11_29 [concrete = constants.%return.patt.a6d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref.loc11_29: type = name_ref Self, constants.%A [concrete = constants.%A]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %Self.ref.loc11_29 [concrete = constants.%.cbf]
// CHECK:STDOUT:     %self.param: %A = value_param call_param0
// CHECK:STDOUT:     %Self.ref.loc11_20: type = name_ref Self, constants.%A [concrete = constants.%A]
// CHECK:STDOUT:     %self: %A = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %A = out_param call_param1
// CHECK:STDOUT:     %return: ref %A = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %I.impl_witness_table = impl_witness_table (%A.as.I.impl.Doit.decl), @A.as.I.impl [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness %I.impl_witness_table [concrete = constants.%I.impl_witness.8d2]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Doit = %A.as.I.impl.Doit.decl
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @B.as.I.impl: %Self.ref as %I.ref {
// CHECK:STDOUT:   %B.as.I.impl.Doit.decl: %B.as.I.impl.Doit.type = fn_decl @B.as.I.impl.Doit [concrete = constants.%B.as.I.impl.Doit] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.e39 = value_param_pattern [concrete = constants.%self.param_patt.f1f]
// CHECK:STDOUT:     %self.patt: %pattern_type.e39 = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.4c3]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.e39 = out_param_pattern [concrete = constants.%return.param_patt.934]
// CHECK:STDOUT:     %return.patt: %pattern_type.e39 = return_slot_pattern %return.param_patt, %Self.ref.loc18_29 [concrete = constants.%return.patt.911]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Self.ref.loc18_29: type = name_ref Self, constants.%B [concrete = constants.%B]
// CHECK:STDOUT:     %.loc18: Core.Form = init_form %Self.ref.loc18_29 [concrete = constants.%.d83]
// CHECK:STDOUT:     %self.param: %B = value_param call_param0
// CHECK:STDOUT:     %Self.ref.loc18_20: type = name_ref Self, constants.%B [concrete = constants.%B]
// CHECK:STDOUT:     %self: %B = wrapper_binding self, %self.param
// CHECK:STDOUT:     %return.param: ref %B = out_param call_param1
// CHECK:STDOUT:     %return: ref %B = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %I.impl_witness_table = impl_witness_table (%B.as.I.impl.Doit.decl), @B.as.I.impl [concrete]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness %I.impl_witness_table [concrete = constants.%I.impl_witness.fed]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Doit = %B.as.I.impl.Doit.decl
// CHECK:STDOUT:   extend %I.ref
// CHECK:STDOUT:   witness = %I.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @A {
// CHECK:STDOUT:   impl_decl @A.as.I.impl [concrete] {} {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%A [concrete = constants.%A]
// CHECK:STDOUT:     %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc10: <witness> = impl_self_witness @A.as.I.impl.%Self.ref, @I [symbolic_self = constants.%.b03]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%A
// CHECK:STDOUT:   .I = <poisoned>
// CHECK:STDOUT:   .A = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @B {
// CHECK:STDOUT:   impl_decl @B.as.I.impl [concrete] {} {
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%B [concrete = constants.%B]
// CHECK:STDOUT:     %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc17: <witness> = impl_self_witness @B.as.I.impl.%Self.ref, @I [symbolic_self = constants.%.d64]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%B
// CHECK:STDOUT:   .I = <poisoned>
// CHECK:STDOUT:   .B = <poisoned>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.Doit(@I.%Self: %I.type) {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = %Self (constants.%Self.185)]
// CHECK:STDOUT:   %Self.as_type.loc6_11.1: type = facet_access_type %Self [symbolic = %Self.as_type.loc6_11.1 (constants.%Self.as_type.501)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Self.as_type.loc6_11.1 [symbolic = %pattern_type (constants.%pattern_type.2a6a03.1)]
// CHECK:STDOUT:   %self.param_patt.loc6_11.2: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = value_param_pattern [symbolic = %self.param_patt.loc6_11.2 (constants.%self.param_patt.1f3d56.1)]
// CHECK:STDOUT:   %self.patt.loc6_11.2: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = wrapper_binding_pattern self, %self.param_patt.loc6_11.2 [symbolic = %self.patt.loc6_11.2 (constants.%self.patt.2c9165.1)]
// CHECK:STDOUT:   %.loc6_20.1: Core.Form = init_form %Self.as_type.loc6_11.1 [symbolic = %.loc6_20.1 (constants.%.b122e5.1)]
// CHECK:STDOUT:   %return.param_patt.loc6_20.2: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = out_param_pattern [symbolic = %return.param_patt.loc6_20.2 (constants.%return.param_patt.4cc57d.1)]
// CHECK:STDOUT:   %return.patt.loc6_17.2: @I.WithSelf.Doit.%pattern_type (%pattern_type.2a6a03.1) = return_slot_pattern %return.param_patt.loc6_20.2, %Self.as_type.loc6_11.1 [symbolic = %return.patt.loc6_17.2 (constants.%return.patt.25cfd8.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%self.param: @I.WithSelf.Doit.%Self.as_type.loc6_11.1 (%Self.as_type.501)) -> out %return.param: @I.WithSelf.Doit.%Self.as_type.loc6_11.1 (%Self.as_type.501);
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @A.as.I.impl.Doit(%self.param: %A) -> out %return.param: %A {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc12_15.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc12_15.2: init %A to %return.param = class_init () [concrete = constants.%A.val]
// CHECK:STDOUT:   %.loc12_16: init %A = converted %.loc12_15.1, %.loc12_15.2 [concrete = constants.%A.val]
// CHECK:STDOUT:   return %.loc12_16 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @B.as.I.impl.Doit(%self.param: %B) -> out %return.param: %B {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_15.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   %.loc19_15.2: init %B to %return.param = class_init () [concrete = constants.%B.val]
// CHECK:STDOUT:   %.loc19_16: init %B = converted %.loc19_15.1, %.loc19_15.2 [concrete = constants.%B.val]
// CHECK:STDOUT:   return %.loc19_16 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc24_7.2: %I.type) {
// CHECK:STDOUT:   %T.patt.loc24_7.2: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc24_7.2 (constants.%T.patt.c58)]
// CHECK:STDOUT:   %T.loc24_7.1: %I.type = symbolic_binding T, 0 [symbolic = %T.loc24_7.1 (constants.%T.185)]
// CHECK:STDOUT:   %T.as_type.loc24_15.1: type = facet_access_type %T.loc24_7.1 [symbolic = %T.as_type.loc24_15.1 (constants.%T.as_type.501)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc24_15.1 [symbolic = %pattern_type (constants.%pattern_type.2a6a03.2)]
// CHECK:STDOUT:   %t.param_patt.loc24_13.2: @F.%pattern_type (%pattern_type.2a6a03.2) = value_param_pattern [symbolic = %t.param_patt.loc24_13.2 (constants.%t.param_patt.c12)]
// CHECK:STDOUT:   %t.patt.loc24_13.2: @F.%pattern_type (%pattern_type.2a6a03.2) = wrapper_binding_pattern t, %t.param_patt.loc24_13.2 [symbolic = %t.patt.loc24_13.2 (constants.%t.patt.678)]
// CHECK:STDOUT:   %.loc24_21.2: Core.Form = init_form %T.as_type.loc24_15.1 [symbolic = %.loc24_21.2 (constants.%.b122e5.2)]
// CHECK:STDOUT:   %return.param_patt.loc24_21.2: @F.%pattern_type (%pattern_type.2a6a03.2) = out_param_pattern [symbolic = %return.param_patt.loc24_21.2 (constants.%return.param_patt.4cc57d.2)]
// CHECK:STDOUT:   %return.patt.loc24_18.2: @F.%pattern_type (%pattern_type.2a6a03.2) = return_slot_pattern %return.param_patt.loc24_21.2, %T.as_type.loc24_15.1 [symbolic = %return.patt.loc24_18.2 (constants.%return.patt.25cfd8.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc24_15.1 [symbolic = %require_complete (constants.%require_complete.d96)]
// CHECK:STDOUT:   %I.WithSelf.Doit.type: type = fn_type @I.WithSelf.Doit, @I.WithSelf(%T.loc24_7.1) [symbolic = %I.WithSelf.Doit.type (constants.%I.WithSelf.Doit.type.1825eb.2)]
// CHECK:STDOUT:   %.loc25: type = fn_type_with_self_type %I.WithSelf.Doit.type, %T.loc24_7.1 [symbolic = %.loc25 (constants.%.6cc)]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc24_7.1, @I [symbolic = %I.lookup_impl_witness (constants.%I.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc25_11.2: @F.%.loc25 (%.6cc) = impl_witness_access %I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc25_11.2 (constants.%impl.elem0.40f)]
// CHECK:STDOUT:   %specific_impl_fn.loc25_11.2: <specific function> = specific_impl_function %impl.elem0.loc25_11.2, @I.WithSelf.Doit(%T.loc24_7.1) [symbolic = %specific_impl_fn.loc25_11.2 (constants.%specific_impl_fn.f47)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @F.%T.as_type.loc24_15.1 (%T.as_type.501)) -> out %return.param: @F.%T.as_type.loc24_15.1 (%T.as_type.501) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: @F.%T.as_type.loc24_15.1 (%T.as_type.501) = name_ref t, %t
// CHECK:STDOUT:     %Doit.ref: %I.assoc_type = name_ref Doit, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.eeb]
// CHECK:STDOUT:     %impl.elem0.loc25_11.1: @F.%.loc25 (%.6cc) = impl_witness_access constants.%I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc25_11.2 (constants.%impl.elem0.40f)]
// CHECK:STDOUT:     %bound_method.loc25_11: <bound method> = bound_method %t.ref, %impl.elem0.loc25_11.1
// CHECK:STDOUT:     %specific_impl_fn.loc25_11.1: <specific function> = specific_impl_function %impl.elem0.loc25_11.1, @I.WithSelf.Doit(constants.%T.185) [symbolic = %specific_impl_fn.loc25_11.2 (constants.%specific_impl_fn.f47)]
// CHECK:STDOUT:     %bound_method.loc25_17: <bound method> = bound_method %t.ref, %specific_impl_fn.loc25_11.1
// CHECK:STDOUT:     %.loc24_21.1: ref @F.%T.as_type.loc24_15.1 (%T.as_type.501) = splice_block %return.param {}
// CHECK:STDOUT:     %I.WithSelf.Doit.call: init @F.%T.as_type.loc24_15.1 (%T.as_type.501) to %.loc24_21.1 = call %bound_method.loc25_17(%t.ref)
// CHECK:STDOUT:     return %I.WithSelf.Doit.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F.cpp_thunk.631(%_.param.loc24_23.1: ref %A, %_.param.loc24_23.2: ref %A) [cpp_thunk file.%F.decl, @F(constants.%I.facet.3be)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%I.facet.3be) [concrete = constants.%F.specific_fn.171]
// CHECK:STDOUT:   %.loc24_23.1: ref %A = splice_block %_.param.loc24_23.2 {}
// CHECK:STDOUT:   %.loc24_23.2: %A = acquire_value %_.param.loc24_23.1
// CHECK:STDOUT:   %F.call: init %A to %.loc24_23.1 = call %F.specific_fn(%.loc24_23.2)
// CHECK:STDOUT:   assign %_.param.loc24_23.2, %F.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F.cpp_thunk.b85(%_.param.loc24_23.1: ref %B, %_.param.loc24_23.2: ref %B) [cpp_thunk file.%F.decl, @F(constants.%I.facet.112)] {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%I.facet.112) [concrete = constants.%F.specific_fn.eca]
// CHECK:STDOUT:   %.loc24_23.1: ref %B = splice_block %_.param.loc24_23.2 {}
// CHECK:STDOUT:   %.loc24_23.2: %B = acquire_value %_.param.loc24_23.1
// CHECK:STDOUT:   %F.call: init %B to %.loc24_23.1 = call %F.specific_fn(%.loc24_23.2)
// CHECK:STDOUT:   assign %_.param.loc24_23.2, %F.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%Self.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %I.WithSelf.Doit.type => constants.%I.WithSelf.Doit.type.1825eb.1
// CHECK:STDOUT:   %I.WithSelf.Doit => constants.%I.WithSelf.Doit.82b6e3.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.Doit(constants.%Self.185) {
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %Self.as_type.loc6_11.1 => constants.%Self.as_type.501
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2a6a03.1
// CHECK:STDOUT:   %self.param_patt.loc6_11.2 => constants.%self.param_patt.1f3d56.1
// CHECK:STDOUT:   %self.patt.loc6_11.2 => constants.%self.patt.2c9165.1
// CHECK:STDOUT:   %.loc6_20.1 => constants.%.b122e5.1
// CHECK:STDOUT:   %return.param_patt.loc6_20.2 => constants.%return.param_patt.4cc57d.1
// CHECK:STDOUT:   %return.patt.loc6_17.2 => constants.%return.patt.25cfd8.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.3be) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.3be
// CHECK:STDOUT:   %I.WithSelf.Doit.type => constants.%I.WithSelf.Doit.type.eb2
// CHECK:STDOUT:   %I.WithSelf.Doit => constants.%I.WithSelf.Doit.b80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.Doit(constants.%I.facet.3be) {
// CHECK:STDOUT:   %Self => constants.%I.facet.3be
// CHECK:STDOUT:   %Self.as_type.loc6_11.1 => constants.%A
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9ef
// CHECK:STDOUT:   %self.param_patt.loc6_11.2 => constants.%self.param_patt.04e
// CHECK:STDOUT:   %self.patt.loc6_11.2 => constants.%self.patt.7cd
// CHECK:STDOUT:   %.loc6_20.1 => constants.%.cbf
// CHECK:STDOUT:   %return.param_patt.loc6_20.2 => constants.%return.param_patt.f0c
// CHECK:STDOUT:   %return.patt.loc6_17.2 => constants.%return.patt.a6d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.112) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.112
// CHECK:STDOUT:   %I.WithSelf.Doit.type => constants.%I.WithSelf.Doit.type.2b1
// CHECK:STDOUT:   %I.WithSelf.Doit => constants.%I.WithSelf.Doit.090
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.Doit(constants.%I.facet.112) {
// CHECK:STDOUT:   %Self => constants.%I.facet.112
// CHECK:STDOUT:   %Self.as_type.loc6_11.1 => constants.%B
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e39
// CHECK:STDOUT:   %self.param_patt.loc6_11.2 => constants.%self.param_patt.f1f
// CHECK:STDOUT:   %self.patt.loc6_11.2 => constants.%self.patt.4c3
// CHECK:STDOUT:   %.loc6_20.1 => constants.%.d83
// CHECK:STDOUT:   %return.param_patt.loc6_20.2 => constants.%return.param_patt.934
// CHECK:STDOUT:   %return.patt.loc6_17.2 => constants.%return.patt.911
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.185) {
// CHECK:STDOUT:   %T.patt.loc24_7.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc24_7.1 => constants.%T.185
// CHECK:STDOUT:   %T.as_type.loc24_15.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2a6a03.2
// CHECK:STDOUT:   %t.param_patt.loc24_13.2 => constants.%t.param_patt.c12
// CHECK:STDOUT:   %t.patt.loc24_13.2 => constants.%t.patt.678
// CHECK:STDOUT:   %.loc24_21.2 => constants.%.b122e5.2
// CHECK:STDOUT:   %return.param_patt.loc24_21.2 => constants.%return.param_patt.4cc57d.2
// CHECK:STDOUT:   %return.patt.loc24_18.2 => constants.%return.patt.25cfd8.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%T.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%T.185
// CHECK:STDOUT:   %I.WithSelf.Doit.type => constants.%I.WithSelf.Doit.type.1825eb.2
// CHECK:STDOUT:   %I.WithSelf.Doit => constants.%I.WithSelf.Doit.82b6e3.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.Doit(constants.%T.185) {
// CHECK:STDOUT:   %Self => constants.%T.185
// CHECK:STDOUT:   %Self.as_type.loc6_11.1 => constants.%T.as_type.501
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2a6a03.2
// CHECK:STDOUT:   %self.param_patt.loc6_11.2 => constants.%self.param_patt.1f3d56.2
// CHECK:STDOUT:   %self.patt.loc6_11.2 => constants.%self.patt.2c9165.2
// CHECK:STDOUT:   %.loc6_20.1 => constants.%.b122e5.2
// CHECK:STDOUT:   %return.param_patt.loc6_20.2 => constants.%return.param_patt.4cc57d.2
// CHECK:STDOUT:   %return.patt.loc6_17.2 => constants.%return.patt.25cfd8.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%I.facet.3be) {
// CHECK:STDOUT:   %T.patt.loc24_7.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc24_7.1 => constants.%I.facet.3be
// CHECK:STDOUT:   %T.as_type.loc24_15.1 => constants.%A
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9ef
// CHECK:STDOUT:   %t.param_patt.loc24_13.2 => constants.%t.param_patt.169
// CHECK:STDOUT:   %t.patt.loc24_13.2 => constants.%t.patt.490
// CHECK:STDOUT:   %.loc24_21.2 => constants.%.cbf
// CHECK:STDOUT:   %return.param_patt.loc24_21.2 => constants.%return.param_patt.f0c
// CHECK:STDOUT:   %return.patt.loc24_18.2 => constants.%return.patt.a6d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT:   %I.WithSelf.Doit.type => constants.%I.WithSelf.Doit.type.eb2
// CHECK:STDOUT:   %.loc25 => constants.%.4a3
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.8d2
// CHECK:STDOUT:   %impl.elem0.loc25_11.2 => constants.%A.as.I.impl.Doit
// CHECK:STDOUT:   %specific_impl_fn.loc25_11.2 => constants.%A.as.I.impl.Doit
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%I.facet.112) {
// CHECK:STDOUT:   %T.patt.loc24_7.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc24_7.1 => constants.%I.facet.112
// CHECK:STDOUT:   %T.as_type.loc24_15.1 => constants.%B
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e39
// CHECK:STDOUT:   %t.param_patt.loc24_13.2 => constants.%t.param_patt.267
// CHECK:STDOUT:   %t.patt.loc24_13.2 => constants.%t.patt.614
// CHECK:STDOUT:   %.loc24_21.2 => constants.%.d83
// CHECK:STDOUT:   %return.param_patt.loc24_21.2 => constants.%return.param_patt.934
// CHECK:STDOUT:   %return.patt.loc24_18.2 => constants.%return.patt.911
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT:   %I.WithSelf.Doit.type => constants.%I.WithSelf.Doit.type.2b1
// CHECK:STDOUT:   %.loc25 => constants.%.d77
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.fed
// CHECK:STDOUT:   %impl.elem0.loc25_11.2 => constants.%B.as.I.impl.Doit
// CHECK:STDOUT:   %specific_impl_fn.loc25_11.2 => constants.%B.as.I.impl.Doit
// CHECK:STDOUT: }
// CHECK:STDOUT:
