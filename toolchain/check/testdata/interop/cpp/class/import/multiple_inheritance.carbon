// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/multiple_inheritance.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/multiple_inheritance.carbon

// --- multiple_bases.h

struct A { int a; };
struct B {
  int b;
  int GetB() const;
};

// `A` and `B` are both non-empty, so `C` has no preferred base.
struct C : A, B {};

// `D`'s preferred base is `C`, whose base `B` is not preferred.
struct D : C {};

// --- second_base_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "multiple_bases.h";

fn ReadB(c: Cpp.C) -> i32 {
  return c.b;
}

fn CallGetB(c: Cpp.C) -> i32 {
  return c.GetB();
}

// --- two_steps.carbon

library "[[@TEST_NAME]]";

import Cpp library "multiple_bases.h";

fn ConvertDToB(p: Cpp.D*) -> Cpp.B* {
  return p;
}

fn ConvertDToA(p: Cpp.D*) -> Cpp.A* {
  return p;
}

fn ReadDB(d: Cpp.D) -> i32 {
  return d.b;
}

// --- carbon_class_extends_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp library "multiple_bases.h";

// The first step follows the Carbon base, and the second is `C`'s second base.
base class E {
  extend base: Cpp.C;
}

fn ConvertEToB(p: E*) -> Cpp.B* {
  return p;
}

fn ReadEB(e: E) -> i32 {
  return e.b;
}

// --- ambiguous_base.h

struct A { int a; };
struct P : A { virtual void f(); };
struct B : A {};

// `E` has two `A` subobjects, one in `P` and one in `B`. `P` is the preferred
// base, since it is polymorphic.
struct E : P, B {};

// --- fail_ambiguous_base.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous_base.h";

fn ConvertEToA(p: Cpp.E*) -> Cpp.A* {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_base.carbon:[[@LINE+23]]:3
  // CHECK:STDERR: ->     │   return p;
  // CHECK:STDERR:        ·   ━┳━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot implicitly convert expression of type `Cpp.E*` to `Cpp.A*`
  // CHECK:STDERR:        ·       ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR: ->     ╭─┤ <no location>
  // CHECK:STDERR:        · ┗━━┫ error: non-static member 'a' found in multiple base-class subobjects of
  // CHECK:STDERR:        ·    ┃        type 'A':     struct E -> P -> A     struct E -> B -> A
  // CHECK:STDERR:        ·    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./ambiguous_base.h:2:16
  // CHECK:STDERR:        │ struct A { int a; };
  // CHECK:STDERR:        ·                ┬
  // CHECK:STDERR:        ·                ╰──┤ member found by ambiguous name lookup [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_ambiguous_base.carbon
  // CHECK:STDERR:        │   return e.a;
  // CHECK:STDERR:        ·          ─┬─
  // CHECK:STDERR:        ·           ╰──┤ in `Cpp` name lookup for `a` [InCppNameLookup]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return p;
}

fn ReadEA(e: Cpp.E) -> i32 {
  return e.a;
}

// --- unambiguous_bases_of_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp library "ambiguous_base.h";

fn ConvertEToP(p: Cpp.E*) -> Cpp.P* {
  return p;
}

fn ConvertEToB(p: Cpp.E*) -> Cpp.B* {
  return p;
}

// --- private_base.h

struct A { int a; };
struct B { int b; };
struct C : private A, B {};

// --- todo_fail_private_base.carbon

library "[[@TEST_NAME]]";

import Cpp library "private_base.h";

// TODO: C++ rejects this conversion outside `C`, because `A` is a private
// base. Access is not checked yet.
fn ConvertCToA(p: Cpp.C*) -> Cpp.A* {
  return p;
}

fn ConvertCToB(p: Cpp.C*) -> Cpp.B* {
  return p;
}

// --- cpp_extends_carbon_extends_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X { int x; };
''';

base class W {
  extend base: Cpp.X;
}

inline Cpp '''
struct D : Carbon::W {};
''';

fn ConvertDToW(p: Cpp.D*) -> W* {
  return p;
}

fn ConvertDToX(p: Cpp.D*) -> Cpp.X* {
  return p;
}

fn ReadDX(d: Cpp.D) -> i32 {
  return d.x;
}

// --- polymorphic_bases.h

struct A { virtual void f(); };
struct B { virtual void g(); };
struct C : A, B {};

// --- complete_partial.carbon

library "[[@TEST_NAME]]";

import Cpp library "polymorphic_bases.h";

fn MakePartial() -> partial Cpp.C { return Cpp.C.C(); }

// The constructor has set both vtable pointers, so nothing is stored.
fn Complete() {
  //@dump-sem-ir-begin
  var unused c: Cpp.C = MakePartial();
  //@dump-sem-ir-end
}

// --- fail_todo_init_derived.carbon

library "[[@TEST_NAME]]";

import Cpp library "polymorphic_bases.h";

base class D {
  extend base: Cpp.C;
}

fn Literal() {
  // CHECK:STDERR:        ╭─┤ fail_todo_init_derived.carbon:[[@LINE+9]]:21
  // CHECK:STDERR: ->     │   var unused d: D = {.base = Cpp.C.C()};
  // CHECK:STDERR:        ·                     ━━━━━━━━━┳━━━━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `initializing an object of a class that extends a C++ class with several polymorphic base classes or a virtual one`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused d: D = {.base = Cpp.C.C()};
}

fn MakePartial() -> partial D { return {.base = Cpp.C.C()}; }

fn Complete() {
  // CHECK:STDERR:        ╭─┤ fail_todo_init_derived.carbon:[[@LINE+9]]:21
  // CHECK:STDERR: ->     │   var unused d: D = MakePartial();
  // CHECK:STDERR:        ·                     ━━━━━━┳━━━━━━
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO:
  // CHECK:STDERR:        · ┃        `initializing an object of a class that extends a C++ class with several polymorphic base classes or a virtual one`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused d: D = MakePartial();
}

// CHECK:STDOUT: --- complete_partial.carbon = $complete_partial
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.292: type = partial_type %C [concrete]
// CHECK:STDOUT:   %MakePartial.type: type = fn_type @MakePartial [concrete]
// CHECK:STDOUT:   %MakePartial: %MakePartial.type = struct_value () [concrete]
// CHECK:STDOUT:   %A.f.type: type = fn_type @A.f [concrete]
// CHECK:STDOUT:   %A.f: %A.f.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.454: type = ptr_type <vtable> [concrete]
// CHECK:STDOUT:   %B.g.type: type = fn_type @B.g [concrete]
// CHECK:STDOUT:   %B.g: %B.g.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.bbc = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt: %pattern_type.bbc = var_pattern %c.patt [concrete]
// CHECK:STDOUT:   %C.vtable_ptr: ref %ptr.454 = vtable_ptr @C.vtable [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %A.f.decl: %A.f.type = fn_decl @A.f [concrete = constants.%A.f] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %B.g.decl: %B.g.type = fn_decl @B.g [concrete = constants.%B.g] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @C.vtable {
// CHECK:STDOUT:   imports.%A.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @B.vtable {
// CHECK:STDOUT:   imports.%B.g.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: vtable @A.vtable {
// CHECK:STDOUT:   imports.%A.f.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Complete() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.var: ref %C = var_storage %c.var_patt
// CHECK:STDOUT:   %MakePartial.ref: %MakePartial.type = name_ref MakePartial, file.%MakePartial.decl [concrete = constants.%MakePartial]
// CHECK:STDOUT:   %.loc11_3.1: ref %C = splice_block %c.var {}
// CHECK:STDOUT:   %MakePartial.call: init %.292 to %.loc11_3.1 = call %MakePartial.ref()
// CHECK:STDOUT:   %C.vtable_ptr: ref %ptr.454 = vtable_ptr @C.vtable [concrete = constants.%C.vtable_ptr]
// CHECK:STDOUT:   %.loc11_3.2: init %C = as_compatible %MakePartial.call
// CHECK:STDOUT:   %.loc11_3.3: init %C = converted %MakePartial.call, %.loc11_3.2
// CHECK:STDOUT:   assign %c.var, %.loc11_3.3
// CHECK:STDOUT:   %.loc11_20: type = splice_block %C.ref [concrete = constants.%C] {
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %C.ref: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c: ref %C = wrapper_binding c, %c.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.bbc = ref_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:     %c.var_patt: %pattern_type.bbc = var_pattern %c.patt [concrete = constants.%c.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc11(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
