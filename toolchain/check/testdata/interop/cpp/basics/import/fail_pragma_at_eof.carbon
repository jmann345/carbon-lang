// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/import/fail_pragma_at_eof.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/import/fail_pragma_at_eof.carbon

// Clang reports this when it parses the last token as the module closes.
// The diagnostic must be delivered before the file's listener is removed.
library "[[@TEST_NAME]]";
import Cpp;
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_pragma_at_eof.carbon:[[@LINE+16]]:35
// CHECK:STDERR: ->     │ #pragma clang unsafe_buffer_usage begin
// CHECK:STDERR:        ·                                   ┳
// CHECK:STDERR:        ·                                   ┗━━┫ error: '#pragma unsafe_buffer_usage' was
// CHECK:STDERR:        ·                                      ┃        not ended
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_pragma_at_eof.carbon:[[@LINE+8]]:35
// CHECK:STDERR: ->     │ #pragma clang unsafe_buffer_usage begin
// CHECK:STDERR:        ·                                   ┳
// CHECK:STDERR:        ·                                   ┗━━┫ error: '#pragma unsafe_buffer_usage' was
// CHECK:STDERR:        ·                                      ┃        not ended
// CHECK:STDERR:        ·                                      ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
#pragma clang unsafe_buffer_usage begin
''';
