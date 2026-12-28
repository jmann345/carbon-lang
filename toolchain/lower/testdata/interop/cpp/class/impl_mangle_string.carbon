// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// EXTRA-ARGS: --mangle-string-fingerprint --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/impl_mangle_string.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/impl_mangle_string.carbon
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'names.carbon'
// CHECK:STDOUT: source_filename = "names.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.Named.{class_decl,Named,Cpp,<package root>,_ZTS5Named}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.Typedef.{class_decl,Typedef,Cpp,<package root>,_ZTS7Typedef}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.Box.{class_decl,Box,Cpp,<package root>,_ZTS3BoxI5NamedE}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind

// The name of a function of an `impl` identifies the C++ class. With external
// linkage, the class has the name that Clang mangles. Without it, the class also
// has its position, that of each such class in its template arguments, and the
// library, because another file has its own class.

// --- local.h
namespace { struct Local {}; }
// CHECK:STDOUT: define void @"_CF.Local.{class_decl,Local,,Cpp,_ZTSN12_GLOBAL__N_15LocalE local.h:[[@LINE-1]]:20,,<library>,names}..Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind

// --- names.carbon
library "[[@TEST_NAME]]";

import Cpp library "local.h";
import Cpp inline '''c++
struct Named {};
typedef struct {} Typedef;
template <class T> struct Box {};
template <auto V> struct Value {};
struct { int n; } unnamed;
// CHECK:STDOUT: define void @"_CF..{class_decl,,Cpp,<package root>,_ZTS3$_0 names.carbon:[[@LINE-1]]:1,,<library>,names}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
enum { A, B };
// CHECK:STDOUT: define void @"_CF..{class_decl,,Cpp,<package root>,_ZTS3$_0 names.carbon:[[@LINE-1]]:1,,<library>,names}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
#define UNNAMED(name) struct {} name
// CHECK:STDOUT: define void @"_CF..{class_decl,,Cpp,<package root>,_ZTS3$_0 names.carbon:[[@LINE-1]]:23 names.carbon:[[@LINE+32]]:1,,<library>,names}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.Box.{class_decl,Box,Cpp,<package root>,_ZTS3BoxI3$_0E names.carbon:[[@LINE-23]]:27 names.carbon:[[@LINE-21]]:1,,<library>,names}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.Value.{class_decl,Value,Cpp,<package root>,_ZTS5ValueIL3$_00EE names.carbon:[[@LINE-20]]:1,,<library>,names}.Cpp:I.Main"() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT:
UNNAMED(from_macro);
''';
inline Cpp '''
using Unnamed = decltype(unnamed);
using Enum = decltype(A);
using FromMacro = decltype(from_macro);
using ValueOfEnum = Value<A>;
''';

interface I { fn F(); }

impl Cpp.Named as I { fn F() {} }
impl Cpp.Typedef as I { fn F() {} }
impl Cpp.Box(Cpp.Named) as I { fn F() {} }
impl Cpp.Local as I { fn F() {} }
impl Cpp.Unnamed as I { fn F() {} }
impl Cpp.Enum as I { fn F() {} }
impl Cpp.FromMacro as I { fn F() {} }
impl Cpp.Box(Cpp.Unnamed) as I { fn F() {} }
impl Cpp.ValueOfEnum as I { fn F() {} }
