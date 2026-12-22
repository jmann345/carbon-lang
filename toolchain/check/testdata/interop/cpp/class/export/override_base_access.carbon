// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_base_access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_base_access.carbon

// --- override_through_private_base.carbon
library "[[@TEST_NAME]]";
import Cpp;

// C++ lets a class override a virtual function of a private base, so this is
// valid. The C++ thunk for `f` converts `*this` to `X&` without the access
// check, as an override's own this-adjustment is not access checked in C++.
inline Cpp '''
struct X {
  virtual void f();
};
struct Y : private X {};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

// --- override_through_protected_base.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct X {
  virtual void f();
};
struct Y : protected X {};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

// --- fail_override_through_ambiguous_base.carbon
library "[[@TEST_NAME]]";
import Cpp;

// `Y` has two `X` subobjects, so `Z` to `X` is ambiguous. `Y` also has a
// virtual base, which makes it final in Carbon; the export must still not
// crash after that error.
inline Cpp '''
struct X {
  virtual void f();
};
struct P : X {};
struct V : X {};
struct Y : P, virtual V {};
''';

base class Z {
  // CHECK:STDERR:        ╭─┤ fail_override_through_ambiguous_base.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.Y;
  // CHECK:STDERR:        ·                ┳━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.Y`; base type must be
  // CHECK:STDERR:        ·                   ┃        an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.Y;
  // CHECK:STDERR:        ╭─┤ fail_override_through_ambiguous_base.carbon:[[@LINE+11]]:30
  // CHECK:STDERR: ->     │   override fn f(unused self) {}
  // CHECK:STDERR:        ·                              ┳
  // CHECK:STDERR:        ·                              ┗━━┫ error: ambiguous conversion from derived class
  // CHECK:STDERR:        ·                                 ┃        'Carbon::Main::Z' to base class 'X':
  // CHECK:STDERR:        ·                                 ┃        class Carbon::Main::Z -> struct Y -> P
  // CHECK:STDERR:        ·                                 ┃        -> X     class Carbon::Main::Z ->
  // CHECK:STDERR:        ·                                 ┃        struct Y -> V -> X
  // CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn f(unused self) {}
}
