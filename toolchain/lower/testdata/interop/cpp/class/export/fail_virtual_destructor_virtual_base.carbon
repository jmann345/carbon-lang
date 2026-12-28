// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/fail_virtual_destructor_virtual_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/fail_virtual_destructor_virtual_base.carbon

// Carbon rejects a C++ root with a virtual base. C++ can still ask for the
// generic class to be completed, whose destructor must not be checked then: that
// needs a layout, which is not supported with a virtual base.

// --- fail_reference.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct VirtualBase { virtual ~VirtualBase() {} };
struct Root : virtual VirtualBase { virtual ~Root() {} };
struct Item {};
inline void Use(Root&) {}
''';

base class Layer(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_reference.carbon:[[@LINE+8]]:16
  // CHECK:STDERR: ->     │   extend base: Cpp.Root;
  // CHECK:STDERR:        ·                ┳━━━━━━━
  // CHECK:STDERR:        ·                ┗━━┫ error: deriving from final type `Cpp.Root`; base type must
  // CHECK:STDERR:        ·                   ┃        be an `abstract` or `base` class
  // CHECK:STDERR:        ·                   ┃        [BaseIsFinal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  extend base: Cpp.Root;
}

fn F(ref x: Layer(Cpp.Item)) {
  Cpp.Use(ref x);
}
