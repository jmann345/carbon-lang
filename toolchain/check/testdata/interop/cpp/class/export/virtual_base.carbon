// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/virtual_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/virtual_base.carbon

// A C++ class with a virtual base is final in Carbon. A Carbon class that
// extends one anyway keeps its base in C++, and using it there is no other
// error.

// --- fail_destructor_of_virtual_base.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct B { ~B(); };
struct C : virtual B {};
''';

class D {
  // CHECK:STDERR:        ╭─┤ fail_destructor_of_virtual_base.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.C;
  // CHECK:STDERR:        ·                ┳━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.C`; base type must be
  // CHECK:STDERR:        ·                   ┃        an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.C;
}

// --- fail_used_in_cpp.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct B { int b; };
struct C : virtual B {};
''';

base class D {
  // CHECK:STDERR:        ╭─┤ fail_used_in_cpp.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.C;
  // CHECK:STDERR:        ·                ┳━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.C`; base type must be
  // CHECK:STDERR:        ·                   ┃        an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.C;
}

inline Cpp '''
struct E : Carbon::D {};
int SizeOfD() { return sizeof(Carbon::D); }
int BOfD(Carbon::D* _Nonnull d) { return d->b; }
void DeleteD(Carbon::D* _Nonnull d) { delete d; }
''';

// --- fail_extended_again.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct B { int b; };
struct C : virtual B {};
''';

base class D {
  // CHECK:STDERR:        ╭─┤ fail_extended_again.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.C;
  // CHECK:STDERR:        ·                ┳━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.C`; base type must be
  // CHECK:STDERR:        ·                   ┃        an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.C;
}

class E {
  extend base: D;
}

inline Cpp '''
int SizeOfE() { return sizeof(Carbon::E); }
''';

// --- fail_override_of_virtual_base.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
struct B { virtual void F(); };
struct C : virtual B {};
''';

class D {
  // CHECK:STDERR:        ╭─┤ fail_override_of_virtual_base.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.C;
  // CHECK:STDERR:        ·                ┳━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.C`; base type must be
  // CHECK:STDERR:        ·                   ┃        an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.C;
  override fn F(unused ref self) {}
}
