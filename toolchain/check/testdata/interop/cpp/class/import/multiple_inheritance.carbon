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
  // CHECK:STDERR:        ╭─┤ fail_ambiguous_base.carbon:[[@LINE+25]]:3
  // CHECK:STDERR: ->     │   return p;
  // CHECK:STDERR:        ·   ━━━┳━━━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot implicitly convert expression of type `E*` to `Cpp.A*`
  // CHECK:STDERR:        ·      │  ┃        [ConversionFailure]
  // CHECK:STDERR:        ·      ╰────┤ type `Cpp.E*` does not implement interface `Core.ImplicitAs(Cpp.A*)`
  // CHECK:STDERR:        ·           │ [MissingImplInMemberAccessInContext]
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
