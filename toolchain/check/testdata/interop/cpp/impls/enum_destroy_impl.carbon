// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/enum_destroy_impl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/enum_destroy_impl.carbon

// --- fail_enum_destroy_impl.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
enum class Token { Value };
''';

impl Cpp.Token as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

// The enum keeps its primitive copy and native no-op subobject operation.
// Its own Carbon operation prevents trivial destruction.
let Copyable: Core.Copy = Cpp.Token;
let Destroyable: Core.Destroy = Cpp.Token;
// CHECK:STDERR:        ╭─┤ fail_enum_destroy_impl.carbon:[[@LINE+9]]:36
// CHECK:STDERR: ->     │ let Trivial: Core.TrivialDestroy = Cpp.Token;
// CHECK:STDERR:        ·                                    ┳━━━━━━━━
// CHECK:STDERR:        ·                                    ┗━━┫ error: cannot convert type `Cpp.Token`
// CHECK:STDERR:        ·                                       ┃        into type implementing
// CHECK:STDERR:        ·                                       ┃        `Core.TrivialDestroy`
// CHECK:STDERR:        ·                                       ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
let Trivial: Core.TrivialDestroy = Cpp.Token;
