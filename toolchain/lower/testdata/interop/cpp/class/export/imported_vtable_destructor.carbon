// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --output=%t --output-last-input-only --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/imported_vtable_destructor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/imported_vtable_destructor.carbon

// --- field.h
struct Root { virtual ~Root() {} };
struct Detail;
template <class T> struct Storage {
  int n = 0;
  ~Storage() noexcept { static_assert(sizeof(T) > 0); }
};
struct Field { Storage<Detail> data; };

// --- factory.carbon
library "[[@TEST_NAME]]";
import Cpp library "field.h";

inline Cpp '''
struct Detail {};
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: Cpp.Field;
}

base class Factory(T: type) {
  virtual fn Make(unused self) -> Layer(T) {
    return {.base = Cpp.Root.Root(), .field = Cpp.Field.Field()};
  }
}

fn Get() -> Factory(i32)*;
fn Invoke(f: Factory(i32)*) {
  var unused x: Layer(i32) = f->Make();
}

// --- client.carbon
library "[[@TEST_NAME]]";
import Cpp library "field.h";
import library "factory";

// Importing Factory(i32)* brings in the Layer(i32) vtable pointer from
// Make's definition. Passing the pointer back needs no Layer destructor.
// Instantiating it here would require the missing definition of Detail.
fn Forward() { Invoke(Get()); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'client.carbon'
// CHECK:STDOUT: source_filename = "client.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CForward.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get.call = call ptr @_CGet.Main()
// CHECK:STDOUT:   call void @_CInvoke.Main(ptr %Get.call)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CInvoke.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CGet.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!7, !8, !9, !10}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!15}
// CHECK:STDOUT:
// CHECK:STDOUT: !7 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !8 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !9 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !10 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !11 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !12 = !{!"omnipotent char", !11, i64 0}
// CHECK:STDOUT: !13 = !{!"int", !12, i64 0}
// CHECK:STDOUT: !14 = !{!"__libc_errno", !13, i64 0}
// CHECK:STDOUT: !15 = !{!14, !13, i64 0}
// CHECK:STDOUT:
