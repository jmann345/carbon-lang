// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/primitives/int_types.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/primitives/int_types.carbon

// --- pass_and_return.carbon

library "[[@TEST_NAME]]";

fn F_i8(a: i8) -> i8 { return a; }
fn F_u16(a: u16) -> u16 { return a; }
fn F_i64(a: i64) -> i64 { return a; }
fn F_u65536(a: u65536) -> u65536 { return a; }

// --- load_and_store.carbon

library "[[@TEST_NAME]]";

fn LoadStore_Bytes(p: Core.Int(24)*, n: Core.Int(24)) -> Core.Int(24) {
  let v: Core.Int(24) = *p;
  *p = n;
  return v;
}

fn LoadStore_NotBytes(p: Core.Int(13)*, n: Core.Int(13)) -> Core.Int(13) {
  let v: Core.Int(13) = *p;
  *p = n;
  return v;
}

// --- convert.carbon

library "[[@TEST_NAME]]";

fn ImplicitWidenSigned(a: i8) -> i32 { return a; }
fn ImplicitWidenUnsigned(a: u8) -> u32 { return a; }
fn ImplicitWidenUnsignedToSigned(a: u8) -> i32 { return a; }
fn ImplicitWidenCustom(a: Core.Int(4)) -> Core.Int(5) { return a; }
fn ImplicitWidenUnsignedCustom(a: Core.UInt(4)) -> Core.UInt(5) { return a; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pass_and_return.carbon'
// CHECK:STDOUT: source_filename = "pass_and_return.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i8 @_CF_i8.Main(i8 %a) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i8 %a, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CF_u16.Main(i16 %a) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i16 %a, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CF_i64.Main(i64 %a) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 %a, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i65536 @_CF_u65536.Main(i65536 %a) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i65536 %a, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "pass_and_return.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIBasicType(name: "int", size: 65536, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !10 = !{!6, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!8, !8}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!9, !9}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "F_i8", linkageName: "_CF_i8.Main", scope: null, file: !4, line: 4, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !6)
// CHECK:STDOUT: !24 = !DILocation(line: 4, column: 24, scope: !18)
// CHECK:STDOUT: !25 = !{!19}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "F_u16", linkageName: "_CF_u16.Main", scope: null, file: !4, line: 5, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !7)
// CHECK:STDOUT: !32 = !DILocation(line: 5, column: 27, scope: !26)
// CHECK:STDOUT: !33 = !{!27}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "F_i64", linkageName: "_CF_i64.Main", scope: null, file: !4, line: 6, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !41)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !8)
// CHECK:STDOUT: !40 = !DILocation(line: 6, column: 27, scope: !34)
// CHECK:STDOUT: !41 = !{!35}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "F_u65536", linkageName: "_CF_u65536.Main", scope: null, file: !4, line: 7, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !9)
// CHECK:STDOUT: !48 = !DILocation(line: 7, column: 36, scope: !42)
// CHECK:STDOUT: !49 = !{!43}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'load_and_store.carbon'
// CHECK:STDOUT: source_filename = "load_and_store.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i24 @_CLoadStore_Bytes.Main(ptr %p, i24 %n) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_25.2 = load i24, ptr %p, align 4, !dbg !67
// CHECK:STDOUT:   store i24 %n, ptr %p, align 4, !dbg !71
// CHECK:STDOUT:   ret i24 %.loc5_25.2, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i13 @_CLoadStore_NotBytes.Main(ptr %p, i13 %n) #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_25.2 = load i16, ptr %p, align 2, !dbg !84
// CHECK:STDOUT:   %.loc11_25.21 = trunc i16 %.loc11_25.2 to i13, !dbg !84
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call = zext i13 %n to i16, !dbg !88
// CHECK:STDOUT:   store i16 %Int.as.AssignWith.impl.Op.call, ptr %p, align 2, !dbg !88
// CHECK:STDOUT:   ret i13 %.loc11_25.21, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!51}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !50 = !DIFile(filename: "load_and_store.carbon", directory: "")
// CHECK:STDOUT: !51 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !50, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !52 = !DIBasicType(name: "int", size: 24, encoding: DW_ATE_signed)
// CHECK:STDOUT: !53 = !DIBasicType(name: "int", size: 13, encoding: DW_ATE_signed)
// CHECK:STDOUT: !54 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !55 = !{!52, !54, !52}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !57 = !{!53, !54, !53}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "LoadStore_Bytes", linkageName: "_CLoadStore_Bytes.Main", scope: null, file: !50, line: 4, type: !56, spFlags: DISPFlagDefinition, unit: !51, retainedNodes: !75)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !54)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 2, scope: !59, type: !52)
// CHECK:STDOUT: !67 = !DILocation(line: 5, column: 25, scope: !59)
// CHECK:STDOUT: !71 = !DILocation(line: 6, column: 3, scope: !59)
// CHECK:STDOUT: !74 = !DILocation(line: 7, column: 3, scope: !59)
// CHECK:STDOUT: !75 = !{!60, !61}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "LoadStore_NotBytes", linkageName: "_CLoadStore_NotBytes.Main", scope: null, file: !50, line: 10, type: !58, spFlags: DISPFlagDefinition, unit: !51, retainedNodes: !92)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !54)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 2, scope: !76, type: !53)
// CHECK:STDOUT: !84 = !DILocation(line: 11, column: 25, scope: !76)
// CHECK:STDOUT: !88 = !DILocation(line: 12, column: 3, scope: !76)
// CHECK:STDOUT: !91 = !DILocation(line: 13, column: 3, scope: !76)
// CHECK:STDOUT: !92 = !{!77, !78}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'convert.carbon'
// CHECK:STDOUT: source_filename = "convert.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CImplicitWidenSigned.Main(i8 %a) #0 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.2b8a9f92dca2dcd4"(i8 %a), !dbg !118
// CHECK:STDOUT:   ret i32 %From.as_type.as.ImplicitAs.impl.Convert.call, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CImplicitWidenUnsigned.Main(i8 %a) #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.call = call i32 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.80dab8840cbd501f"(i8 %a), !dbg !126
// CHECK:STDOUT:   ret i32 %UInt.as.ImplicitAs.impl.Convert.call, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CImplicitWidenUnsignedToSigned.Main(i8 %a) #0 !dbg !128 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.call = call i32 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.3d19787ff885fe50"(i8 %a), !dbg !134
// CHECK:STDOUT:   ret i32 %UInt.as.ImplicitAs.impl.Convert.call, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i5 @_CImplicitWidenCustom.Main(i4 %a) #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i5 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.2130596825011955"(i4 %a), !dbg !142
// CHECK:STDOUT:   ret i5 %From.as_type.as.ImplicitAs.impl.Convert.call, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i5 @_CImplicitWidenUnsignedCustom.Main(i4 %a) #0 !dbg !144 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UInt.as.ImplicitAs.impl.Convert.call = call i5 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.4788fa0aeb5440c9"(i4 %a), !dbg !150
// CHECK:STDOUT:   ret i5 %UInt.as.ImplicitAs.impl.Convert.call, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.2b8a9f92dca2dcd4"(i8 %self) #0 !dbg !153 {
// CHECK:STDOUT:   %temp = alloca i8, align 1, !dbg !158
// CHECK:STDOUT:   %1 = call i8 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.ca1ac10d3fc7c1a8"(i8 %self), !dbg !158
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !158
// CHECK:STDOUT:   store i8 %1, ptr %temp, align 1, !dbg !158
// CHECK:STDOUT:   %2 = load i8, ptr %temp, align 1, !dbg !158
// CHECK:STDOUT:   %3 = sext i8 %2 to i32, !dbg !159
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1e1622744908c1f2(ptr %temp), !dbg !158
// CHECK:STDOUT:   ret i32 %3, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.80dab8840cbd501f"(i8 %self) #0 !dbg !165 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:FromUInt.f5af272546a63e61.3fa2aa02d99af68f.Core.10bb50015a363a63"(i8 %self), !dbg !171
// CHECK:STDOUT:   ret i32 %1, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.3d19787ff885fe50"(i8 %self) #0 !dbg !174 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.Int.e1be0ef58f3b95bf.Core:FromUInt.e9faf9c17f548ef3.3fa2aa02d99af68f.Core.e45a26840c84668e"(i8 %self), !dbg !180
// CHECK:STDOUT:   ret i32 %1, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i5 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.2130596825011955"(i4 %self) #0 !dbg !183 {
// CHECK:STDOUT:   %temp = alloca i4, align 1, !dbg !188
// CHECK:STDOUT:   %1 = call i4 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.044c7d430ddd4fd6"(i4 %self), !dbg !188
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !188
// CHECK:STDOUT:   %2 = zext i4 %1 to i8, !dbg !188
// CHECK:STDOUT:   store i8 %2, ptr %temp, align 1, !dbg !188
// CHECK:STDOUT:   %3 = load i8, ptr %temp, align 1, !dbg !188
// CHECK:STDOUT:   %4 = trunc i8 %3 to i4, !dbg !188
// CHECK:STDOUT:   %5 = sext i4 %4 to i5, !dbg !191
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d54b7051c862c2f3(ptr %temp), !dbg !188
// CHECK:STDOUT:   ret i5 %5, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i5 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.4788fa0aeb5440c9"(i4 %self) #0 !dbg !196 {
// CHECK:STDOUT:   %1 = call i5 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:FromUInt.f5af272546a63e61.3fa2aa02d99af68f.Core.3a83e4ed81681ea7"(i4 %self), !dbg !202
// CHECK:STDOUT:   ret i5 %1, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i8 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.ca1ac10d3fc7c1a8"(i8 %self) #0 !dbg !205 {
// CHECK:STDOUT:   ret i8 %self, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1e1622744908c1f2(ptr %t) #0 !dbg !214 {
// CHECK:STDOUT:   ret void, !dbg !219
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:FromUInt.f5af272546a63e61.3fa2aa02d99af68f.Core.10bb50015a363a63"(i8 %from) #0 !dbg !221 {
// CHECK:STDOUT:   %temp = alloca i8, align 1, !dbg !226
// CHECK:STDOUT:   %1 = call i8 @"_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.ca1ac10d3fc7c1a8"(i8 %from), !dbg !226
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !226
// CHECK:STDOUT:   store i8 %1, ptr %temp, align 1, !dbg !226
// CHECK:STDOUT:   %2 = load i8, ptr %temp, align 1, !dbg !226
// CHECK:STDOUT:   %3 = zext i8 %2 to i32, !dbg !229
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9048e6b08d58b27(ptr %temp), !dbg !226
// CHECK:STDOUT:   ret i32 %3, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.Int.e1be0ef58f3b95bf.Core:FromUInt.e9faf9c17f548ef3.3fa2aa02d99af68f.Core.e45a26840c84668e"(i8 %from) #0 !dbg !234 {
// CHECK:STDOUT:   %temp = alloca i8, align 1, !dbg !239
// CHECK:STDOUT:   %1 = call i8 @"_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.ca1ac10d3fc7c1a8"(i8 %from), !dbg !239
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !239
// CHECK:STDOUT:   store i8 %1, ptr %temp, align 1, !dbg !239
// CHECK:STDOUT:   %2 = load i8, ptr %temp, align 1, !dbg !239
// CHECK:STDOUT:   %3 = zext i8 %2 to i32, !dbg !240
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9048e6b08d58b27(ptr %temp), !dbg !239
// CHECK:STDOUT:   ret i32 %3, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i4 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.044c7d430ddd4fd6"(i4 %self) #0 !dbg !243 {
// CHECK:STDOUT:   ret i4 %self, !dbg !249
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d54b7051c862c2f3(ptr %t) #0 !dbg !251 {
// CHECK:STDOUT:   ret void, !dbg !256
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i5 @"_CConvert.UInt.e1be0ef58f3b95bf.Core:FromUInt.f5af272546a63e61.3fa2aa02d99af68f.Core.3a83e4ed81681ea7"(i4 %from) #0 !dbg !258 {
// CHECK:STDOUT:   %temp = alloca i4, align 1, !dbg !263
// CHECK:STDOUT:   %1 = call i4 @"_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.044c7d430ddd4fd6"(i4 %from), !dbg !263
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !263
// CHECK:STDOUT:   %2 = zext i4 %1 to i8, !dbg !263
// CHECK:STDOUT:   store i8 %2, ptr %temp, align 1, !dbg !263
// CHECK:STDOUT:   %3 = load i8, ptr %temp, align 1, !dbg !263
// CHECK:STDOUT:   %4 = trunc i8 %3 to i4, !dbg !263
// CHECK:STDOUT:   %5 = zext i4 %4 to i5, !dbg !266
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.463d701248038e46(ptr %temp), !dbg !263
// CHECK:STDOUT:   ret i5 %5, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i8 @"_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.ca1ac10d3fc7c1a8"(i8 %self) #0 !dbg !271 {
// CHECK:STDOUT:   ret i8 %self, !dbg !277
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a9048e6b08d58b27(ptr %t) #0 !dbg !279 {
// CHECK:STDOUT:   ret void, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i4 @"_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.044c7d430ddd4fd6"(i4 %self) #0 !dbg !286 {
// CHECK:STDOUT:   ret i4 %self, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.463d701248038e46(ptr %t) #0 !dbg !294 {
// CHECK:STDOUT:   ret void, !dbg !299
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 4, 3 }
// CHECK:STDOUT: uselistorder ptr @"_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.ca1ac10d3fc7c1a8", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.a9048e6b08d58b27, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!94}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !93 = !DIFile(filename: "convert.carbon", directory: "")
// CHECK:STDOUT: !94 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !93, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !95 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !96 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !97 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !98 = !DIBasicType(name: "int", size: 4, encoding: DW_ATE_signed)
// CHECK:STDOUT: !99 = !DIBasicType(name: "int", size: 5, encoding: DW_ATE_signed)
// CHECK:STDOUT: !100 = !DIBasicType(name: "int", size: 4, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !101 = !DIBasicType(name: "int", size: 5, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !102 = !{!95, !6}
// CHECK:STDOUT: !103 = !DISubroutineType(types: !102)
// CHECK:STDOUT: !104 = !{!97, !96}
// CHECK:STDOUT: !105 = !DISubroutineType(types: !104)
// CHECK:STDOUT: !106 = !{!95, !96}
// CHECK:STDOUT: !107 = !DISubroutineType(types: !106)
// CHECK:STDOUT: !108 = !{!99, !98}
// CHECK:STDOUT: !109 = !DISubroutineType(types: !108)
// CHECK:STDOUT: !110 = !{!101, !100}
// CHECK:STDOUT: !111 = !DISubroutineType(types: !110)
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "ImplicitWidenSigned", linkageName: "_CImplicitWidenSigned.Main", scope: null, file: !93, line: 4, type: !103, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !119)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !6)
// CHECK:STDOUT: !118 = !DILocation(line: 4, column: 40, scope: !112)
// CHECK:STDOUT: !119 = !{!113}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "ImplicitWidenUnsigned", linkageName: "_CImplicitWidenUnsigned.Main", scope: null, file: !93, line: 5, type: !105, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !127)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !96)
// CHECK:STDOUT: !126 = !DILocation(line: 5, column: 42, scope: !120)
// CHECK:STDOUT: !127 = !{!121}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "ImplicitWidenUnsignedToSigned", linkageName: "_CImplicitWidenUnsignedToSigned.Main", scope: null, file: !93, line: 6, type: !107, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !135)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !96)
// CHECK:STDOUT: !134 = !DILocation(line: 6, column: 50, scope: !128)
// CHECK:STDOUT: !135 = !{!129}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "ImplicitWidenCustom", linkageName: "_CImplicitWidenCustom.Main", scope: null, file: !93, line: 7, type: !109, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !143)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !98)
// CHECK:STDOUT: !142 = !DILocation(line: 7, column: 57, scope: !136)
// CHECK:STDOUT: !143 = !{!137}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "ImplicitWidenUnsignedCustom", linkageName: "_CImplicitWidenUnsignedCustom.Main", scope: null, file: !93, line: 8, type: !111, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !151)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !100)
// CHECK:STDOUT: !150 = !DILocation(line: 8, column: 67, scope: !144)
// CHECK:STDOUT: !151 = !{!145}
// CHECK:STDOUT: !152 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.2b8a9f92dca2dcd4", scope: null, file: !152, line: 64, type: !103, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !163)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !6)
// CHECK:STDOUT: !158 = !DILocation(line: 66, column: 17, scope: !153)
// CHECK:STDOUT: !159 = !DILocation(line: 66, column: 12, scope: !153)
// CHECK:STDOUT: !160 = !{null, !6}
// CHECK:STDOUT: !161 = !DISubroutineType(types: !160)
// CHECK:STDOUT: !162 = !DILocation(line: 66, column: 5, scope: !153)
// CHECK:STDOUT: !163 = !{!154}
// CHECK:STDOUT: !164 = !DIFile(filename: "{{.*}}/prelude/types/uint.carbon", directory: "")
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.80dab8840cbd501f", scope: null, file: !164, line: 88, type: !105, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !173)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !96)
// CHECK:STDOUT: !171 = !DILocation(line: 89, column: 12, scope: !165)
// CHECK:STDOUT: !172 = !DILocation(line: 89, column: 5, scope: !165)
// CHECK:STDOUT: !173 = !{!166}
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.3d19787ff885fe50", scope: null, file: !164, line: 88, type: !107, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !182)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !96)
// CHECK:STDOUT: !180 = !DILocation(line: 89, column: 12, scope: !174)
// CHECK:STDOUT: !181 = !DILocation(line: 89, column: 5, scope: !174)
// CHECK:STDOUT: !182 = !{!175}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.2130596825011955", scope: null, file: !152, line: 64, type: !109, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !195)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !98)
// CHECK:STDOUT: !188 = !DILocation(line: 66, column: 17, scope: !183)
// CHECK:STDOUT: !189 = !{!98, !98}
// CHECK:STDOUT: !190 = !DISubroutineType(types: !189)
// CHECK:STDOUT: !191 = !DILocation(line: 66, column: 12, scope: !183)
// CHECK:STDOUT: !192 = !{null, !98}
// CHECK:STDOUT: !193 = !DISubroutineType(types: !192)
// CHECK:STDOUT: !194 = !DILocation(line: 66, column: 5, scope: !183)
// CHECK:STDOUT: !195 = !{!184}
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.UInt.e1be0ef58f3b95bf.Core:ImplicitAs.eb0d44803ca5688c.Core.4788fa0aeb5440c9", scope: null, file: !164, line: 88, type: !111, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !204)
// CHECK:STDOUT: !197 = !DILocalVariable(arg: 1, scope: !196, type: !100)
// CHECK:STDOUT: !202 = !DILocation(line: 89, column: 12, scope: !196)
// CHECK:STDOUT: !203 = !DILocation(line: 89, column: 5, scope: !196)
// CHECK:STDOUT: !204 = !{!197}
// CHECK:STDOUT: !205 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.ca1ac10d3fc7c1a8", scope: null, file: !152, line: 59, type: !11, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !212)
// CHECK:STDOUT: !206 = !DILocalVariable(arg: 1, scope: !205, type: !6)
// CHECK:STDOUT: !211 = !DILocation(line: 59, column: 28, scope: !205)
// CHECK:STDOUT: !212 = !{!206}
// CHECK:STDOUT: !213 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !214 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1e1622744908c1f2", scope: null, file: !213, line: 32, type: !161, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !220)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 1, scope: !214, type: !6)
// CHECK:STDOUT: !219 = !DILocation(line: 32, column: 1, scope: !214)
// CHECK:STDOUT: !220 = !{!215}
// CHECK:STDOUT: !221 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.UInt.e1be0ef58f3b95bf.Core:FromUInt.f5af272546a63e61.3fa2aa02d99af68f.Core.10bb50015a363a63", scope: null, file: !164, line: 72, type: !105, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !233)
// CHECK:STDOUT: !222 = !DILocalVariable(arg: 1, scope: !221, type: !96)
// CHECK:STDOUT: !226 = !DILocation(line: 74, column: 17, scope: !221)
// CHECK:STDOUT: !227 = !{!96, !96}
// CHECK:STDOUT: !228 = !DISubroutineType(types: !227)
// CHECK:STDOUT: !229 = !DILocation(line: 74, column: 12, scope: !221)
// CHECK:STDOUT: !230 = !{null, !96}
// CHECK:STDOUT: !231 = !DISubroutineType(types: !230)
// CHECK:STDOUT: !232 = !DILocation(line: 74, column: 5, scope: !221)
// CHECK:STDOUT: !233 = !{!222}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Int.e1be0ef58f3b95bf.Core:FromUInt.e9faf9c17f548ef3.3fa2aa02d99af68f.Core.e45a26840c84668e", scope: null, file: !164, line: 80, type: !107, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !242)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 1, scope: !234, type: !96)
// CHECK:STDOUT: !239 = !DILocation(line: 82, column: 17, scope: !234)
// CHECK:STDOUT: !240 = !DILocation(line: 82, column: 12, scope: !234)
// CHECK:STDOUT: !241 = !DILocation(line: 82, column: 5, scope: !234)
// CHECK:STDOUT: !242 = !{!235}
// CHECK:STDOUT: !243 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.044c7d430ddd4fd6", scope: null, file: !152, line: 59, type: !190, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !250)
// CHECK:STDOUT: !244 = !DILocalVariable(arg: 1, scope: !243, type: !98)
// CHECK:STDOUT: !249 = !DILocation(line: 59, column: 28, scope: !243)
// CHECK:STDOUT: !250 = !{!244}
// CHECK:STDOUT: !251 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d54b7051c862c2f3", scope: null, file: !213, line: 32, type: !193, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !257)
// CHECK:STDOUT: !252 = !DILocalVariable(arg: 1, scope: !251, type: !98)
// CHECK:STDOUT: !256 = !DILocation(line: 32, column: 1, scope: !251)
// CHECK:STDOUT: !257 = !{!252}
// CHECK:STDOUT: !258 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.UInt.e1be0ef58f3b95bf.Core:FromUInt.f5af272546a63e61.3fa2aa02d99af68f.Core.3a83e4ed81681ea7", scope: null, file: !164, line: 72, type: !111, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !270)
// CHECK:STDOUT: !259 = !DILocalVariable(arg: 1, scope: !258, type: !100)
// CHECK:STDOUT: !263 = !DILocation(line: 74, column: 17, scope: !258)
// CHECK:STDOUT: !264 = !{!100, !100}
// CHECK:STDOUT: !265 = !DISubroutineType(types: !264)
// CHECK:STDOUT: !266 = !DILocation(line: 74, column: 12, scope: !258)
// CHECK:STDOUT: !267 = !{null, !100}
// CHECK:STDOUT: !268 = !DISubroutineType(types: !267)
// CHECK:STDOUT: !269 = !DILocation(line: 74, column: 5, scope: !258)
// CHECK:STDOUT: !270 = !{!259}
// CHECK:STDOUT: !271 = distinct !DISubprogram(name: "AsUInt", linkageName: "_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.ca1ac10d3fc7c1a8", scope: null, file: !164, line: 60, type: !228, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !278)
// CHECK:STDOUT: !272 = !DILocalVariable(arg: 1, scope: !271, type: !96)
// CHECK:STDOUT: !277 = !DILocation(line: 60, column: 29, scope: !271)
// CHECK:STDOUT: !278 = !{!272}
// CHECK:STDOUT: !279 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a9048e6b08d58b27", scope: null, file: !213, line: 32, type: !231, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !285)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 1, scope: !279, type: !96)
// CHECK:STDOUT: !284 = !DILocation(line: 32, column: 1, scope: !279)
// CHECK:STDOUT: !285 = !{!280}
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "AsUInt", linkageName: "_CAsUInt.UInt.e1be0ef58f3b95bf.Core:AnyUInt.f4c78449bc7c2c72.Core.044c7d430ddd4fd6", scope: null, file: !164, line: 60, type: !265, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !293)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !100)
// CHECK:STDOUT: !292 = !DILocation(line: 60, column: 29, scope: !286)
// CHECK:STDOUT: !293 = !{!287}
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.463d701248038e46", scope: null, file: !213, line: 32, type: !268, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !300)
// CHECK:STDOUT: !295 = !DILocalVariable(arg: 1, scope: !294, type: !100)
// CHECK:STDOUT: !299 = !DILocation(line: 32, column: 1, scope: !294)
// CHECK:STDOUT: !300 = !{!295}
// CHECK:STDOUT:
