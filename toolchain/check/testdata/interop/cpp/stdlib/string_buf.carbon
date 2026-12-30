// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/stdlib/string_buf.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/stdlib/string_buf.carbon
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/string.carbon:141:1
// CHECK:STDERR: ->     │ class StringBuf {
// CHECK:STDERR:        · ━━━━━━━━┳━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: semantics TODO: `interop with non-identifier package name`
// CHECK:STDERR:        ·            ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:

// Fork (ST-1, fork/string/plan.md §4): a `Core.StringBuf` reaches a C++
// `std::string_view` parameter through its explicit view `AsStr()` (D-ST-12),
// bound to a `let` first: a call result passed straight to a parameter of this
// mock `basic_string_view` crashes Clang, with or without ST-1 (W-165);
// passed directly, C++ overload resolution cannot see the Carbon
// `ImplicitAs(str)` conversion and the argument's type cannot be exported, so
// the call is diagnosed instead of crashing the compiler (D-ST-12).

// --- string_view.h

namespace std {
  using size_t = __SIZE_TYPE__;

  inline namespace __1 {
    template<typename T> struct char_traits {};

    template<typename CharT, typename Traits = char_traits<CharT>>
    class basic_string_view {
     public:
      basic_string_view() = default;
      size_t size() const { return size_; }

     private:
      const CharT* data_;
      size_t size_;
    };

    using string_view = basic_string_view<char>;
  }
}

auto Consume(std::string_view sv) -> void;

// --- as_str.carbon

library "[[@TEST_NAME]]";

import Cpp library "string_view.h";

//@dump-sem-ir-begin
fn F(b: Core.StringBuf) {
  let v: str = b.AsStr();
  Cpp.Consume(v);
}
//@dump-sem-ir-end

// --- fail_buf_arg.carbon

library "[[@TEST_NAME]]";

import Cpp library "string_view.h";

fn G(b: Core.StringBuf) {
  // CHECK:STDERR:        ╭─┤ fail_buf_arg.carbon:[[@LINE+8]]:15
  // CHECK:STDERR: ->     │   Cpp.Consume(b);
  // CHECK:STDERR:        ·               ┳
  // CHECK:STDERR:        ·               ┗━━┫ error: call argument of type `Core.StringBuf` is not
  // CHECK:STDERR:        ·                  ┃        supported
  // CHECK:STDERR:        ·                  ┃        [CppCallArgTypeNotSupported]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Consume(b);
}

// CHECK:STDOUT: --- as_str.carbon = $as_str
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %StringBuf: type = class_type @StringBuf [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %char: type = class_type @Char [concrete]
// CHECK:STDOUT:   %ptr.b46: type = ptr_type %char [concrete]
// CHECK:STDOUT:   %pattern_type.5d2: type = pattern_type %StringBuf [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.5d2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt: %pattern_type.5d2 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %str: type = class_type @String [concrete]
// CHECK:STDOUT:   %pattern_type.adf: type = pattern_type %str [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.adf = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %StringBuf.AsStr.type: type = fn_type @StringBuf.AsStr [concrete]
// CHECK:STDOUT:   %StringBuf.AsStr: %StringBuf.AsStr.type = struct_value () [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.type: type = cpp_overload_set_type @Consume.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Consume.cpp_overload_set.value: %Consume.cpp_overload_set.type = cpp_overload_set_value @Consume.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.e6f: type = ptr_type %str [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk.type: type = fn_type @Consume__carbon_thunk [concrete]
// CHECK:STDOUT:   %Consume__carbon_thunk: %Consume__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .StringBuf = %Core.StringBuf
// CHECK:STDOUT:     .String = %Core.String
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Consume = %Consume.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.StringBuf: type = import_ref Core//prelude/types/string, StringBuf, loaded [concrete = constants.%StringBuf]
// CHECK:STDOUT:   %Core.import_ref.71d: %StringBuf.AsStr.type = import_ref Core//prelude/types/string, loc{{\d+_\d+}}, loaded [concrete = constants.%StringBuf.AsStr]
// CHECK:STDOUT:   %Core.String: type = import_ref Core//prelude/types/string, String, loaded [concrete = constants.%str]
// CHECK:STDOUT:   %Consume.cpp_overload_set.value: %Consume.cpp_overload_set.type = cpp_overload_set_value @Consume.cpp_overload_set [concrete = constants.%Consume.cpp_overload_set.value]
// CHECK:STDOUT:   %Consume__carbon_thunk.decl: %Consume__carbon_thunk.type = fn_decl @Consume__carbon_thunk [concrete = constants.%Consume__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %b.param_patt: %pattern_type.5d2 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.5d2 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %b.param: %StringBuf = value_param call_param0
// CHECK:STDOUT:     %.loc7: type = splice_block %StringBuf.ref [concrete = constants.%StringBuf] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %StringBuf.ref: type = name_ref StringBuf, imports.%Core.StringBuf [concrete = constants.%StringBuf]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %StringBuf = wrapper_binding b, %b.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%b.param: %StringBuf) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %b.ref: %StringBuf = name_ref b, %b
// CHECK:STDOUT:   %AsStr.ref: %StringBuf.AsStr.type = name_ref AsStr, imports.%Core.import_ref.71d [concrete = constants.%StringBuf.AsStr]
// CHECK:STDOUT:   %StringBuf.AsStr.bound: <bound method> = bound_method %b.ref, %AsStr.ref
// CHECK:STDOUT:   %.loc8_24.1: ref %str = temporary_storage
// CHECK:STDOUT:   %StringBuf.AsStr.call: init %str to %.loc8_24.1 = call %StringBuf.AsStr.bound(%b.ref)
// CHECK:STDOUT:   %.loc8_24.2: ref %str = temporary %.loc8_24.1, %StringBuf.AsStr.call
// CHECK:STDOUT:   %.loc8_24.3: %str = acquire_value %.loc8_24.2
// CHECK:STDOUT:   %str: type = type_literal constants.%str [concrete = constants.%str]
// CHECK:STDOUT:   %v: %str = wrapper_binding v, %.loc8_24.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.adf = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %Consume.ref: %Consume.cpp_overload_set.type = name_ref Consume, imports.%Consume.cpp_overload_set.value [concrete = constants.%Consume.cpp_overload_set.value]
// CHECK:STDOUT:   %v.ref: %str = name_ref v, %v
// CHECK:STDOUT:   %.loc9: ref %str = value_as_ref %v.ref
// CHECK:STDOUT:   %addr: %ptr.e6f = addr_of %.loc9
// CHECK:STDOUT:   %Consume__carbon_thunk.call: init %empty_tuple.type = call imports.%Consume__carbon_thunk.decl(%addr)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_24.1(%self.param: ref %ptr.b46) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_24.1(%self.param: ref %ptr.b46) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_24.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_24.2(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_24.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_24.3(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_24.4(%self.param: ref %str) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_24.4(%self.param: ref %str) = "no_op";
// CHECK:STDOUT:
