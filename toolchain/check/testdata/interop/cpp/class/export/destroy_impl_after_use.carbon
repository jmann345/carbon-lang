// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/destroy_impl_after_use.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/destroy_impl_after_use.carbon

// Once C++ has the complete class, it relies on what the class has to destroy: a
// class that needs no destruction has no destructor in C++. An `impl` of
// `Core.DestroyImpl` that is declared after that is an error, as it is after a
// use in Carbon.

// --- fail_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

class C { var n: i32; }

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+19]]:23
// CHECK:STDERR: ->     │ int Take(Carbon::C c) { return c.n; }
// CHECK:STDERR:        ·                       ┳
// CHECK:STDERR:        ·                       ┗━━┫ error: found `impl` that would change the result of
// CHECK:STDERR:        ·                          ┃        an earlier use of `C as DestroyImpl`
// CHECK:STDERR:        ·                          ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl C as Core.DestroyImpl { fn Op(ref self); }
// CHECK:STDERR:        · ──────────────┬─────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
// CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Take(Carbon::C c) { return c.n; }
''';

impl C as Core.DestroyImpl { fn Op(ref self); }

// --- fail_field.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Inner { var n: i32; }
class Adapter { adapt Inner; }
class Outer { var adapter: Adapter; }

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_field.carbon:[[@LINE+20]]:31
// CHECK:STDERR: ->     │ int Take(Carbon::Outer outer) { return 0; }
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: found `impl` that would change the
// CHECK:STDERR:        ·                                  ┃        result of an earlier use of
// CHECK:STDERR:        ·                                  ┃        `Inner as DestroyImpl`
// CHECK:STDERR:        ·                                  ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl Inner as Core.DestroyImpl { fn Op(ref self); }
// CHECK:STDERR:        · ──────────────┬─────────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
// CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Take(Carbon::Outer outer) { return 0; }
''';

impl Inner as Core.DestroyImpl { fn Op(ref self); }

// --- fail_generic_field.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Generic(T: type) { var t: T; }
class Outer { var member: Generic(i32); }

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_generic_field.carbon:[[@LINE+20]]:31
// CHECK:STDERR: ->     │ int Take(Carbon::Outer outer) { return outer.member.t; }
// CHECK:STDERR:        ·                               ┳
// CHECK:STDERR:        ·                               ┗━━┫ error: found `impl` that would change the
// CHECK:STDERR:        ·                                  ┃        result of an earlier use of
// CHECK:STDERR:        ·                                  ┃        `Generic(i32) as DestroyImpl`
// CHECK:STDERR:        ·                                  ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl forall [T: type] Generic(T) as Core.DestroyImpl { fn Op(ref self); }
// CHECK:STDERR:        · ──────────────┬───────────────────────────────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
// CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
int Take(Carbon::Outer outer) { return outer.member.t; }
''';

impl forall [T: type] Generic(T) as Core.DestroyImpl { fn Op(ref self); }

// --- in_class_body.carbon

library "[[@TEST_NAME]]";

import Cpp;

class C {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}

inline Cpp '''
int Take(Carbon::C c) { return c.n; }
static_assert(!__is_trivially_copyable(Carbon::C));
''';

// --- before_use.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template <typename T> int Take(T t) { return t.n; }
''';

class C { var n: i32; }
class Other { var n: i32; }

// None of this needs the complete class `C`.
inline Cpp '''
int TakeOther(Carbon::Other other) { return Take(other); }
int TakePointer(Carbon::C* c);
Carbon::C Return();
''';

impl C as Core.DestroyImpl { fn Op(ref self); }

inline Cpp '''
int TakeC(Carbon::C c) { return Take(c); }
static_assert(!__is_trivially_copyable(Carbon::C));
''';

// --- fail_call_from_carbon.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template <typename T> int Take(T t) { return t.n; }
''';

// CHECK:STDERR:        ╭─┤ fail_call_from_carbon.carbon:[[@LINE+19]]:1
// CHECK:STDERR: ->     │ class C { var n: i32; }
// CHECK:STDERR:        · ┳━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: found `impl` that would change the result of an earlier use of
// CHECK:STDERR:        ·    ┃        `C as DestroyImpl`
// CHECK:STDERR:        ·    ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ impl C as Core.DestroyImpl { fn Op(ref self); }
// CHECK:STDERR:        · ──────────────┬─────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
// CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class C { var n: i32; }
fn Make() -> C;
fn Call() -> i32 { return Cpp.Take(Make()); }

impl C as Core.DestroyImpl { fn Op(ref self); }
