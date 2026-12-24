// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/non_type_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/non_type_generic.carbon
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/array.carbon:18:22
// CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_negative_size.carbon
// CHECK:STDERR:        │   var data: array(i8, N);
// CHECK:STDERR:        ·             ──────┬─────
// CHECK:STDERR:        ·                   ╰──┤ in monomorphization of `array(i8, -1)` here
// CHECK:STDERR:        ·                   │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                   ╰────┤ in completion of type `array(i8, -1)` here
// CHECK:STDERR:        ·                        │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ Carbon::Buf<-1> b;
// CHECK:STDERR:        ·                  ┬
// CHECK:STDERR:        ·                  ╰──┤ in monomorphization of `Buf(-1)` here
// CHECK:STDERR:        ·                  │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                  ╰────┤ in completion of type `Buf(-1)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:

// --- array_size.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}

inline Cpp '''
static_assert(sizeof(Carbon::Buf<3>) == 12);
static_assert(sizeof(Carbon::Buf<5>) == 20);
inline int FillInCpp() {
  Carbon::Buf<3> b;
  b.data[0] = 40;
  b.data[2] = 2;
  return b.data[0] + b.data[2];
}
''';

// --- bool_and_unsigned.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Flag(B: bool) {
  var v: i32;
}

class Bytes(N: u8) {
  var data: array(u8, N);
}

inline Cpp '''
static_assert(sizeof(Carbon::Flag<true>) == 4);
static_assert(sizeof(Carbon::Bytes<200>) == 200);
inline void UseInCpp() {
  Carbon::Flag<false> f;
  f.v = 1;
}
''';

// --- type_and_value.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Arr(T: type, N: i32) {
  var data: array(T, N);
}

inline Cpp '''
static_assert(sizeof(Carbon::Arr<short, 3>) == 6);
static_assert(sizeof(Carbon::Arr<long long, 2>) == 16);
''';

// --- alias_same_type.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}
alias Buf4 = Buf(4);

// A specific Carbon names and the one C++ names with the same argument are one
// C++ type.
inline Cpp '''
static_assert(sizeof(Carbon::Buf4) == 16);
inline void SameInCpp() {
  Carbon::Buf<4>* q = nullptr;
  Carbon::Buf4* p = q;
  (void)p;
}
''';

// --- carbon_passes_specific.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}

inline Cpp '''
inline int SumInCpp(const Carbon::Buf<2>* b) { return b->data[0] + b->data[1]; }
''';

fn Run() -> i32 {
  var b: Buf(2) = {.data = (40, 2)};
  //@dump-sem-ir-begin
  return Cpp.SumInCpp(&b);
  //@dump-sem-ir-end
}

// --- fail_negative_size.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i8, N);
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_negative_size.carbon:[[@LINE+12]]:17
// CHECK:STDERR:        │ class Buf(N: i32) {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ template is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ Carbon::Buf<-1> b;
// CHECK:STDERR:        ·                 ┳
// CHECK:STDERR:        ·                 ┗━━┫ error: implicit instantiation of undefined template
// CHECK:STDERR:        ·                    ┃        'Carbon::Main::Buf<-1>'
// CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Buf<-1> b;
''';

// --- fail_out_of_range.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Small(N: i8) {
  var v: i32;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_out_of_range.carbon:[[@LINE+8]]:15
// CHECK:STDERR: ->     │ Carbon::Small<300>* p;
// CHECK:STDERR:        ·               ┳
// CHECK:STDERR:        ·               ┗━━┫ error: non-type template argument evaluates to 300, which
// CHECK:STDERR:        ·                  ┃        cannot be narrowed to type 'signed char'
// CHECK:STDERR:        ·                  ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Small<300>* p;
''';

// --- fail_todo_char_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_char_param.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ class Letter(C: char) {
// CHECK:STDERR:        · ━━━━━┳━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `binding maps to a non-type template parameter`
// CHECK:STDERR:        ·         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Letter(C: char) {
  var v: i32;
}

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_todo_char_param.carbon:[[@LINE+27]]:9
// CHECK:STDERR: ->     │ Carbon::Letter<'a'>* p;
// CHECK:STDERR:        · ━━━━━━━╸╻
// CHECK:STDERR:        ·         ┗━━┫ error: no template named 'Letter' in namespace 'Carbon'
// CHECK:STDERR:        ·            ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/array.carbon:18:22
// CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_carbon_negative_size.carbon
// CHECK:STDERR:        │   var data: array(i8, N);
// CHECK:STDERR:        ·             ──────┬─────
// CHECK:STDERR:        ·                   ╰──┤ in monomorphization of `array(i8, -1)` here
// CHECK:STDERR:        ·                   │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                   ╰────┤ in completion of type `array(i8, -1)` here
// CHECK:STDERR:        ·                        │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ var b: Buf(-1);
// CHECK:STDERR:        ·        ───┬───
// CHECK:STDERR:        ·           ╰──┤ in monomorphization of `Buf(-1)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·           ╰────┤ in completion of type `Buf(-1)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
Carbon::Letter<'a'>* p;
''';

// --- fail_carbon_negative_size.carbon
library "[[@TEST_NAME]]";

class Buf(N: i32) {
  var data: array(i8, N);
}

// CHECK:STDERR:        ╭─┤ fail_carbon_negative_size.carbon:[[@LINE+32]]:1
// CHECK:STDERR: ->     │ var b: Buf(-1);
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: cannot convert type `Buf(-1)` into type implementing
// CHECK:STDERR:        ·    ┃        `Core.DefaultOrUnformed`
// CHECK:STDERR:        ·    ┃        [ConversionFailureTypeToFacet]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/array.carbon:18:22
// CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_alias_negative_size.carbon
// CHECK:STDERR:        │   var data: array(i8, N);
// CHECK:STDERR:        ·             ──────┬─────
// CHECK:STDERR:        ·                   ╰──┤ in monomorphization of `array(i8, -1)` here
// CHECK:STDERR:        ·                   │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                   ╰────┤ in completion of type `array(i8, -1)` here
// CHECK:STDERR:        ·                        │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline int SizeInCpp() { return sizeof(Carbon::BufNeg); }
// CHECK:STDERR:        ·                                                       ┬
// CHECK:STDERR:        ·                                                       ╰──┤ in monomorphization
// CHECK:STDERR:        ·                                                       │  │ of `Buf(-1)` here
// CHECK:STDERR:        ·                                                       │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                                                       ╰────┤ in completion of
// CHECK:STDERR:        ·                                                            │ type `Buf(-1)` here
// CHECK:STDERR:        ·                                                            │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var b: Buf(-1);

// --- fail_alias_negative_size.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i8, N);
}
alias BufNeg = Buf(-1);

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_alias_negative_size.carbon:[[@LINE+36]]:33
// CHECK:STDERR:        │ class Buf(N: i32) {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ template is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int SizeInCpp() { return sizeof(Carbon::BufNeg); }
// CHECK:STDERR:        ·                                 ┳
// CHECK:STDERR:        ·                                 ┗━━┫ error: implicit instantiation of undefined
// CHECK:STDERR:        ·                                    ┃        template 'Carbon::Main::Buf<-1>'
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ {{.*}}/prelude/types/array.carbon:18:22
// CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
// CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
// CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_negative_size_twice.carbon
// CHECK:STDERR:        │   var data: array(i8, N);
// CHECK:STDERR:        ·             ──────┬─────
// CHECK:STDERR:        ·                   ╰──┤ in monomorphization of `array(i8, -1)` here
// CHECK:STDERR:        ·                   │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                   ╰────┤ in completion of type `array(i8, -1)` here
// CHECK:STDERR:        ·                        │ [InTypeCompletion]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ inline int First() { return sizeof(Carbon::Buf<-1>); }
// CHECK:STDERR:        ·                                                    ┬
// CHECK:STDERR:        ·                                                    ╰──┤ in monomorphization of
// CHECK:STDERR:        ·                                                    │  │ `Buf(-1)` here
// CHECK:STDERR:        ·                                                    │  │ [ResolvingSpecificHere]
// CHECK:STDERR:        ·                                                    ╰────┤ in completion of type
// CHECK:STDERR:        ·                                                         │ `Buf(-1)` here
// CHECK:STDERR:        ·                                                         │ [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int SizeInCpp() { return sizeof(Carbon::BufNeg); }
''';


// --- fail_negative_size_twice.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Buf(N: i32) {
  var data: array(i8, N);
}

// The second use of the same failed specific is not diagnosed again by Carbon.
inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_negative_size_twice.carbon:[[@LINE+12]]:29
// CHECK:STDERR:        │ class Buf(N: i32) {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ template is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int First() { return sizeof(Carbon::Buf<-1>); }
// CHECK:STDERR:        ·                             ┳
// CHECK:STDERR:        ·                             ┗━━┫ error: implicit instantiation of undefined
// CHECK:STDERR:        ·                                ┃        template 'Carbon::Main::Buf<-1>'
// CHECK:STDERR:        ·                                ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int First() { return sizeof(Carbon::Buf<-1>); }
// CHECK:STDERR:        ╭─┤ fail_negative_size_twice.carbon:[[@LINE+12]]:30
// CHECK:STDERR:        │ class Buf(N: i32) {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ template is declared here [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ inline int Second() { return sizeof(Carbon::Buf<-1>); }
// CHECK:STDERR:        ·                              ┳
// CHECK:STDERR:        ·                              ┗━━┫ error: implicit instantiation of undefined
// CHECK:STDERR:        ·                                 ┃        template 'Carbon::Main::Buf<-1>'
// CHECK:STDERR:        ·                                 ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int Second() { return sizeof(Carbon::Buf<-1>); }
''';

// --- fail_todo_generic_function_takes_specific.carbon
library "[[@TEST_NAME]]";

import Cpp;

// CHECK:STDERR:        ╭─┤ fail_todo_generic_function_takes_specific.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ class Buf(N: i32) {
// CHECK:STDERR:        · ━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        ·          ┗━━┫ error: semantics TODO: `failed to map specific value arg to C++`
// CHECK:STDERR:        ·             ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
class Buf(N: i32) {
  var data: array(i32, N);
}

// A specific whose value argument is symbolic is not mapped to C++ yet.
// CHECK:STDERR:        ╭─┤ fail_todo_generic_function_takes_specific.carbon:[[@LINE+7]]:1
// CHECK:STDERR: ->     │ fn First[M: i32](b: Buf(M)*) -> i32 { return b->data[0]; }
// CHECK:STDERR:        · ━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                   ┗━━┫ error: semantics TODO: `failed to map Carbon type to C++`
// CHECK:STDERR:        ·                      ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn First[M: i32](b: Buf(M)*) -> i32 { return b->data[0]; }

inline Cpp '''
inline int UseFirst() {
  Carbon::Buf<2> b;
  b.data[0] = 7;
  // CHECK:STDERR:        ╭─┤ fail_todo_generic_function_takes_specific.carbon:[[@LINE+42]]:18
  // CHECK:STDERR:        │ fn First[M: i32](b: Buf(M)*) -> i32 { return b->data[0]; }
  // CHECK:STDERR:        ·                                     ┬
  // CHECK:STDERR:        ·                                     ╰──┤ 'First' has been explicitly marked
  // CHECK:STDERR:        ·                                        │ deleted here
  // CHECK:STDERR:        ·                                        │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Carbon::First<2>(&b);
  // CHECK:STDERR:        ·                  ┳
  // CHECK:STDERR:        ·                  ┗━━┫ error: attempt to use a deleted function: Carbon declares
  // CHECK:STDERR:        ·                     ┃        this name for something that is not supported in
  // CHECK:STDERR:        ·                     ┃        C++
  // CHECK:STDERR:        ·                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╷ ╭── imported from: fail_other_library_negative_size.carbon [InImport]
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/types/array.carbon:18:22
  // CHECK:STDERR: ->     │ class Array(T: type, N: IntLiteral) {
  // CHECK:STDERR:        ·                      ━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·                            ┗━━┫ error: array bound of -1 is negative
  // CHECK:STDERR:        ·                               ┃        [ArrayBoundNegative]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ buf_lib.carbon
  // CHECK:STDERR:        │   var data: array(i8, N);
  // CHECK:STDERR:        ·             ──────┬─────
  // CHECK:STDERR:        ·                   ╰──┤ in monomorphization of `array(i8, -1)` here
  // CHECK:STDERR:        ·                   │  │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ·                   ╰────┤ in completion of type `array(i8, -1)` here
  // CHECK:STDERR:        ·                        │ [InTypeCompletion]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_other_library_negative_size.carbon
  // CHECK:STDERR:        │ inline int SizeInCpp() { return sizeof(Carbon::Buf<-1>); }
  // CHECK:STDERR:        ·                                                        ┬
  // CHECK:STDERR:        ·                                                        ╰──┤ in monomorphization
  // CHECK:STDERR:        ·                                                        │  │ of `Buf(-1)` here
  // CHECK:STDERR:        ·                                                        │  │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ·                                                        ╰────┤ in completion of
  // CHECK:STDERR:        ·                                                             │ type `Buf(-1)`
  // CHECK:STDERR:        ·                                                             │ here
  // CHECK:STDERR:        ·                                                             │ [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Carbon::First<2>(&b);
}
''';

// --- buf_lib.carbon
library "buf_lib";

class Buf(N: i32) {
  var data: array(i8, N);
}

// --- other_library.carbon
library "[[@TEST_NAME]]";

import library "buf_lib";
import Cpp;

alias Buf2 = Buf(2);

inline Cpp '''
static_assert(sizeof(Carbon::Buf<3>) == 3);
static_assert(sizeof(Carbon::Buf2) == 2);
inline void SameInCpp() {
  Carbon::Buf<2>* q = nullptr;
  Carbon::Buf2* p = q;
  (void)p;
}
''';

// --- fail_other_library_negative_size.carbon
library "[[@TEST_NAME]]";

import library "buf_lib";
import Cpp;

inline Cpp '''
// CHECK:STDERR:        ╭─┤ fail_other_library_negative_size.carbon:[[@LINE+13]]:33
// CHECK:STDERR: ->     │ inline int SizeInCpp() { return sizeof(Carbon::Buf<-1>); }
// CHECK:STDERR:        ·                                 ┳
// CHECK:STDERR:        ·                                 ┗━━┫ error: implicit instantiation of undefined
// CHECK:STDERR:        ·                                    ┃        template 'Carbon::Main::Buf<-1>'
// CHECK:STDERR:        ·                                    ┃        [CppInteropParseError]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ buf_lib.carbon
// CHECK:STDERR:        │ class Buf(N: i32) {
// CHECK:STDERR:        ·                   ┬
// CHECK:STDERR:        ·                   ╰──┤ template is declared here [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
inline int SizeInCpp() { return sizeof(Carbon::Buf<-1>); }
''';

// CHECK:STDOUT: --- carbon_passes_specific.carbon = $carbon_passes_specific
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %ptr.as.ImplicitAs.impl.Convert.type.cda: type = fn_type @ptr.as.ImplicitAs.impl.Convert, @ptr.as.ImplicitAs.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.ImplicitAs.impl.Convert.db9: %ptr.as.ImplicitAs.impl.Convert.type.cda = struct_value () [symbolic]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Buf.971: type = class_type @Buf, @Buf(%int_2.2e0) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SumInCpp.cpp_overload_set.type: type = cpp_overload_set_type @SumInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %SumInCpp.cpp_overload_set.value: %SumInCpp.cpp_overload_set.type = cpp_overload_set_value @SumInCpp.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.12e: type = ptr_type %Buf.971 [concrete]
// CHECK:STDOUT:   %const.848: type = const_type %Buf.971 [concrete]
// CHECK:STDOUT:   %ptr.c1b: type = ptr_type %const.848 [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %T.1e3: %OptionalStorage.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.type.e8f: type = fn_type @ptr.as.OptionalStorage.impl.Some, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Some.fe1: %ptr.as.OptionalStorage.impl.Some.type.e8f = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d29: %SubobjectDestroy.type = facet_value %ptr.c1b, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.39d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d29) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.157: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.e91, @ptr.as.OptionalStorage.impl(%const.848) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.a6e: %OptionalStorage.type = facet_value %ptr.c1b, (%OptionalStorage.impl_witness.157) [concrete]
// CHECK:STDOUT:   %Optional.fed: type = class_type @Optional, @Optional(%OptionalStorage.facet.a6e) [concrete]
// CHECK:STDOUT:   %SumInCpp__carbon_thunk.type: type = fn_type @SumInCpp__carbon_thunk [concrete]
// CHECK:STDOUT:   %SumInCpp__carbon_thunk: %SumInCpp__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.d52: type = facet_type <@ImplicitAs, @ImplicitAs(%Optional.fed)> [concrete]
// CHECK:STDOUT:   %OptionalAs.type.6e3: type = facet_type <@OptionalAs, @OptionalAs(%T.1e3)> [symbolic]
// CHECK:STDOUT:   %U.3ba: %OptionalAs.type.6e3 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.f8f: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.4be(%T.1e3, %U.3ba) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.31a: %U.as_type.as.ImplicitAs.impl.Convert.type.f8f = struct_value () [symbolic]
// CHECK:STDOUT:   %OptionalAs.type.67f: type = facet_type <@OptionalAs, @OptionalAs(%OptionalStorage.facet.a6e)> [concrete]
// CHECK:STDOUT:   %facet_type.83d: type = facet_type <@OptionalStorage & @Destroy> [concrete]
// CHECK:STDOUT:   %T.f9f: %facet_type.83d = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.396: type = facet_access_type %T.f9f [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.8fd: type = facet_type <@ImplicitAs, @ImplicitAs(%T.as_type.396)> [symbolic]
// CHECK:STDOUT:   %U.41d: %ImplicitAs.type.8fd = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %U.as_type.as.OptionalAs.impl.Convert.type.fa7: type = fn_type @U.as_type.as.OptionalAs.impl.Convert, @U.as_type.as.OptionalAs.impl(%T.f9f, %U.41d) [symbolic]
// CHECK:STDOUT:   %U.as_type.as.OptionalAs.impl.Convert.721: %U.as_type.as.OptionalAs.impl.Convert.type.fa7 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value: %facet_type.83d = facet_value %ptr.c1b, (%custom_witness.b80ef6.6, %DestroyImpl.impl_witness.39d, %OptionalStorage.impl_witness.157) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.bc0: type = facet_type <@ImplicitAs, @ImplicitAs(%ptr.c1b)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.965: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.ad7, @ptr.as.ImplicitAs.impl(%Buf.971) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.85c: %ImplicitAs.type.bc0 = facet_value %ptr.12e, (%ImplicitAs.impl_witness.965) [concrete]
// CHECK:STDOUT:   %OptionalAs.impl_witness.c51: <witness> = impl_witness imports.%OptionalAs.impl_witness_table.067, @U.as_type.as.OptionalAs.impl(%facet_value, %ImplicitAs.facet.85c) [concrete]
// CHECK:STDOUT:   %OptionalAs.facet: %OptionalAs.type.67f = facet_value %ptr.12e, (%OptionalAs.impl_witness.c51) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.78d: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.cdc, @U.as_type.as.ImplicitAs.impl.4be(%OptionalStorage.facet.a6e, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.0fa: %ImplicitAs.type.d52 = facet_value %ptr.12e, (%ImplicitAs.impl_witness.78d) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.e82: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Optional.fed, %ImplicitAs.facet.0fa) [concrete]
// CHECK:STDOUT:   %.d6b: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.e82, %ImplicitAs.facet.0fa [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.type.2b0: type = fn_type @U.as_type.as.ImplicitAs.impl.Convert.2, @U.as_type.as.ImplicitAs.impl.4be(%OptionalStorage.facet.a6e, %OptionalAs.facet) [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.a1b: %U.as_type.as.ImplicitAs.impl.Convert.type.2b0 = struct_value () [concrete]
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %U.as_type.as.ImplicitAs.impl.Convert.a1b, @U.as_type.as.ImplicitAs.impl.Convert.2(%OptionalStorage.facet.a6e, %OptionalAs.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .SumInCpp = %SumInCpp.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.0ac: @ptr.as.ImplicitAs.impl.%ptr.as.ImplicitAs.impl.Convert.type (%ptr.as.ImplicitAs.impl.Convert.type.cda) = import_ref Core//prelude/types/int, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.ImplicitAs.impl.%ptr.as.ImplicitAs.impl.Convert (constants.%ptr.as.ImplicitAs.impl.Convert.db9)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.ad7 = impl_witness_table (%Core.import_ref.0ac), @ptr.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %SumInCpp.cpp_overload_set.value: %SumInCpp.cpp_overload_set.type = cpp_overload_set_value @SumInCpp.cpp_overload_set [concrete = constants.%SumInCpp.cpp_overload_set.value]
// CHECK:STDOUT:   %Core.import_ref.25a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.f36 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ecb4: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some.type (%ptr.as.OptionalStorage.impl.Some.type.e8f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Some (constants.%ptr.as.OptionalStorage.impl.Some.fe1)]
// CHECK:STDOUT:   %Core.import_ref.f11 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.fbe = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.76a = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.e91 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.f36, %Core.import_ref.ecb4, %Core.import_ref.f11, %Core.import_ref.fbe, %Core.import_ref.76a), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %SumInCpp__carbon_thunk.decl: %SumInCpp__carbon_thunk.type = fn_decl @SumInCpp__carbon_thunk [concrete = constants.%SumInCpp__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %.loc16_25.1: type = splice_block %Optional [concrete = constants.%Optional.fed] {
// CHECK:STDOUT:       %OptionalStorage.facet: %OptionalStorage.type = facet_value constants.%ptr.c1b, (constants.%OptionalStorage.impl_witness.157) [concrete = constants.%OptionalStorage.facet.a6e]
// CHECK:STDOUT:       %.loc16_25.2: %OptionalStorage.type = converted constants.%ptr.c1b, %OptionalStorage.facet [concrete = constants.%OptionalStorage.facet.a6e]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.a6e) [concrete = constants.%Optional.fed]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.563: @U.as_type.as.ImplicitAs.impl.4be.%U.as_type.as.ImplicitAs.impl.Convert.type (%U.as_type.as.ImplicitAs.impl.Convert.type.f8f) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.ImplicitAs.impl.4be.%U.as_type.as.ImplicitAs.impl.Convert (constants.%U.as_type.as.ImplicitAs.impl.Convert.31a)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.cdc = impl_witness_table (%Core.import_ref.563), @U.as_type.as.ImplicitAs.impl.4be [concrete]
// CHECK:STDOUT:   %Core.import_ref.8017: @U.as_type.as.OptionalAs.impl.%U.as_type.as.OptionalAs.impl.Convert.type (%U.as_type.as.OptionalAs.impl.Convert.type.fa7) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @U.as_type.as.OptionalAs.impl.%U.as_type.as.OptionalAs.impl.Convert (constants.%U.as_type.as.OptionalAs.impl.Convert.721)]
// CHECK:STDOUT:   %OptionalAs.impl_witness_table.067 = impl_witness_table (%Core.import_ref.8017), @U.as_type.as.OptionalAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %SumInCpp.ref: %SumInCpp.cpp_overload_set.type = name_ref SumInCpp, imports.%SumInCpp.cpp_overload_set.value [concrete = constants.%SumInCpp.cpp_overload_set.value]
// CHECK:STDOUT:   %b.ref: ref %Buf.971 = name_ref b, %b
// CHECK:STDOUT:   %addr: %ptr.12e = addr_of %b.ref
// CHECK:STDOUT:   %impl.elem0.loc16: %.d6b = impl_witness_access constants.%ImplicitAs.impl_witness.78d, element0 [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.a1b]
// CHECK:STDOUT:   %bound_method.loc16_23.1: <bound method> = bound_method %addr, %impl.elem0.loc16
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @U.as_type.as.ImplicitAs.impl.Convert.2(constants.%OptionalStorage.facet.a6e, constants.%OptionalAs.facet) [concrete = constants.%U.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_23.2: <bound method> = bound_method %addr, %specific_fn.loc16
// CHECK:STDOUT:   %U.as_type.as.ImplicitAs.impl.Convert.call: init %Optional.fed = call %bound_method.loc16_23.2(%addr)
// CHECK:STDOUT:   %.loc16_23.1: init %Optional.fed = converted %addr, %U.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc16_23.2: ref %Optional.fed = temporary_storage
// CHECK:STDOUT:   %.loc16_23.3: ref %Optional.fed = temporary %.loc16_23.2, %.loc16_23.1
// CHECK:STDOUT:   %.loc16_23.4: %Optional.fed = acquire_value %.loc16_23.3
// CHECK:STDOUT:   %SumInCpp__carbon_thunk.call: init %i32 = call imports.%SumInCpp__carbon_thunk.decl(%.loc16_23.4)
// CHECK:STDOUT:   return %SumInCpp__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16(%self.param: ref %Optional.fed) = "no_op";
// CHECK:STDOUT:
