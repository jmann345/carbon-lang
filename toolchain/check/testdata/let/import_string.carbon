// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/let/import_string.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/let/import_string.carbon

// A file-scope `let` of type `str` with a constant initializer. The importing
// file gets a `string_literal` constant of its own, with the string copied into
// its string literal values.

// --- lib.carbon

library "[[@TEST_NAME]]";

let greeting: str = "abc";

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

let again: str = greeting;

// CHECK:STDOUT: --- lib.carbon = $lib
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %str.3d4: type = class_type @String [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %ptr.b46: type = ptr_type %char [concrete]
// CHECK:STDOUT:   %pattern_type.adf: type = pattern_type %str.3d4 [concrete]
// CHECK:STDOUT:   %greeting.patt: %pattern_type.adf = value_binding_pattern greeting [concrete]
// CHECK:STDOUT:   %str.d76: %ptr.b46 = string_literal "abc" [concrete]
// CHECK:STDOUT:   %int_3: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %String.val: %str.3d4 = struct_value (%str.d76, %int_3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .String = %Core.String
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.String: type = import_ref Core//prelude/types/string, String, loaded [concrete = constants.%str.3d4]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .greeting = %greeting
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %str: type = type_literal constants.%str.3d4 [concrete = constants.%str.3d4]
// CHECK:STDOUT:   %greeting: %str.3d4 = wrapper_binding greeting, @__global_init.%String.val
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %greeting.patt: %pattern_type.adf = value_binding_pattern greeting [concrete = constants.%greeting.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %str: %ptr.b46 = string_literal "abc" [concrete = constants.%str.d76]
// CHECK:STDOUT:   %int_3: %i64 = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:   %String.val: %str.3d4 = struct_value (%str, %int_3) [concrete = constants.%String.val]
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %str.3d4: type = class_type @String [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %ptr.b46: type = ptr_type %char [concrete]
// CHECK:STDOUT:   %pattern_type.adf: type = pattern_type %str.3d4 [concrete]
// CHECK:STDOUT:   %again.patt: %pattern_type.adf = value_binding_pattern again [concrete]
// CHECK:STDOUT:   %int_3: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %str.d76: %ptr.b46 = string_literal "abc" [concrete]
// CHECK:STDOUT:   %String.val: %str.3d4 = struct_value (%str.d76, %int_3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.greeting: %str.3d4 = import_ref Main//lib, greeting, loaded [concrete = constants.%String.val]
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .String = %Core.String
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.String: type = import_ref Core//prelude/types/string, String, loaded [concrete = constants.%str.3d4]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .greeting = imports.%Main.greeting
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .again = %again
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %default.import = import <none>
// CHECK:STDOUT:   %str: type = type_literal constants.%str.3d4 [concrete = constants.%str.3d4]
// CHECK:STDOUT:   %again: %str.3d4 = wrapper_binding again, @__global_init.%greeting.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %again.patt: %pattern_type.adf = value_binding_pattern again [concrete = constants.%again.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %greeting.ref: %str.3d4 = name_ref greeting, imports.%Main.greeting [concrete = constants.%String.val]
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
