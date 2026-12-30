// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/layout.carbon

// The layout rule (docs/design/unions.md, "Layout"): every field at offset
// 0, alignment the maximum field alignment, size the maximum field size
// rounded up to that alignment.

//@dump-sem-ir-begin
union Wide {
  var lo: i32;
  var both: i64;
}

union Odd {
  var a: i8;
  var b: i16;
  var c: array(i8, 3);
}

union OneByte {
  var b: bool;
}

union Ptr {
  var p: i32*;
  var n: i64;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- layout.carbon = $layout
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Wide: type = class_type @Wide [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Wide.elem.98a: type = unbound_element_type %Wide, %i32 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %Wide.elem.185: type = unbound_element_type %Wide, %i64 [concrete]
// CHECK:STDOUT:   %.277: type = custom_layout_type {size=8, align=8, .lo@0: %i32, .both@0: %i64} [concrete]
// CHECK:STDOUT:   %complete_type.b41: <witness> = complete_type_witness %.277 [concrete]
// CHECK:STDOUT:   %Odd: type = class_type @Odd [concrete]
// CHECK:STDOUT:   %int_8: Core.IntLiteral = int_value 8 [concrete]
// CHECK:STDOUT:   %i8: type = class_type @Int, @Int(%int_8) [concrete]
// CHECK:STDOUT:   %i8.builtin: type = int_type signed, %int_8 [concrete]
// CHECK:STDOUT:   %Odd.elem.5ab: type = unbound_element_type %Odd, %i8 [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %i16: type = class_type @Int, @Int(%int_16) [concrete]
// CHECK:STDOUT:   %i16.builtin: type = int_type signed, %int_16 [concrete]
// CHECK:STDOUT:   %Odd.elem.293: type = unbound_element_type %Odd, %i16 [concrete]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %Array.ba8: type = class_type @Array, @Array(%i8, %int_3) [concrete]
// CHECK:STDOUT:   %Odd.elem.9b3: type = unbound_element_type %Odd, %Array.ba8 [concrete]
// CHECK:STDOUT:   %.e95: type = custom_layout_type {size=4, align=2, .a@0: %i8, .b@0: %i16, .c@0: %Array.ba8} [concrete]
// CHECK:STDOUT:   %complete_type.4b1: <witness> = complete_type_witness %.e95 [concrete]
// CHECK:STDOUT:   %OneByte: type = class_type @OneByte [concrete]
// CHECK:STDOUT:   %OneByte.elem: type = unbound_element_type %OneByte, bool [concrete]
// CHECK:STDOUT:   %.b2d: type = custom_layout_type {size=1, align=1, .b@0: bool} [concrete]
// CHECK:STDOUT:   %complete_type.17b: <witness> = complete_type_witness %.b2d [concrete]
// CHECK:STDOUT:   %Ptr: type = class_type @Ptr [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %Ptr.elem.01b: type = unbound_element_type %Ptr, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Ptr.elem.a91: type = unbound_element_type %Ptr, %i64 [concrete]
// CHECK:STDOUT:   %.3c1: type = custom_layout_type {size=8, align=8, .p@0: %ptr.a17, .n@0: %i64} [concrete]
// CHECK:STDOUT:   %complete_type.111: <witness> = complete_type_witness %.3c1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Wide.decl: type = class_decl @Wide [concrete = constants.%Wide] {} {}
// CHECK:STDOUT:   %Odd.decl: type = class_decl @Odd [concrete = constants.%Odd] {} {}
// CHECK:STDOUT:   %OneByte.decl: type = class_decl @OneByte [concrete = constants.%OneByte] {} {}
// CHECK:STDOUT:   %Ptr.decl: type = class_decl @Ptr [concrete = constants.%Ptr] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Wide {
// CHECK:STDOUT:   %field_decl.loc19: %Wide.elem.98a = field_decl lo, element0, %i32 [concrete] in {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %field_decl.loc20: %Wide.elem.185 = field_decl both, element1, %i64 [concrete] in {
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc21: type = custom_layout_type {size=8, align=8, .lo@0: %i32, .both@0: %i64} [concrete = constants.%.277]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.loc21 [concrete = constants.%complete_type.b41]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Wide
// CHECK:STDOUT:   .lo = %field_decl.loc19
// CHECK:STDOUT:   .both = %field_decl.loc20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Odd {
// CHECK:STDOUT:   %field_decl.loc24: %Odd.elem.5ab = field_decl a, element0, %i8.loc24 [concrete] in {
// CHECK:STDOUT:     %i8.loc24: type = type_literal constants.%i8 [concrete = constants.%i8]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %field_decl.loc25: %Odd.elem.293 = field_decl b, element1, %i16 [concrete] in {
// CHECK:STDOUT:     %i16: type = type_literal constants.%i16 [concrete = constants.%i16]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %field_decl.loc26: %Odd.elem.9b3 = field_decl c, element2, %Array [concrete] in {
// CHECK:STDOUT:     %i8.loc26: type = type_literal constants.%i8 [concrete = constants.%i8]
// CHECK:STDOUT:     %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3]
// CHECK:STDOUT:     %Array: type = class_type @Array, @Array(constants.%i8, constants.%int_3) [concrete = constants.%Array.ba8]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc27: type = custom_layout_type {size=4, align=2, .a@0: %i8, .b@0: %i16, .c@0: %Array.ba8} [concrete = constants.%.e95]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.loc27 [concrete = constants.%complete_type.4b1]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Odd
// CHECK:STDOUT:   .a = %field_decl.loc24
// CHECK:STDOUT:   .b = %field_decl.loc25
// CHECK:STDOUT:   .c = %field_decl.loc26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @OneByte {
// CHECK:STDOUT:   %field_decl: %OneByte.elem = field_decl b, element0, %.loc30 [concrete] in {
// CHECK:STDOUT:     %.loc30: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc31: type = custom_layout_type {size=1, align=1, .b@0: bool} [concrete = constants.%.b2d]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.loc31 [concrete = constants.%complete_type.17b]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%OneByte
// CHECK:STDOUT:   .b = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Ptr {
// CHECK:STDOUT:   %field_decl.loc34: %Ptr.elem.01b = field_decl p, element0, %ptr [concrete] in {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %field_decl.loc35: %Ptr.elem.a91 = field_decl n, element1, %i64 [concrete] in {
// CHECK:STDOUT:     %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc36: type = custom_layout_type {size=8, align=8, .p@0: %ptr.a17, .n@0: %i64} [concrete = constants.%.3c1]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.loc36 [concrete = constants.%complete_type.111]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Ptr
// CHECK:STDOUT:   .p = %field_decl.loc34
// CHECK:STDOUT:   .n = %field_decl.loc35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc19_9.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_9.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc19_9.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_11.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_11.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc20_11.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_8.1(%self.param: ref %i8.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_8.1(%self.param: ref %i8.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_8.2(%self.param: ref %i8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc24_8.2(%self.param: ref %i8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_8.1(%self.param: ref %i16.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc25_8.1(%self.param: ref %i16.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_8.2(%self.param: ref %i16) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc25_8.2(%self.param: ref %i16) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26(%self.param: ref %Array.ba8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc30(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc34(%self.param: ref %ptr.a17) = "no_op";
// CHECK:STDOUT:
