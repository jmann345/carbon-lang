// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/inherited_constructor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/inherited_constructor.carbon

// --- inherited.h

struct Id {
  Id(int value, int more = 8);
  int value;
};

struct UserId : Id {
  using Id::Id;
};

struct Account : UserId {
  using UserId::UserId;
  int extra = 4;
};

void TakeAccount(const Account& a);

// --- explicit_call.carbon

library "[[@TEST_NAME]]";

import Cpp library "inherited.h";

fn F() {
  //@dump-sem-ir-begin
  var unused a: Cpp.Account = Cpp.Account.Account(1);
  //@dump-sem-ir-end
}

// --- convert.carbon

library "[[@TEST_NAME]]";

import Cpp library "inherited.h";

fn F() {
  //@dump-sem-ir-begin
  var unused a: Cpp.Account = (1, 2);
  Cpp.TakeAccount(3);
  //@dump-sem-ir-end
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
struct Id {
  Id(int);
};
struct NoDefault {
  NoDefault(int);
};
struct Account : Id {
  using Id::Id;
  NoDefault extra;
};
''';

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+14]]:3
  // CHECK:STDERR:        │   NoDefault extra;
  // CHECK:STDERR:        ·             ┬
  // CHECK:STDERR:        ·             ╰──┤ constructor inherited by 'Account' is implicitly deleted
  // CHECK:STDERR:        ·                │ because field 'extra' has no default constructor
  // CHECK:STDERR:        ·                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Account.Account(1);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: constructor inherited by 'Account' from base class 'Id' is
  // CHECK:STDERR:        ·      ┃        implicitly deleted
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Account.Account(1);
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+15]]:31
  // CHECK:STDERR:        │   NoDefault extra;
  // CHECK:STDERR:        ·             ┬
  // CHECK:STDERR:        ·             ╰──┤ constructor inherited by 'Account' is implicitly deleted
  // CHECK:STDERR:        ·                │ because field 'extra' has no default constructor
  // CHECK:STDERR:        ·                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused a: Cpp.Account = 1;
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        ·                               ┗━━┫ error: constructor inherited by 'Account'
  // CHECK:STDERR:        ·                                  ┃        from base class 'Id' is implicitly
  // CHECK:STDERR:        ·                                  ┃        deleted
  // CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused a: Cpp.Account = 1;
}

// --- fail_unavailable.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
struct Id {
  __attribute__((unavailable("Too old"))) Id(int);
};
struct Account : Id {
  using Id::Id;
};
''';

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_unavailable.carbon:[[@LINE+13]]:31
  // CHECK:STDERR:        │   __attribute__((unavailable("Too old"))) Id(int);
  // CHECK:STDERR:        ·                                           ┬
  // CHECK:STDERR:        ·                                           ╰──┤ 'Id' has been explicitly marked
  // CHECK:STDERR:        ·                                              │ unavailable here
  // CHECK:STDERR:        ·                                              │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused a: Cpp.Account = 1;
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        ·                               ┗━━┫ error: 'Id' is unavailable: Too old
  // CHECK:STDERR:        ·                                  ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused a: Cpp.Account = 1;
}

// --- todo_fail_unavailable_call.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
struct Id {
  __attribute__((unavailable("Too old"))) Id(int);
};
struct Account : Id {
  using Id::Id;
};
''';

fn F() {
  // TODO: No call by name asks whether the C++ function can be used. These
  // should be errors.
  Cpp.Id.Id(1);
  Cpp.Account.Account(1);
}

// --- friends.carbon

library "[[@TEST_NAME]]";

import Cpp;

class FriendOfBase;
class FriendOfDerived;

inline Cpp '''
class Base {
  friend class Carbon::FriendOfBase;
  Base(bool);
protected:
  Base(int);
};
class Derived : public Base {
  friend class Carbon::FriendOfDerived;
public:
  using Base::Base;
  Derived();
};
''';

class FriendOfBase {
  fn F() {
    Cpp.Derived.Derived(true);
    Cpp.Derived.Derived(1);
    let unused a: Cpp.Derived = true;
    let unused b: Cpp.Derived = 1;
  }
}

class FriendOfDerived {
  fn F() {
    Cpp.Derived.Derived(1);
    let unused a: Cpp.Derived = 1;
  }
}

class Extends {
  extend base: Cpp.Derived;
  fn F() -> Self {
    return {.base = Cpp.Derived.Derived(1)};
  }
}

// --- fail_access.carbon

library "[[@TEST_NAME]]";

import Cpp;

class FriendOfDerived;

inline Cpp '''
class Base {
  Base(bool);
protected:
  Base(int);
};
class Derived : public Base {
  friend class Carbon::FriendOfDerived;
public:
  using Base::Base;
  Derived();
};
''';

class FriendOfDerived {
  fn F() {
    // The friend of `Derived` is no friend of `Base`.
    // CHECK:STDERR:        ╭─┤ fail_access.carbon:[[@LINE+11]]:5
    // CHECK:STDERR:        │   using Base::Base;
    // CHECK:STDERR:        ·               ┬
    // CHECK:STDERR:        ·               ╰──┤ declared here [ClassMemberDeclaration]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     Cpp.Derived.Derived(true);
    // CHECK:STDERR:        ·     ━━━━┳━━━━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·         ┗━━┫ error: cannot access private member `Derived` of type `Cpp.Derived`
    // CHECK:STDERR:        ·            ┃        [ClassInvalidMemberAccess]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    Cpp.Derived.Derived(true);
    // CHECK:STDERR:        ╭─┤ fail_access.carbon:[[@LINE+12]]:33
    // CHECK:STDERR:        │   using Base::Base;
    // CHECK:STDERR:        ·               ┬
    // CHECK:STDERR:        ·               ╰──┤ declared here [ClassMemberDeclaration]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     let unused a: Cpp.Derived = true;
    // CHECK:STDERR:        ·                                 ┳━━━
    // CHECK:STDERR:        ·                                 ┗━━┫ error: cannot access private member
    // CHECK:STDERR:        ·                                    ┃        `Derived` of type `Cpp.Derived`
    // CHECK:STDERR:        ·                                    ┃        [ClassInvalidMemberAccess]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    let unused a: Cpp.Derived = true;
  }
}

class Extends {
  extend base: Cpp.Derived;
  fn F() {
    // CHECK:STDERR:        ╭─┤ fail_access.carbon:[[@LINE+11]]:5
    // CHECK:STDERR:        │   using Base::Base;
    // CHECK:STDERR:        ·               ┬
    // CHECK:STDERR:        ·               ╰──┤ declared here [ClassMemberDeclaration]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     Cpp.Derived.Derived(true);
    // CHECK:STDERR:        ·     ━━━━┳━━━━━━━━━━━━━━━━━━━━
    // CHECK:STDERR:        ·         ┗━━┫ error: cannot access private member `Derived` of type `Cpp.Derived`
    // CHECK:STDERR:        ·            ┃        [ClassInvalidMemberAccess]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    Cpp.Derived.Derived(true);
  }
}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_access.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   using Base::Base;
  // CHECK:STDERR:        ·               ┬
  // CHECK:STDERR:        ·               ╰──┤ declared here [ClassMemberDeclaration]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Derived.Derived(1);
  // CHECK:STDERR:        ·   ━━━━┳━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot access protected member `Derived` of type `Cpp.Derived`
  // CHECK:STDERR:        ·          ┃        [ClassInvalidMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Derived.Derived(1);
  // CHECK:STDERR:        ╭─┤ fail_access.carbon:[[@LINE+12]]:31
  // CHECK:STDERR:        │   using Base::Base;
  // CHECK:STDERR:        ·               ┬
  // CHECK:STDERR:        ·               ╰──┤ declared here [ClassMemberDeclaration]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   let unused a: Cpp.Derived = 1;
  // CHECK:STDERR:        ·                               ┳
  // CHECK:STDERR:        ·                               ┗━━┫ error: cannot access protected member
  // CHECK:STDERR:        ·                                  ┃        `Derived` of type `Cpp.Derived`
  // CHECK:STDERR:        ·                                  ┃        [ClassInvalidMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let unused a: Cpp.Derived = 1;
}

// CHECK:STDOUT: --- explicit_call.carbon = $explicit_call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Account: type = class_type @Account [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.dfa: type = pattern_type %Account [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.dfa = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.dfa = var_pattern %a.patt [concrete]
// CHECK:STDOUT:   %Account.Account.cpp_overload_set.type: type = cpp_overload_set_type @Account.Account.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Account.Account.cpp_overload_set.value: %Account.Account.cpp_overload_set.type = cpp_overload_set_value @Account.Account.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ptr.ee9: type = ptr_type %Account [concrete]
// CHECK:STDOUT:   %Id__carbon_thunk.type: type = fn_type @Id__carbon_thunk [concrete]
// CHECK:STDOUT:   %Id__carbon_thunk: %Id__carbon_thunk.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Account = %Account.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Account.decl: type = class_decl @Account [concrete = constants.%Account] {} {}
// CHECK:STDOUT:   %Account.Account.cpp_overload_set.value: %Account.Account.cpp_overload_set.type = cpp_overload_set_value @Account.Account.cpp_overload_set [concrete = constants.%Account.Account.cpp_overload_set.value]
// CHECK:STDOUT:   %Id__carbon_thunk.decl: %Id__carbon_thunk.type = fn_decl @Id__carbon_thunk [concrete = constants.%Id__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %Account = var_storage %a.var_patt
// CHECK:STDOUT:   %Cpp.ref.loc8_31: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Account.ref.loc8_34: type = name_ref Account, imports.%Account.decl [concrete = constants.%Account]
// CHECK:STDOUT:   %Account.ref.loc8_42: %Account.Account.cpp_overload_set.type = name_ref Account, imports.%Account.Account.cpp_overload_set.value [concrete = constants.%Account.Account.cpp_overload_set.value]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc8_3: ref %Account = splice_block %a.var {}
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_51.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_51.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc8_51.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_51.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_51.2: %i32 = converted %int_1, %.loc8_51.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %addr: %ptr.ee9 = addr_of %.loc8_3
// CHECK:STDOUT:   %Id__carbon_thunk.call: init %empty_tuple.type = call imports.%Id__carbon_thunk.decl(%.loc8_51.2, %addr)
// CHECK:STDOUT:   %.loc8_52: init %Account to %.loc8_3 = mark_in_place_init %Id__carbon_thunk.call
// CHECK:STDOUT:   assign %a.var, %.loc8_52
// CHECK:STDOUT:   %.loc8_20: type = splice_block %Account.ref.loc8_20 [concrete = constants.%Account] {
// CHECK:STDOUT:     %Cpp.ref.loc8_17: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Account.ref.loc8_20: type = name_ref Account, imports.%Account.decl [concrete = constants.%Account]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: ref %Account = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.dfa = ref_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.dfa = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8(%self.param: ref %Account) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- convert.carbon = $convert
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Account: type = class_type @Account [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.dfa: type = pattern_type %Account [concrete]
// CHECK:STDOUT:   %a.patt.cf6: %pattern_type.dfa = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.dfa = var_pattern %a.patt.cf6 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.f94: type = tuple_type (Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type.f94 = tuple_value (%int_1.5b8, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %ptr.ee9: type = ptr_type %Account [concrete]
// CHECK:STDOUT:   %Id__carbon_thunk.type.8d38c7.1: type = fn_type @Id__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %Id__carbon_thunk.ce58d0.1: %Id__carbon_thunk.type.8d38c7.1 = struct_value () [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %TakeAccount.cpp_overload_set.type: type = cpp_overload_set_type @TakeAccount.cpp_overload_set [concrete]
// CHECK:STDOUT:   %TakeAccount.cpp_overload_set.value: %TakeAccount.cpp_overload_set.type = cpp_overload_set_value @TakeAccount.cpp_overload_set [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %const.204: type = const_type %Account [concrete]
// CHECK:STDOUT:   %ptr.425: type = ptr_type %const.204 [concrete]
// CHECK:STDOUT:   %TakeAccount__carbon_thunk.type: type = fn_type @TakeAccount__carbon_thunk [concrete]
// CHECK:STDOUT:   %TakeAccount__carbon_thunk: %TakeAccount__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Id__carbon_thunk.type.8d38c7.2: type = fn_type @Id__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %Id__carbon_thunk.ce58d0.2: %Id__carbon_thunk.type.8d38c7.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Account = %Account.decl
// CHECK:STDOUT:     .TakeAccount = %TakeAccount.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Account.decl: type = class_decl @Account [concrete = constants.%Account] {} {}
// CHECK:STDOUT:   %Id__carbon_thunk.decl.d5ba89.1: %Id__carbon_thunk.type.8d38c7.1 = fn_decl @Id__carbon_thunk.1 [concrete = constants.%Id__carbon_thunk.ce58d0.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %TakeAccount.cpp_overload_set.value: %TakeAccount.cpp_overload_set.type = cpp_overload_set_value @TakeAccount.cpp_overload_set [concrete = constants.%TakeAccount.cpp_overload_set.value]
// CHECK:STDOUT:   %TakeAccount__carbon_thunk.decl: %TakeAccount__carbon_thunk.type = fn_decl @TakeAccount__carbon_thunk [concrete = constants.%TakeAccount__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Id__carbon_thunk.decl.d5ba89.2: %Id__carbon_thunk.type.8d38c7.2 = fn_decl @Id__carbon_thunk.2 [concrete = constants.%Id__carbon_thunk.ce58d0.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %Account = var_storage %a.var_patt
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc8_36: %tuple.type.f94 = tuple_literal (%int_1, %int_2) [concrete = constants.%tuple]
// CHECK:STDOUT:   %.loc8_3.1: ref %Account = splice_block %a.var {}
// CHECK:STDOUT:   %impl.elem0.loc8_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_32.1: <bound method> = bound_method %int_1, %impl.elem0.loc8_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc8_32: <specific function> = specific_function %impl.elem0.loc8_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_32.2: <bound method> = bound_method %int_1, %specific_fn.loc8_32 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_32: init %i32 = call %bound_method.loc8_32.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_32.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_32 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc8_32.2: %i32 = converted %int_1, %.loc8_32.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc8_35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_35.1: <bound method> = bound_method %int_2, %impl.elem0.loc8_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc8_35: <specific function> = specific_function %impl.elem0.loc8_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_35.2: <bound method> = bound_method %int_2, %specific_fn.loc8_35 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_35: init %i32 = call %bound_method.loc8_35.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc8_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc8_35 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc8_35.2: %i32 = converted %int_2, %.loc8_35.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %addr.loc8: %ptr.ee9 = addr_of %.loc8_3.1
// CHECK:STDOUT:   %Id__carbon_thunk.call.loc8: init %empty_tuple.type = call imports.%Id__carbon_thunk.decl.d5ba89.1(%.loc8_32.2, %.loc8_35.2, %addr.loc8)
// CHECK:STDOUT:   %.loc8_3.2: init %Account to %.loc8_3.1 = mark_in_place_init %Id__carbon_thunk.call.loc8
// CHECK:STDOUT:   %.loc8_3.3: init %Account = converted %.loc8_36, %.loc8_3.2
// CHECK:STDOUT:   assign %a.var, %.loc8_3.3
// CHECK:STDOUT:   %.loc8_20: type = splice_block %Account.ref [concrete = constants.%Account] {
// CHECK:STDOUT:     %Cpp.ref.loc8: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Account.ref: type = name_ref Account, imports.%Account.decl [concrete = constants.%Account]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: ref %Account = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.dfa = ref_binding_pattern a [concrete = constants.%a.patt.cf6]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.dfa = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref.loc9: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %TakeAccount.ref: %TakeAccount.cpp_overload_set.type = name_ref TakeAccount, imports.%TakeAccount.cpp_overload_set.value [concrete = constants.%TakeAccount.cpp_overload_set.value]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %.loc9_19.1: ref %Account = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc9: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_19.1: <bound method> = bound_method %int_3, %impl.elem0.loc9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:   %specific_fn.loc9: <specific function> = specific_function %impl.elem0.loc9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_19.2: <bound method> = bound_method %int_3, %specific_fn.loc9 [concrete = constants.%bound_method.09c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9: init %i32 = call %bound_method.loc9_19.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc9_19.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc9 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc9_19.3: %i32 = converted %int_3, %.loc9_19.2 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %addr.loc9_19: %ptr.ee9 = addr_of %.loc9_19.1
// CHECK:STDOUT:   %Id__carbon_thunk.call.loc9: init %empty_tuple.type = call imports.%Id__carbon_thunk.decl.d5ba89.2(%.loc9_19.3, %addr.loc9_19)
// CHECK:STDOUT:   %.loc9_19.4: init %Account to %.loc9_19.1 = mark_in_place_init %Id__carbon_thunk.call.loc9
// CHECK:STDOUT:   %.loc9_19.5: init %Account = converted %int_3, %.loc9_19.4
// CHECK:STDOUT:   %.loc9_19.6: ref %Account = temporary %.loc9_19.1, %.loc9_19.5
// CHECK:STDOUT:   %.loc9_19.7: %Account = acquire_value %.loc9_19.6
// CHECK:STDOUT:   %.loc9_19.8: ref %Account = value_as_ref %.loc9_19.7
// CHECK:STDOUT:   %addr.loc9_20: %ptr.ee9 = addr_of %.loc9_19.8
// CHECK:STDOUT:   %.loc9_20.1: %ptr.425 = as_compatible %addr.loc9_20
// CHECK:STDOUT:   %.loc9_20.2: %ptr.425 = converted %addr.loc9_20, %.loc9_20.1
// CHECK:STDOUT:   %TakeAccount__carbon_thunk.call: init %empty_tuple.type = call imports.%TakeAccount__carbon_thunk.decl(%.loc9_20.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc9(%self.param: ref %Account) = "no_op";
// CHECK:STDOUT:
