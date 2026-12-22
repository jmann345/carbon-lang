// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_base_access_paths.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_base_access_paths.carbon

// --- override_private_base_through_carbon_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct X {
  virtual void f();
};
struct Y : private X {};
''';

base class W {
  extend base: Cpp.Y;
}

class Z {
  extend base: W;
  override fn f(unused self) {}
}

// --- override_private_base_ref_self_returns_value.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct X {
  virtual int g();
};
struct Y : private X {};
''';

base class Z {
  extend base: Cpp.Y;
  override fn g(unused ref self) -> i32 { return 1; }
}

// --- override_private_base_const_returns_value.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct X {
  virtual int h() const;
};
struct Y : private X {};
''';

base class Z {
  extend base: Cpp.Y;
  override fn h(unused self) -> i32 { return 2; }
}

// --- fail_override_ambiguous_base_returns_value.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct X {
  virtual int g();
};
struct P : X {};
struct V : X {};
struct Y : P, virtual V {};
''';

base class Z {
  // CHECK:STDERR:        ╭─┤ fail_override_ambiguous_base_returns_value.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.Y;
  // CHECK:STDERR:        ·                ┳━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.Y`; base type must be
  // CHECK:STDERR:        ·                   ┃        an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.Y;
  // CHECK:STDERR:        ╭─┤ fail_override_ambiguous_base_returns_value.carbon:[[@LINE+14]]:41
  // CHECK:STDERR: ->     │   override fn g(unused ref self) -> i32 { return 1; }
  // CHECK:STDERR:        ·                                         ┳
  // CHECK:STDERR:        ·                                         ┗━━┫ error: ambiguous conversion from
  // CHECK:STDERR:        ·                                            ┃        derived class
  // CHECK:STDERR:        ·                                            ┃        'Carbon::Main::Z' to base
  // CHECK:STDERR:        ·                                            ┃        class 'X':     class
  // CHECK:STDERR:        ·                                            ┃        Carbon::Main::Z -> struct Y
  // CHECK:STDERR:        ·                                            ┃        -> P -> X     class
  // CHECK:STDERR:        ·                                            ┃        Carbon::Main::Z -> struct Y
  // CHECK:STDERR:        ·                                            ┃        -> V -> X
  // CHECK:STDERR:        ·                                            ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn g(unused ref self) -> i32 { return 1; }
}
