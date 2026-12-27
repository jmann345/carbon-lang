// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/prepared_parameter.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/prepared_parameter.carbon

// --- prepared_parameter.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}

fn Make() -> Ticket;

inline Cpp '''
int Take(Carbon::Ticket ticket) noexcept {
  ticket.id += 10;
  return ticket.id;
}
''';

// Make initializes the parameter itself. The caller destroys that same
// object after Take changes its id.
fn Pass() -> i32 {
  return Cpp.Take(Make());
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'prepared_parameter.carbon'
// CHECK:STDOUT: source_filename = "prepared_parameter.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z4TakeN6Carbon4Main6TicketE(ptr nofreeobj noundef align 4 dereferenceable(4) %ticket) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ticket.indirect_addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %ticket, ptr %ticket.indirect_addr, align 8, !tbaa !4
// CHECK:STDOUT:   %id = getelementptr inbounds nuw i8, ptr %ticket, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %id, align 4, !tbaa !7
// CHECK:STDOUT:   %add = add nsw i32 %0, 10
// CHECK:STDOUT:   store i32 %add, ptr %id, align 4, !tbaa !7
// CHECK:STDOUT:   %id1 = getelementptr inbounds nuw i8, ptr %ticket, i64 0
// CHECK:STDOUT:   %1 = load i32, ptr %id1, align 4, !tbaa !7
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Ticket.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Ticket.Main"(ptr %self) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Ticket.Main:DestroyImpl.Core"(ptr %self)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPass.Main() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ticket.var = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ticket.var)
// CHECK:STDOUT:   call void @_CMake.Main(ptr %ticket.var)
// CHECK:STDOUT:   %Take__carbon_thunk.call = call i32 @_Z4TakeN6Carbon4Main6TicketE.carbon_thunk.p(ptr %ticket.var)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.be13822abd35b22e(ptr %ticket.var)
// CHECK:STDOUT:   ret i32 %Take__carbon_thunk.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal noundef i32 @_Z4TakeN6Carbon4Main6TicketE.carbon_thunk.p.bridge(ptr noundef %0) #3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %1 = call noundef i32 @_Z4TakeN6Carbon4Main6TicketE(ptr nofreeobj noundef align 4 dereferenceable(4) %0)
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z4TakeN6Carbon4Main6TicketE.carbon_thunk.p(ptr noundef %ticket) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ticket.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %ticket, ptr %ticket.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %0 = load ptr, ptr %ticket.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %call = call noundef i32 @_Z4TakeN6Carbon4Main6TicketE.carbon_thunk.p.bridge(ptr noundef %0) #2
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.be13822abd35b22e(ptr %t) #2 {
// CHECK:STDOUT:   call void @"_COp.Ticket.Main:DestroyImpl.Core"(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!18, !19, !20, !21}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!23}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !3 = !{!"p1 _ZTSN6Carbon4Main6TicketE", !2, i64 0}
// CHECK:STDOUT: !4 = !{!3, !3, i64 0}
// CHECK:STDOUT: !5 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !6 = !{!"_ZTSN6Carbon4Main6TicketE", !5, i64 0}
// CHECK:STDOUT: !7 = !{!6, !5, i64 0}
// CHECK:STDOUT: !18 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !19 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !20 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !21 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !22 = !{!"__libc_errno", !5, i64 0}
// CHECK:STDOUT: !23 = !{!22, !5, i64 0}
// CHECK:STDOUT:
