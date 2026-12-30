// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/initialize.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/initialize.carbon

// --- return_param_tuple.carbon
library "[[@TEST_NAME]]";

fn Id[template T: type](p: T) -> T {
  return p;
}

fn Use(t: (i32, i32)) -> (i32, i32) {
  return Id(t);
}

// --- return_tuple.carbon
library "[[@TEST_NAME]]";

fn Dup[template T: type](x: T) -> (T, T) {
  return (x, x);
}

fn Use() -> (i32, i32) {
  return Dup(4 as i32);
}

// --- class_method_return_tuple.carbon
library "[[@TEST_NAME]]";

class H(template T: type) {
  var a: T;
  fn Both(self) -> (T, T) { return (self.a, self.a); }
}

fn Use(h: H(i32)) -> (i32, i32) {
  return h.Both();
}

// --- return_tuple_of_call.carbon
library "[[@TEST_NAME]]";

fn Pair[template T: type](x: T) -> (T, T) {
  return (x, x);
}

fn G[template T: type](x: T) -> ((T, T), i32) {
  return (Pair(x), 1);
}

fn Use() -> ((i32, i32), i32) {
  return G(3 as i32);
}

// --- let_class_value_of_call.carbon
library "[[@TEST_NAME]]";

class C {
  var a: (i32, i32);
  var b: i32;
}

fn Pair[template T: type](x: T) -> (T, T) {
  return (x, x);
}

fn G[template T: type](x: T) -> i32 {
  let c: C = {.a = Pair(x), .b = 1};
  return c.a.0 + c.a.1 + c.b;
}

fn Use() -> i32 {
  return G(3 as i32);
}

// --- return_struct_convert.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> {.a: i64} {
  return x;
}

fn Use(s: {.a: i32}) -> {.a: i64} {
  return F(s);
}

// --- var_with_destructor.carbon
library "[[@TEST_NAME]]";

class D {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 10}; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn F[template T: type](x: T) -> i32 {
  var unused y: T = x;
  return 0;
}

fn Use(d: D) -> i32 {
  return F(d);
}

// --- destructure_param.carbon
library "[[@TEST_NAME]]";

fn Sum[template T: type](p: T) -> i32 {
  let (a: i32, b: i32) = p;
  return a + b;
}

fn Use(t: (i32, i32)) -> i32 {
  return Sum(t);
}

// --- return_tuple_constant_element.carbon
library "[[@TEST_NAME]]";

fn M[template T: type](x: T) -> (T, T) {
  return (x, 1);
}

fn Use() -> (i32, i32) {
  return M(4 as i32);
}

// --- return_struct_constant_field.carbon
library "[[@TEST_NAME]]";

fn M[template T: type](x: T) -> {.a: T, .b: T} {
  return {.a = x, .b = 2};
}

fn Use() -> {.a: i32, .b: i32} {
  return M(4 as i32);
}

// --- return_array_constant_element.carbon
library "[[@TEST_NAME]]";

fn M[template T: type](x: T) -> array(T, 2) {
  return (x, 3);
}

fn Use() -> array(i32, 2) {
  return M(4 as i32);
}

// --- var_tuple_constant_element.carbon
library "[[@TEST_NAME]]";

fn M[template T: type](x: T) -> (T, T) {
  var p: (T, T) = (x, 1);
  return p;
}

fn Use() -> (i32, i32) {
  return M(4 as i32);
}

// --- assign_tuple_constant_element.carbon
library "[[@TEST_NAME]]";

fn M[template T: type](x: T, y: T) -> (T, T) {
  var t: (T, T) = (x, y);
  t = (x, 1);
  return t;
}

fn Use() -> (i32, i32) {
  return M(4 as i32, 9 as i32);
}

// --- return_nested_constant_element.carbon
library "[[@TEST_NAME]]";

fn M[template T: type](x: T) -> ((T, T), T) {
  return ((x, 2), 3);
}

fn Use() -> ((i32, i32), i32) {
  return M(4 as i32);
}

// --- template_value_element.carbon
library "[[@TEST_NAME]]";

fn M(template N: i32, x: i32) -> (i32, i32) {
  return (N, x);
}

fn Use() -> (i32, i32) {
  return M(3, 4);
}

// --- return_class_constant_field.carbon
library "[[@TEST_NAME]]";

class P(T: type) {
  var a: T;
  var b: T;
}

fn M[template T: type](x: T) -> P(T) {
  return {.a = x, .b = 1};
}

fn Use() -> P(i32) {
  return M(4 as i32);
}

// --- var_class_constant_field.carbon
library "[[@TEST_NAME]]";

class P(T: type) {
  var a: T;
  var b: T;
}

fn M[template T: type](x: T) -> T {
  var p: P(T) = {.a = x, .b = 2};
  return p.b;
}

fn Use() -> i32 {
  return M(4 as i32);
}

// --- return_tuple_of_associated_type.carbon
library "[[@TEST_NAME]]";

interface Container {
  let Elem: type;
  fn Get(self) -> Elem;
}

class Ints {
  var n: i32;
  impl as Container where .Elem = i32 {
    fn Get(self) -> i32 { return self.n; }
  }
}

fn F[template T: Container](x: T) -> (T.Elem, i32) {
  return (x.Get(), 5);
}

fn Use(n: Ints) -> (i32, i32) {
  return F(n);
}

// --- var_tuple_of_associated_type.carbon
library "[[@TEST_NAME]]";

interface Container {
  let Elem: type;
}

class Ints {
  impl as Container where .Elem = i32 {}
}

fn G[template T: Container](unused x: T) -> i32 {
  var t: (T.Elem, i32) = (4, 5);
  return t.1;
}

fn Use(n: Ints) -> i32 {
  return G(n);
}

// --- var_class_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn M(template N: i32, x: i32) -> i32 {
  var c: Arr(N) = {.a = (x, 2, 3), .n = N};
  return c.n;
}

fn Use() -> i32 {
  return M(3, 1);
}

// --- return_class_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn M(template N: i32, x: i32) -> Arr(N) {
  return {.a = (4, x, 6), .n = N};
}

fn Use() -> Arr(3) {
  return M(3, 5);
}

// --- var_struct_of_class_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn M(template N: i32, x: i32) -> i32 {
  var s: {.c: Arr(N), .d: i32} = {.c = {.a = (x, 2, 3), .n = N}, .d = x};
  return s.d;
}

fn Use() -> i32 {
  return M(3, 1);
}

// --- var_tuple_of_class_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn M(template N: i32, x: i32) -> i32 {
  var t: (Arr(N), i32) = ({.a = (1, 2, x), .n = N}, x);
  return t.1;
}

fn Use() -> i32 {
  return M(3, 1);
}

// --- var_array_of_class_with_dependent_array_bound.carbon
library "[[@TEST_NAME]]";

class Arr(template N: i32) {
  var a: array(i32, N);
  var n: i32;
}

fn M(template N: i32, x: i32) -> i32 {
  var v: array(Arr(N), 2) = ({.a = (x, 2, 3), .n = N}, {.a = (4, 5, 6), .n = x});
  return v[1].n;
}

fn Use() -> i32 {
  return M(3, 1);
}

// --- let_class_value_with_template_value_field.carbon
library "[[@TEST_NAME]]";

class P(template N: i32) {
  var a: i32;
  var b: i32;
}

fn M(template N: i32, x: i32) -> i32 {
  let p: P(N) = {.a = x, .b = N};
  return p.a;
}

fn Use() -> i32 {
  return M(3, 1);
}

// --- let_class_value_with_field_default.carbon
library "[[@TEST_NAME]]";

class Box(T: type) {
  var item: i32;
  var n: i32 = 5;
}

fn Get[template T: type](unused x: T) -> i32 {
  let b: Box(T) = {.item = 4};
  return b.item + b.n;
}

fn Use() -> i32 {
  return Get(3 as i32);
}

// --- let_class_value_with_field_default_from_template_value.carbon
library "[[@TEST_NAME]]";

class C {
  var a: i32;
  var b: i32 = 5;
}

fn G(template N: i32) -> i32 {
  let c: C = {.a = N};
  return c.a + c.b;
}

fn Use() -> i32 {
  return G(3);
}

// --- var_class_template_associated_field.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32;
}

fn G[template T: HasItem](unused x: T) -> i32 {
  var b: Box(T) = {.item = 4, .n = 5};
  return b.n;
}

fn Use(h: Holder) -> i32 {
  return G(h);
}

// --- return_class_template_associated_field.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32;
}

fn G[template T: HasItem](unused x: T, y: i32) -> Box(T) {
  return {.item = y, .n = 5};
}

fn Use(h: Holder) -> Box(Holder) {
  return G(h, 4);
}

// --- class_template_factory_associated_field.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32;

  fn Make(item: T.Item) -> Box(T) {
    return {.item = item, .n = 5};
  }
}

fn Use() -> Box(Holder) {
  return Box(Holder).Make(4);
}

// --- class_template_associated_pointer_field.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class PtrBox(template T: HasItem) {
  var p: T.Item*;
  var n: i32;
}

fn G[template T: HasItem](unused x: T, p: T.Item*) -> i32 {
  var b: PtrBox(T) = {.p = p, .n = 5};
  return b.n;
}

fn Use(h: Holder, p: i32*) -> i32 {
  return G(h, p);
}

// --- nested_class_template_computed_argument.carbon
library "[[@TEST_NAME]]";

class Inner(template N: i32) {
  var a: i32;
}

class Outer(template M: i32) {
  var c: Inner(M + 1);
}

fn G(template M: i32) -> i32 {
  var o: Outer(M) = {.c = {.a = 4}};
  return o.c.a;
}

fn Use() -> i32 {
  return G(2);
}

// --- assign_nested_class_template_computed_argument.carbon
library "[[@TEST_NAME]]";

class Inner(template N: i32) {
  var a: i32;
}

class Outer(template M: i32) {
  var c: Inner(M + 1);
}

fn G(template M: i32, x: i32) -> i32 {
  var o: Outer(M) = {.c = {.a = 4}};
  o = {.c = {.a = x}};
  return o.c.a;
}

fn Use() -> i32 {
  return G(2, 6);
}

// --- var_class_template_field_of_class_of_associated_pointer.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Tag(U: type) {
  var x: i32;
}

class D(template T: HasItem) {
  var c: Tag(T.Item*);
  var k: i32;
}

fn G[template T: HasItem](unused t: T) -> i32 {
  var d: D(T) = {.c = {.x = 1}, .k = 2};
  return d.c.x + d.k;
}

fn Use(h: Holder) -> i32 {
  return G(h);
}

// --- var_class_template_field_of_class_of_associated_struct.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Tag(U: type) {
  var x: i32;
}

class D(template T: HasItem) {
  var c: Tag({.a: T.Item});
  var k: i32;
}

fn G[template T: HasItem](unused t: T) -> i32 {
  var d: D(T) = {.c = {.x = 1}, .k = 2};
  return d.c.x + d.k;
}

fn Use(h: Holder) -> i32 {
  return G(h);
}


// --- var_class_template_literal_with_associated_field_default.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32 = 5;
}

fn G[template T: HasItem](unused x: T) -> i32 {
  var b: Box(T) = {.item = 4};
  return b.n;
}

fn Use(h: Holder) -> i32 {
  return G(h);
}

// --- let_class_template_value_with_associated_field_default.carbon
library "[[@TEST_NAME]]";

interface HasItem {
  let Item: type;
}

class Holder {
  impl as HasItem where .Item = i32 {}
}

class Box(template T: HasItem) {
  var item: T.Item;
  var n: i32 = 5;
}

fn G[template T: HasItem](unused x: T) -> i32 {
  let b: Box(T) = {.item = 4};
  return b.n;
}

fn Use(h: Holder) -> i32 {
  return G(h);
}

// --- var_class_template_literal_with_produced_field_default.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N + 1;
}

fn Make(template N: i32) -> i32 {
  var d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(3);
}

// --- let_class_template_value_with_type_parameter_field_default.carbon
library "[[@TEST_NAME]]";

class D(template T: type) {
  var a: i32;
  var k: T = 7;
}

fn Make(template T: type) -> i32 {
  let d: D(T) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(i32);
}

// --- let_class_value_of_nested_literal_with_field_default.carbon
library "[[@TEST_NAME]]";

class Inner {
  var a: i32;
  var b: i32 = 2;
}

class Outer {
  var inner: Inner;
}

fn G(template N: i32) -> i32 {
  let o: Outer = {.inner = {.a = N}};
  return o.inner.a + o.inner.b;
}

fn Use() -> i32 {
  return G(3);
}


// --- let_class_template_value_with_parameter_field_default.carbon
library "[[@TEST_NAME]]";

class D(template N: i32) {
  var a: i32;
  var k: i32 = N;
}

fn Make(template N: i32) -> i32 {
  let d: D(N) = {.a = 4};
  return d.a + d.k;
}

fn Use() -> i32 {
  return Make(3);
}

// --- call_argument_in_two_specifics.carbon
library "[[@TEST_NAME]]";

class Item {
  var a: i32;
  var b: i32;
}
fn Make() -> Item;

class Holder {
  var item: Item;
  var n: i32;
}
fn Take(h: Holder);

class Number {
  var v: i32;
  impl as Core.ImplicitAs(i32) {
    fn Convert(self) -> i32 { return self.v; }
  }
}

fn Call[template T: type](x: T) {
  Take({.item = Make(), .n = x});
}

fn Use(n: i32, m: Number) {
  Call(n);
  Call(m);
}

// --- constant_object.carbon
library "[[@TEST_NAME]]";

class Item {
  impl as Core.DestroyImpl { fn Op(ref self); }
}

class Holder {
  var n: i32;
  var item: Item;
}
fn Take(h: Holder);
fn TakeVar(var h: Holder);

// Each argument is an object that is destroyed, although it has a constant
// value.
fn Call(template N: i32) {
  Take({.n = N, .item = {}} as Holder);
  TakeVar({.n = N, .item = {}} as Holder);
}

fn Use() {
  Call(3);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_param_tuple.carbon'
// CHECK:STDOUT: source_filename = "return_param_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %t) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CId.Main.21463f880400c67f(ptr %return, ptr %t), !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CId.Main.21463f880400c67f(ptr sret({ i32, i32 }) %return, ptr %p) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.52b.tuple.elem = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !24
// CHECK:STDOUT:   %tuple.elem0.52b.tuple.elem.load = load i32, ptr %tuple.elem0.52b.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem0.08d.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !24
// CHECK:STDOUT:   store i32 %tuple.elem0.52b.tuple.elem.load, ptr %tuple.elem0.08d.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.25d.tuple.elem = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.25d.tuple.elem.load = load i32, ptr %tuple.elem1.25d.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.7d4.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !24
// CHECK:STDOUT:   store i32 %tuple.elem1.25d.tuple.elem.load, ptr %tuple.elem1.7d4.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "return_param_tuple.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !16 = !DILocation(line: 8, column: 10, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 8, column: 3, scope: !10)
// CHECK:STDOUT: !18 = !{!11}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Main.21463f880400c67f", scope: null, file: !4, line: 3, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 4, column: 10, scope: !19)
// CHECK:STDOUT: !25 = !DILocation(line: 4, column: 3, scope: !19)
// CHECK:STDOUT: !26 = !{!20}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple.carbon'
// CHECK:STDOUT: source_filename = "return_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDup.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !45
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !45
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !45
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !45
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!28}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !27 = !DIFile(filename: "return_tuple.carbon", directory: "")
// CHECK:STDOUT: !28 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !27, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !27, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !28)
// CHECK:STDOUT: !34 = !DILocation(line: 8, column: 10, scope: !31)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !DILocation(line: 8, column: 3, scope: !31)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.55456748a8a2eb70", scope: null, file: !27, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !47)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !6)
// CHECK:STDOUT: !45 = !DILocation(line: 4, column: 10, scope: !38)
// CHECK:STDOUT: !46 = !DILocation(line: 4, column: 3, scope: !38)
// CHECK:STDOUT: !47 = !{!39}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_method_return_tuple.carbon'
// CHECK:STDOUT: source_filename = "class_method_return_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %h) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CBoth.H.Main.55456748a8a2eb70(ptr %return, ptr %h), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.H.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.60d510.2.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !63
// CHECK:STDOUT:   %.9219c8.2 = load i32, ptr %.60d510.2.a, align 4, !dbg !63
// CHECK:STDOUT:   %.60d510.1.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !64
// CHECK:STDOUT:   %.9219c8.1 = load i32, ptr %.60d510.1.a, align 4, !dbg !64
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !65
// CHECK:STDOUT:   store i32 %.9219c8.2, ptr %tuple.elem0.tuple.elem, align 4, !dbg !65
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !65
// CHECK:STDOUT:   store i32 %.9219c8.1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !65
// CHECK:STDOUT:   ret void, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!49}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !48 = !DIFile(filename: "class_method_return_tuple.carbon", directory: "")
// CHECK:STDOUT: !49 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !48, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !48, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !57)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !7)
// CHECK:STDOUT: !55 = !DILocation(line: 9, column: 10, scope: !50)
// CHECK:STDOUT: !56 = !DILocation(line: 9, column: 3, scope: !50)
// CHECK:STDOUT: !57 = !{!51}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.H.Main.55456748a8a2eb70", scope: null, file: !48, line: 5, type: !9, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !67)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !7)
// CHECK:STDOUT: !63 = !DILocation(line: 5, column: 37, scope: !58)
// CHECK:STDOUT: !64 = !DILocation(line: 5, column: 45, scope: !58)
// CHECK:STDOUT: !65 = !DILocation(line: 5, column: 36, scope: !58)
// CHECK:STDOUT: !66 = !DILocation(line: 5, column: 29, scope: !58)
// CHECK:STDOUT: !67 = !{!59}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_of_call.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_of_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Main.55456748a8a2eb70(ptr %return, i32 3), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.55456748a8a2eb70(ptr sret({ { i32, i32 }, i32 }) %return, i32 %x) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.404.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !82
// CHECK:STDOUT:   call void @_CPair.Main.55456748a8a2eb70(ptr %tuple.elem0.404.tuple.elem, i32 %x), !dbg !81
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !82
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPair.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.a48.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !92
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.a48.tuple.elem, align 4, !dbg !92
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !92
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !92
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!69}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !68 = !DIFile(filename: "return_tuple_of_call.carbon", directory: "")
// CHECK:STDOUT: !69 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !68, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !68, line: 11, type: !30, spFlags: DISPFlagDefinition, unit: !69)
// CHECK:STDOUT: !73 = !DILocation(line: 12, column: 10, scope: !70)
// CHECK:STDOUT: !74 = !DILocation(line: 12, column: 3, scope: !70)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.55456748a8a2eb70", scope: null, file: !68, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !69, retainedNodes: !84)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !6)
// CHECK:STDOUT: !81 = !DILocation(line: 8, column: 11, scope: !75)
// CHECK:STDOUT: !82 = !DILocation(line: 8, column: 10, scope: !75)
// CHECK:STDOUT: !83 = !DILocation(line: 8, column: 3, scope: !75)
// CHECK:STDOUT: !84 = !{!76}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Pair", linkageName: "_CPair.Main.55456748a8a2eb70", scope: null, file: !68, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !69, retainedNodes: !94)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !6)
// CHECK:STDOUT: !92 = !DILocation(line: 4, column: 10, scope: !85)
// CHECK:STDOUT: !93 = !DILocation(line: 4, column: 3, scope: !85)
// CHECK:STDOUT: !94 = !{!86}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_of_call.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_of_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.55456748a8a2eb70(i32 3), !dbg !102
// CHECK:STDOUT:   ret i32 %G.call, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.55456748a8a2eb70(i32 %x) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d.temp = alloca { { i32, i32 }, i32 }, align 4, !dbg !113
// CHECK:STDOUT:   %tuple.loc14_11 = alloca { i32, i32 }, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.loc14_19 = alloca { i32, i32 }, align 4, !dbg !117
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d.temp), !dbg !113
// CHECK:STDOUT:   %.e62.a = getelementptr inbounds nuw i8, ptr %.29d.temp, i64 0, !dbg !113
// CHECK:STDOUT:   call void @_CPair.Main.55456748a8a2eb70(ptr %.e62.a, i32 %x), !dbg !112
// CHECK:STDOUT:   %.195.b = getelementptr inbounds nuw i8, ptr %.29d.temp, i64 8, !dbg !113
// CHECK:STDOUT:   store i32 1, ptr %.195.b, align 4, !dbg !113
// CHECK:STDOUT:   %.loc14_11.1.a = getelementptr inbounds nuw i8, ptr %.29d.temp, i64 0, !dbg !116
// CHECK:STDOUT:   %tuple.elem0.loc14_11.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_11.1.a, i64 0, !dbg !116
// CHECK:STDOUT:   %.loc14_11.2 = load i32, ptr %tuple.elem0.loc14_11.tuple.elem, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.elem1.loc14_11.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_11.1.a, i64 4, !dbg !116
// CHECK:STDOUT:   %.loc14_11.3 = load i32, ptr %tuple.elem1.loc14_11.tuple.elem, align 4, !dbg !116
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc14_11), !dbg !116
// CHECK:STDOUT:   %tuple.loc14_111 = getelementptr inbounds nuw i8, ptr %tuple.loc14_11, i64 0, !dbg !116
// CHECK:STDOUT:   store i32 %.loc14_11.2, ptr %tuple.loc14_111, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.loc14_112 = getelementptr inbounds nuw i8, ptr %tuple.loc14_11, i64 4, !dbg !116
// CHECK:STDOUT:   store i32 %.loc14_11.3, ptr %tuple.loc14_112, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.elem0.loc14_13.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.loc14_11, i64 0, !dbg !116
// CHECK:STDOUT:   %tuple.elem0.loc14_13.tuple.elem.load = load i32, ptr %tuple.elem0.loc14_13.tuple.elem, align 4, !dbg !116
// CHECK:STDOUT:   %.loc14_19.1.a = getelementptr inbounds nuw i8, ptr %.29d.temp, i64 0, !dbg !117
// CHECK:STDOUT:   %tuple.elem0.loc14_19.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_19.1.a, i64 0, !dbg !117
// CHECK:STDOUT:   %.loc14_19.2 = load i32, ptr %tuple.elem0.loc14_19.tuple.elem, align 4, !dbg !117
// CHECK:STDOUT:   %tuple.elem1.loc14_19.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_19.1.a, i64 4, !dbg !117
// CHECK:STDOUT:   %.loc14_19.3 = load i32, ptr %tuple.elem1.loc14_19.tuple.elem, align 4, !dbg !117
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc14_19), !dbg !117
// CHECK:STDOUT:   %tuple.loc14_193 = getelementptr inbounds nuw i8, ptr %tuple.loc14_19, i64 0, !dbg !117
// CHECK:STDOUT:   store i32 %.loc14_19.2, ptr %tuple.loc14_193, align 4, !dbg !117
// CHECK:STDOUT:   %tuple.loc14_194 = getelementptr inbounds nuw i8, ptr %tuple.loc14_19, i64 4, !dbg !117
// CHECK:STDOUT:   store i32 %.loc14_19.3, ptr %tuple.loc14_194, align 4, !dbg !117
// CHECK:STDOUT:   %tuple.elem1.loc14_21.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.loc14_19, i64 4, !dbg !117
// CHECK:STDOUT:   %tuple.elem1.loc14_21.tuple.elem.load = load i32, ptr %tuple.elem1.loc14_21.tuple.elem, align 4, !dbg !117
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc14_16 = add i32 %tuple.elem0.loc14_13.tuple.elem.load, %tuple.elem1.loc14_21.tuple.elem.load, !dbg !116
// CHECK:STDOUT:   %.loc14_27.1.b = getelementptr inbounds nuw i8, ptr %.29d.temp, i64 8, !dbg !118
// CHECK:STDOUT:   %.loc14_27.2 = load i32, ptr %.loc14_27.1.b, align 4, !dbg !118
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc14_24 = add i32 %Int.as.AddWith.impl.Op.call.loc14_16, %.loc14_27.2, !dbg !116
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc14_24, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPair.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !128
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !128
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !128
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !128
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!96}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !95 = !DIFile(filename: "let_class_value_of_call.carbon", directory: "")
// CHECK:STDOUT: !96 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !95, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !95, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !96)
// CHECK:STDOUT: !102 = !DILocation(line: 18, column: 10, scope: !99)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !DILocation(line: 18, column: 3, scope: !99)
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.55456748a8a2eb70", scope: null, file: !95, line: 12, type: !104, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !120)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !6)
// CHECK:STDOUT: !112 = !DILocation(line: 13, column: 20, scope: !106)
// CHECK:STDOUT: !113 = !DILocation(line: 13, column: 14, scope: !106)
// CHECK:STDOUT: !116 = !DILocation(line: 14, column: 10, scope: !106)
// CHECK:STDOUT: !117 = !DILocation(line: 14, column: 18, scope: !106)
// CHECK:STDOUT: !118 = !DILocation(line: 14, column: 26, scope: !106)
// CHECK:STDOUT: !119 = !DILocation(line: 14, column: 3, scope: !106)
// CHECK:STDOUT: !120 = !{!107}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Pair", linkageName: "_CPair.Main.55456748a8a2eb70", scope: null, file: !95, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !130)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !6)
// CHECK:STDOUT: !128 = !DILocation(line: 9, column: 10, scope: !121)
// CHECK:STDOUT: !129 = !DILocation(line: 9, column: 3, scope: !121)
// CHECK:STDOUT: !130 = !{!122}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_struct_convert.carbon'
// CHECK:STDOUT: source_filename = "return_struct_convert.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define { i64 } @_CUse.Main({ i32 } %s) #0 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call { i64 } @_CF.Main.9489abf6b21a0a30({ i32 } %s), !dbg !140
// CHECK:STDOUT:   ret { i64 } %F.call, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr { i64 } @_CF.Main.9489abf6b21a0a30({ i32 } %x) #0 !dbg !143 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.247.a = extractvalue { i32 } %x, 0, !dbg !148
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9"(i32 %.247.a), !dbg !148
// CHECK:STDOUT:   %.d71.struct.init = insertvalue { i64 } poison, i64 %From.as_type.as.ImplicitAs.impl.Convert.call, 0, !dbg !148
// CHECK:STDOUT:   ret { i64 } %.d71.struct.init, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9"(i32 %self) #0 !dbg !154 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !159
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !159
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !159
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !159
// CHECK:STDOUT:   %3 = sext i32 %2 to i64, !dbg !160
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !159
// CHECK:STDOUT:   ret i64 %3, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !165 {
// CHECK:STDOUT:   ret i32 %self, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !174 {
// CHECK:STDOUT:   ret void, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!132}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !131 = !DIFile(filename: "return_struct_convert.carbon", directory: "")
// CHECK:STDOUT: !132 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !131, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !133 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !131, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !142)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !7)
// CHECK:STDOUT: !140 = !DILocation(line: 8, column: 10, scope: !134)
// CHECK:STDOUT: !141 = !DILocation(line: 8, column: 3, scope: !134)
// CHECK:STDOUT: !142 = !{!135}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.9489abf6b21a0a30", scope: null, file: !131, line: 3, type: !9, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !152)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !7)
// CHECK:STDOUT: !148 = !DILocation(line: 4, column: 10, scope: !143)
// CHECK:STDOUT: !149 = !DILocation(line: 4, column: 3, scope: !143)
// CHECK:STDOUT: !150 = !{!133, !6}
// CHECK:STDOUT: !151 = !DISubroutineType(types: !150)
// CHECK:STDOUT: !152 = !{!144}
// CHECK:STDOUT: !153 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9", scope: null, file: !153, line: 64, type: !151, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !164)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !6)
// CHECK:STDOUT: !159 = !DILocation(line: 66, column: 17, scope: !154)
// CHECK:STDOUT: !160 = !DILocation(line: 66, column: 12, scope: !154)
// CHECK:STDOUT: !161 = !{null, !6}
// CHECK:STDOUT: !162 = !DISubroutineType(types: !161)
// CHECK:STDOUT: !163 = !DILocation(line: 66, column: 5, scope: !154)
// CHECK:STDOUT: !164 = !{!155}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !153, line: 59, type: !104, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !172)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !6)
// CHECK:STDOUT: !171 = !DILocation(line: 59, column: 28, scope: !165)
// CHECK:STDOUT: !172 = !{!166}
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !173, line: 32, type: !162, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !180)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !6)
// CHECK:STDOUT: !179 = !DILocation(line: 32, column: 1, scope: !174)
// CHECK:STDOUT: !180 = !{!175}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_with_destructor.carbon'
// CHECK:STDOUT: source_filename = "var_with_destructor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !187 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !192
// CHECK:STDOUT:   %.loc6_44.2 = load i32, ptr %.loc6_44.1.n, align 4, !dbg !192
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_44.2, 10, !dbg !192
// CHECK:STDOUT:   %.loc6_51.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !193
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc6_51.2.n, align 4, !dbg !193
// CHECK:STDOUT:   ret void, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !196 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %d) #0 !dbg !201 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.931317eeae6ffe17(ptr %d), !dbg !207
// CHECK:STDOUT:   ret i32 %F.call, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.931317eeae6ffe17(ptr %x) #0 !dbg !210 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %y.var = alloca { i32 }, align 4, !dbg !215
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !215
// CHECK:STDOUT:   call void @"_COp.D.Main:Copy.Core"(ptr %y.var, ptr %x), !dbg !216
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.340eaccac037a4a9(ptr %y.var), !dbg !215
// CHECK:STDOUT:   ret i32 0, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.340eaccac037a4a9(ptr %t) #0 !dbg !220 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !223
// CHECK:STDOUT:   ret void, !dbg !225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!182}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !181 = !DIFile(filename: "var_with_destructor.carbon", directory: "")
// CHECK:STDOUT: !182 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !181, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !187 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:Copy.Core", scope: null, file: !181, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !182, retainedNodes: !195)
// CHECK:STDOUT: !188 = !DILocalVariable(arg: 1, scope: !187, type: !7)
// CHECK:STDOUT: !192 = !DILocation(line: 6, column: 40, scope: !187)
// CHECK:STDOUT: !193 = !DILocation(line: 6, column: 34, scope: !187)
// CHECK:STDOUT: !194 = !DILocation(line: 6, column: 27, scope: !187)
// CHECK:STDOUT: !195 = !{!188}
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:DestroyImpl.Core", scope: null, file: !181, line: 9, type: !184, spFlags: DISPFlagDefinition, unit: !182, retainedNodes: !200)
// CHECK:STDOUT: !197 = !DILocalVariable(arg: 1, scope: !196, type: !7)
// CHECK:STDOUT: !199 = !DILocation(line: 9, column: 5, scope: !196)
// CHECK:STDOUT: !200 = !{!197}
// CHECK:STDOUT: !201 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !181, line: 18, type: !186, spFlags: DISPFlagDefinition, unit: !182, retainedNodes: !209)
// CHECK:STDOUT: !202 = !DILocalVariable(arg: 1, scope: !201, type: !7)
// CHECK:STDOUT: !207 = !DILocation(line: 19, column: 10, scope: !201)
// CHECK:STDOUT: !208 = !DILocation(line: 19, column: 3, scope: !201)
// CHECK:STDOUT: !209 = !{!202}
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.931317eeae6ffe17", scope: null, file: !181, line: 13, type: !186, spFlags: DISPFlagDefinition, unit: !182, retainedNodes: !219)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !7)
// CHECK:STDOUT: !215 = !DILocation(line: 14, column: 3, scope: !210)
// CHECK:STDOUT: !216 = !DILocation(line: 14, column: 21, scope: !210)
// CHECK:STDOUT: !218 = !DILocation(line: 15, column: 3, scope: !210)
// CHECK:STDOUT: !219 = !{!211}
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.340eaccac037a4a9", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !182, retainedNodes: !226)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !7)
// CHECK:STDOUT: !223 = !DILocation(line: 33, column: 5, scope: !220)
// CHECK:STDOUT: !225 = !DILocation(line: 32, column: 1, scope: !220)
// CHECK:STDOUT: !226 = !{!221}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destructure_param.carbon'
// CHECK:STDOUT: source_filename = "destructure_param.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %t) #0 !dbg !229 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i32 @_CSum.Main.21463f880400c67f(ptr %t), !dbg !235
// CHECK:STDOUT:   ret i32 %Sum.call, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSum.Main.21463f880400c67f(ptr %p) #0 !dbg !238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !243
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem0.loc4_26.1.tuple.elem, align 4, !dbg !243
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !243
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem1.loc4_26.1.tuple.elem, align 4, !dbg !243
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %tuple.elem0.loc4_26.1.tuple.elem.load, %tuple.elem1.loc4_26.1.tuple.elem.load, !dbg !248
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !250
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!228}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !227 = !DIFile(filename: "destructure_param.carbon", directory: "")
// CHECK:STDOUT: !228 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !227, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !227, line: 8, type: !186, spFlags: DISPFlagDefinition, unit: !228, retainedNodes: !237)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 1, scope: !229, type: !7)
// CHECK:STDOUT: !235 = !DILocation(line: 9, column: 10, scope: !229)
// CHECK:STDOUT: !236 = !DILocation(line: 9, column: 3, scope: !229)
// CHECK:STDOUT: !237 = !{!230}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.21463f880400c67f", scope: null, file: !227, line: 3, type: !186, spFlags: DISPFlagDefinition, unit: !228, retainedNodes: !251)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !7)
// CHECK:STDOUT: !243 = !DILocation(line: 4, column: 26, scope: !238)
// CHECK:STDOUT: !248 = !DILocation(line: 5, column: 10, scope: !238)
// CHECK:STDOUT: !250 = !DILocation(line: 5, column: 3, scope: !238)
// CHECK:STDOUT: !251 = !{!239}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !257
// CHECK:STDOUT:   ret void, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !259 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !265
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !265
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !265
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !265
// CHECK:STDOUT:   ret void, !dbg !266
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!253}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !252 = !DIFile(filename: "return_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !253 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !252, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !252, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !253)
// CHECK:STDOUT: !257 = !DILocation(line: 8, column: 10, scope: !254)
// CHECK:STDOUT: !258 = !DILocation(line: 8, column: 3, scope: !254)
// CHECK:STDOUT: !259 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !252, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !253, retainedNodes: !267)
// CHECK:STDOUT: !260 = !DILocalVariable(arg: 1, scope: !259, type: !6)
// CHECK:STDOUT: !265 = !DILocation(line: 4, column: 10, scope: !259)
// CHECK:STDOUT: !266 = !DILocation(line: 4, column: 3, scope: !259)
// CHECK:STDOUT: !267 = !{!260}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_struct_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_struct_constant_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !270 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !273
// CHECK:STDOUT:   ret void, !dbg !274
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !275 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.60d.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !281
// CHECK:STDOUT:   store i32 %x, ptr %.60d.a, align 4, !dbg !281
// CHECK:STDOUT:   %.76e.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !281
// CHECK:STDOUT:   store i32 2, ptr %.76e.b, align 4, !dbg !281
// CHECK:STDOUT:   ret void, !dbg !282
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!269}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !268 = !DIFile(filename: "return_struct_constant_field.carbon", directory: "")
// CHECK:STDOUT: !269 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !268, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !268, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !269)
// CHECK:STDOUT: !273 = !DILocation(line: 8, column: 10, scope: !270)
// CHECK:STDOUT: !274 = !DILocation(line: 8, column: 3, scope: !270)
// CHECK:STDOUT: !275 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !268, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !283)
// CHECK:STDOUT: !276 = !DILocalVariable(arg: 1, scope: !275, type: !6)
// CHECK:STDOUT: !281 = !DILocation(line: 4, column: 10, scope: !275)
// CHECK:STDOUT: !282 = !DILocation(line: 4, column: 3, scope: !275)
// CHECK:STDOUT: !283 = !{!276}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_array_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_array_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret([2 x i32]) %return) #0 !dbg !286 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !289
// CHECK:STDOUT:   ret void, !dbg !290
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret([2 x i32]) %return, i32 %x) #0 !dbg !291 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.60e.array.index = getelementptr inbounds i8, ptr %return, i64 0, !dbg !297
// CHECK:STDOUT:   store i32 %x, ptr %.60e.array.index, align 4, !dbg !297
// CHECK:STDOUT:   %.974.array.index = getelementptr inbounds i8, ptr %return, i64 4, !dbg !297
// CHECK:STDOUT:   store i32 3, ptr %.974.array.index, align 4, !dbg !297
// CHECK:STDOUT:   ret void, !dbg !298
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!285}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !284 = !DIFile(filename: "return_array_constant_element.carbon", directory: "")
// CHECK:STDOUT: !285 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !284, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !284, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !285)
// CHECK:STDOUT: !289 = !DILocation(line: 8, column: 10, scope: !286)
// CHECK:STDOUT: !290 = !DILocation(line: 8, column: 3, scope: !286)
// CHECK:STDOUT: !291 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !284, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !285, retainedNodes: !299)
// CHECK:STDOUT: !292 = !DILocalVariable(arg: 1, scope: !291, type: !6)
// CHECK:STDOUT: !297 = !DILocation(line: 4, column: 10, scope: !291)
// CHECK:STDOUT: !298 = !DILocation(line: 4, column: 3, scope: !291)
// CHECK:STDOUT: !299 = !{!292}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !302 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !305
// CHECK:STDOUT:   ret void, !dbg !306
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !307 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !312
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !312
// CHECK:STDOUT:   %tuple.elem0.a6b.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !314
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.a6b.tuple.elem, align 4, !dbg !314
// CHECK:STDOUT:   %tuple.elem1.30b.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !314
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.30b.tuple.elem, align 4, !dbg !314
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !316
// CHECK:STDOUT:   %.8db = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !316
// CHECK:STDOUT:   %tuple.elem0.a48.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !316
// CHECK:STDOUT:   store i32 %.8db, ptr %tuple.elem0.a48.tuple.elem, align 4, !dbg !316
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !316
// CHECK:STDOUT:   %.688 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !316
// CHECK:STDOUT:   %tuple.elem1.ee9.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !316
// CHECK:STDOUT:   store i32 %.688, ptr %tuple.elem1.ee9.tuple.elem, align 4, !dbg !316
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %p.var), !dbg !312
// CHECK:STDOUT:   ret void, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t) #0 !dbg !319 {
// CHECK:STDOUT:   ret void, !dbg !324
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!301}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !300 = !DIFile(filename: "var_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !301 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !300, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !302 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !300, line: 8, type: !30, spFlags: DISPFlagDefinition, unit: !301)
// CHECK:STDOUT: !305 = !DILocation(line: 9, column: 10, scope: !302)
// CHECK:STDOUT: !306 = !DILocation(line: 9, column: 3, scope: !302)
// CHECK:STDOUT: !307 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !300, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !301, retainedNodes: !318)
// CHECK:STDOUT: !308 = !DILocalVariable(arg: 1, scope: !307, type: !6)
// CHECK:STDOUT: !312 = !DILocation(line: 4, column: 3, scope: !307)
// CHECK:STDOUT: !314 = !DILocation(line: 4, column: 19, scope: !307)
// CHECK:STDOUT: !316 = !DILocation(line: 5, column: 10, scope: !307)
// CHECK:STDOUT: !317 = !DILocation(line: 5, column: 3, scope: !307)
// CHECK:STDOUT: !318 = !{!308}
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15c9dcf53f38f780", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !301, retainedNodes: !325)
// CHECK:STDOUT: !320 = !DILocalVariable(arg: 1, scope: !319, type: !7)
// CHECK:STDOUT: !324 = !DILocation(line: 32, column: 1, scope: !319)
// CHECK:STDOUT: !325 = !{!320}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "assign_tuple_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !328 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4, i32 9), !dbg !331
// CHECK:STDOUT:   ret void, !dbg !334
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x, i32 %y) #0 !dbg !335 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !342
// CHECK:STDOUT:   %.417.assign.temp = alloca { i32, i32 }, align 4, !dbg !347
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !342
// CHECK:STDOUT:   %tuple.elem0.9ef.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !345
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.9ef.tuple.elem, align 4, !dbg !345
// CHECK:STDOUT:   %tuple.elem1.a4e.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !345
// CHECK:STDOUT:   store i32 %y, ptr %tuple.elem1.a4e.tuple.elem, align 4, !dbg !345
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.417.assign.temp), !dbg !347
// CHECK:STDOUT:   %tuple.elem0.4a1.tuple.elem = getelementptr inbounds nuw i8, ptr %.417.assign.temp, i64 0, !dbg !349
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.4a1.tuple.elem, align 4, !dbg !349
// CHECK:STDOUT:   %tuple.elem1.3f8.tuple.elem = getelementptr inbounds nuw i8, ptr %.417.assign.temp, i64 4, !dbg !349
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.3f8.tuple.elem, align 4, !dbg !349
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 %.417.assign.temp, i64 8, i1 false), !dbg !347
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !350
// CHECK:STDOUT:   %.350 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !350
// CHECK:STDOUT:   %tuple.elem0.387.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !350
// CHECK:STDOUT:   store i32 %.350, ptr %tuple.elem0.387.tuple.elem, align 4, !dbg !350
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !350
// CHECK:STDOUT:   %.124 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !350
// CHECK:STDOUT:   %tuple.elem1.612.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !350
// CHECK:STDOUT:   store i32 %.124, ptr %tuple.elem1.612.tuple.elem, align 4, !dbg !350
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t.var), !dbg !342
// CHECK:STDOUT:   ret void, !dbg !351
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t) #0 !dbg !353 {
// CHECK:STDOUT:   ret void, !dbg !358
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!327}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !326 = !DIFile(filename: "assign_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !327 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !326, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !328 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !326, line: 9, type: !30, spFlags: DISPFlagDefinition, unit: !327)
// CHECK:STDOUT: !331 = !DILocation(line: 10, column: 10, scope: !328)
// CHECK:STDOUT: !332 = !{!7, !6, !6}
// CHECK:STDOUT: !333 = !DISubroutineType(types: !332)
// CHECK:STDOUT: !334 = !DILocation(line: 10, column: 3, scope: !328)
// CHECK:STDOUT: !335 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !326, line: 3, type: !333, spFlags: DISPFlagDefinition, unit: !327, retainedNodes: !352)
// CHECK:STDOUT: !336 = !DILocalVariable(arg: 1, scope: !335, type: !6)
// CHECK:STDOUT: !337 = !DILocalVariable(arg: 2, scope: !335, type: !6)
// CHECK:STDOUT: !342 = !DILocation(line: 4, column: 3, scope: !335)
// CHECK:STDOUT: !345 = !DILocation(line: 4, column: 19, scope: !335)
// CHECK:STDOUT: !347 = !DILocation(line: 5, column: 3, scope: !335)
// CHECK:STDOUT: !349 = !DILocation(line: 5, column: 7, scope: !335)
// CHECK:STDOUT: !350 = !DILocation(line: 6, column: 10, scope: !335)
// CHECK:STDOUT: !351 = !DILocation(line: 6, column: 3, scope: !335)
// CHECK:STDOUT: !352 = !{!336, !337}
// CHECK:STDOUT: !353 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15c9dcf53f38f780", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !327, retainedNodes: !359)
// CHECK:STDOUT: !354 = !DILocalVariable(arg: 1, scope: !353, type: !7)
// CHECK:STDOUT: !358 = !DILocation(line: 32, column: 1, scope: !353)
// CHECK:STDOUT: !359 = !{!354}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_nested_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_nested_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !362 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !365
// CHECK:STDOUT:   ret void, !dbg !366
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ { i32, i32 }, i32 }) %return, i32 %x) #0 !dbg !367 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.a50d84.2.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !374
// CHECK:STDOUT:   %tuple.elem0.b07.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.a50d84.2.tuple.elem, i64 0, !dbg !373
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.b07.tuple.elem, align 4, !dbg !373
// CHECK:STDOUT:   %tuple.elem0.a50d84.1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !374
// CHECK:STDOUT:   %tuple.elem1.529.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.a50d84.1.tuple.elem, i64 4, !dbg !373
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !374
// CHECK:STDOUT:   store i32 2, ptr %tuple.elem1.529.tuple.elem, align 4, !dbg !373
// CHECK:STDOUT:   %tuple.elem1.af4.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !374
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem1.af4.tuple.elem, align 4, !dbg !374
// CHECK:STDOUT:   ret void, !dbg !375
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!361}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !360 = !DIFile(filename: "return_nested_constant_element.carbon", directory: "")
// CHECK:STDOUT: !361 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !360, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !362 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !360, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !361)
// CHECK:STDOUT: !365 = !DILocation(line: 8, column: 10, scope: !362)
// CHECK:STDOUT: !366 = !DILocation(line: 8, column: 3, scope: !362)
// CHECK:STDOUT: !367 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !360, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !361, retainedNodes: !376)
// CHECK:STDOUT: !368 = !DILocalVariable(arg: 1, scope: !367, type: !6)
// CHECK:STDOUT: !373 = !DILocation(line: 4, column: 11, scope: !367)
// CHECK:STDOUT: !374 = !DILocation(line: 4, column: 10, scope: !367)
// CHECK:STDOUT: !375 = !DILocation(line: 4, column: 3, scope: !367)
// CHECK:STDOUT: !376 = !{!368}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_value_element.carbon'
// CHECK:STDOUT: source_filename = "template_value_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !379 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 4), !dbg !382
// CHECK:STDOUT:   ret void, !dbg !383
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !384 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !390
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !390
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !390
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem0.tuple.elem, align 4, !dbg !390
// CHECK:STDOUT:   ret void, !dbg !391
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!378}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !377 = !DIFile(filename: "template_value_element.carbon", directory: "")
// CHECK:STDOUT: !378 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !377, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !379 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !377, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !378)
// CHECK:STDOUT: !382 = !DILocation(line: 8, column: 10, scope: !379)
// CHECK:STDOUT: !383 = !DILocation(line: 8, column: 3, scope: !379)
// CHECK:STDOUT: !384 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !377, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !378, retainedNodes: !392)
// CHECK:STDOUT: !385 = !DILocalVariable(arg: 1, scope: !384, type: !6)
// CHECK:STDOUT: !390 = !DILocation(line: 4, column: 10, scope: !384)
// CHECK:STDOUT: !391 = !DILocation(line: 4, column: 3, scope: !384)
// CHECK:STDOUT: !392 = !{!385}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_constant_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !395 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !398
// CHECK:STDOUT:   ret void, !dbg !399
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !400 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.455b.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !406
// CHECK:STDOUT:   store i32 %x, ptr %.455b.a, align 4, !dbg !406
// CHECK:STDOUT:   %.4d4.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !406
// CHECK:STDOUT:   store i32 1, ptr %.4d4.b, align 4, !dbg !406
// CHECK:STDOUT:   ret void, !dbg !407
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!394}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !393 = !DIFile(filename: "return_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !394 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !393, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !395 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !393, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !394)
// CHECK:STDOUT: !398 = !DILocation(line: 13, column: 10, scope: !395)
// CHECK:STDOUT: !399 = !DILocation(line: 13, column: 3, scope: !395)
// CHECK:STDOUT: !400 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !393, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !394, retainedNodes: !408)
// CHECK:STDOUT: !401 = !DILocalVariable(arg: 1, scope: !400, type: !6)
// CHECK:STDOUT: !406 = !DILocation(line: 9, column: 10, scope: !400)
// CHECK:STDOUT: !407 = !DILocation(line: 9, column: 3, scope: !400)
// CHECK:STDOUT: !408 = !{!401}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_constant_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !411 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.55456748a8a2eb70(i32 4), !dbg !414
// CHECK:STDOUT:   ret i32 %M.call, !dbg !415
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.55456748a8a2eb70(i32 %x) #0 !dbg !416 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !421
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !421
// CHECK:STDOUT:   %.24e.a = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !423
// CHECK:STDOUT:   store i32 %x, ptr %.24e.a, align 4, !dbg !423
// CHECK:STDOUT:   %.5aa.b = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !423
// CHECK:STDOUT:   store i32 2, ptr %.5aa.b, align 4, !dbg !423
// CHECK:STDOUT:   %.44342.b = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !425
// CHECK:STDOUT:   %.700 = load i32, ptr %.44342.b, align 4, !dbg !425
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b7a9325e0fb8fc5b(ptr %p.var), !dbg !421
// CHECK:STDOUT:   ret i32 %.700, !dbg !426
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b7a9325e0fb8fc5b(ptr %t) #0 !dbg !428 {
// CHECK:STDOUT:   ret void, !dbg !433
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!410}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !409 = !DIFile(filename: "var_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !410 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !409, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !411 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !409, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !410)
// CHECK:STDOUT: !414 = !DILocation(line: 14, column: 10, scope: !411)
// CHECK:STDOUT: !415 = !DILocation(line: 14, column: 3, scope: !411)
// CHECK:STDOUT: !416 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !409, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !410, retainedNodes: !427)
// CHECK:STDOUT: !417 = !DILocalVariable(arg: 1, scope: !416, type: !6)
// CHECK:STDOUT: !421 = !DILocation(line: 9, column: 3, scope: !416)
// CHECK:STDOUT: !423 = !DILocation(line: 9, column: 17, scope: !416)
// CHECK:STDOUT: !425 = !DILocation(line: 10, column: 10, scope: !416)
// CHECK:STDOUT: !426 = !DILocation(line: 10, column: 3, scope: !416)
// CHECK:STDOUT: !427 = !{!417}
// CHECK:STDOUT: !428 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b7a9325e0fb8fc5b", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !410, retainedNodes: !434)
// CHECK:STDOUT: !429 = !DILocalVariable(arg: 1, scope: !428, type: !7)
// CHECK:STDOUT: !433 = !DILocation(line: 32, column: 1, scope: !428)
// CHECK:STDOUT: !434 = !{!429}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_of_associated_type.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Ints.Main:Container.Main"(ptr %self) #0 !dbg !437 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_38.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !442
// CHECK:STDOUT:   %.loc11_38.2 = load i32, ptr %.loc11_38.1.n, align 4, !dbg !442
// CHECK:STDOUT:   ret i32 %.loc11_38.2, !dbg !443
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %n) #0 !dbg !445 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.affb86d742fa9b06(ptr %return, ptr %n), !dbg !451
// CHECK:STDOUT:   ret void, !dbg !452
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.affb86d742fa9b06(ptr sret({ i32, i32 }) %return, ptr %x) #0 !dbg !454 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Ints.as.Container.impl.Get.call = call i32 @"_CGet.Ints.Main:Container.Main"(ptr %x), !dbg !459
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !460
// CHECK:STDOUT:   store i32 %Ints.as.Container.impl.Get.call, ptr %tuple.elem0.tuple.elem, align 4, !dbg !460
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !460
// CHECK:STDOUT:   store i32 5, ptr %tuple.elem1.tuple.elem, align 4, !dbg !460
// CHECK:STDOUT:   ret void, !dbg !461
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!436}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !435 = !DIFile(filename: "return_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !436 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !435, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !437 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Ints.Main:Container.Main", scope: null, file: !435, line: 11, type: !186, spFlags: DISPFlagDefinition, unit: !436, retainedNodes: !444)
// CHECK:STDOUT: !438 = !DILocalVariable(arg: 1, scope: !437, type: !7)
// CHECK:STDOUT: !442 = !DILocation(line: 11, column: 34, scope: !437)
// CHECK:STDOUT: !443 = !DILocation(line: 11, column: 27, scope: !437)
// CHECK:STDOUT: !444 = !{!438}
// CHECK:STDOUT: !445 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !435, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !436, retainedNodes: !453)
// CHECK:STDOUT: !446 = !DILocalVariable(arg: 1, scope: !445, type: !7)
// CHECK:STDOUT: !451 = !DILocation(line: 20, column: 10, scope: !445)
// CHECK:STDOUT: !452 = !DILocation(line: 20, column: 3, scope: !445)
// CHECK:STDOUT: !453 = !{!446}
// CHECK:STDOUT: !454 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.affb86d742fa9b06", scope: null, file: !435, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !436, retainedNodes: !462)
// CHECK:STDOUT: !455 = !DILocalVariable(arg: 1, scope: !454, type: !7)
// CHECK:STDOUT: !459 = !DILocation(line: 16, column: 11, scope: !454)
// CHECK:STDOUT: !460 = !DILocation(line: 16, column: 10, scope: !454)
// CHECK:STDOUT: !461 = !DILocation(line: 16, column: 3, scope: !454)
// CHECK:STDOUT: !462 = !{!455}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_associated_type.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc12_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %n) #0 !dbg !465 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.affb86d742fa9b06(ptr %n), !dbg !471
// CHECK:STDOUT:   ret i32 %G.call, !dbg !472
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.affb86d742fa9b06(ptr %x) #0 !dbg !474 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !479
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !479
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !480
// CHECK:STDOUT:   %tuple.elem1.loc12.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !480
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 @tuple.a84.loc12_3.1, i64 8, i1 false), !dbg !479
// CHECK:STDOUT:   %tuple.elem1.loc13.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !482
// CHECK:STDOUT:   %.loc13 = load i32, ptr %tuple.elem1.loc13.tuple.elem, align 4, !dbg !482
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.71c509cee7c3bcc3(ptr %t.var), !dbg !479
// CHECK:STDOUT:   ret i32 %.loc13, !dbg !483
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.71c509cee7c3bcc3(ptr %t) #0 !dbg !485 {
// CHECK:STDOUT:   ret void, !dbg !490
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!464}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !463 = !DIFile(filename: "var_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !464 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !463, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !465 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !463, line: 16, type: !186, spFlags: DISPFlagDefinition, unit: !464, retainedNodes: !473)
// CHECK:STDOUT: !466 = !DILocalVariable(arg: 1, scope: !465, type: !7)
// CHECK:STDOUT: !471 = !DILocation(line: 17, column: 10, scope: !465)
// CHECK:STDOUT: !472 = !DILocation(line: 17, column: 3, scope: !465)
// CHECK:STDOUT: !473 = !{!466}
// CHECK:STDOUT: !474 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.affb86d742fa9b06", scope: null, file: !463, line: 11, type: !186, spFlags: DISPFlagDefinition, unit: !464, retainedNodes: !484)
// CHECK:STDOUT: !475 = !DILocalVariable(arg: 1, scope: !474, type: !7)
// CHECK:STDOUT: !479 = !DILocation(line: 12, column: 3, scope: !474)
// CHECK:STDOUT: !480 = !DILocation(line: 12, column: 26, scope: !474)
// CHECK:STDOUT: !482 = !DILocation(line: 13, column: 10, scope: !474)
// CHECK:STDOUT: !483 = !DILocation(line: 13, column: 3, scope: !474)
// CHECK:STDOUT: !484 = !{!475}
// CHECK:STDOUT: !485 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.71c509cee7c3bcc3", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !464, retainedNodes: !491)
// CHECK:STDOUT: !486 = !DILocalVariable(arg: 1, scope: !485, type: !7)
// CHECK:STDOUT: !490 = !DILocation(line: 32, column: 1, scope: !485)
// CHECK:STDOUT: !491 = !{!486}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !494 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !497
// CHECK:STDOUT:   ret i32 %M.call, !dbg !498
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !499 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { [3 x i32], i32 }, align 4, !dbg !504
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !504
// CHECK:STDOUT:   %.c0d.a = getelementptr inbounds nuw i8, ptr %c.var, i64 0, !dbg !507
// CHECK:STDOUT:   %.13a.array.index = getelementptr inbounds i8, ptr %.c0d.a, i64 0, !dbg !506
// CHECK:STDOUT:   store i32 %x, ptr %.13a.array.index, align 4, !dbg !506
// CHECK:STDOUT:   %.272.array.index = getelementptr inbounds i8, ptr %.c0d.a, i64 4, !dbg !506
// CHECK:STDOUT:   %.024.array.index = getelementptr inbounds i8, ptr %.c0d.a, i64 8, !dbg !506
// CHECK:STDOUT:   store i32 2, ptr %.272.array.index, align 4, !dbg !506
// CHECK:STDOUT:   store i32 3, ptr %.024.array.index, align 4, !dbg !506
// CHECK:STDOUT:   %.ce1.n = getelementptr inbounds nuw i8, ptr %c.var, i64 12, !dbg !507
// CHECK:STDOUT:   store i32 3, ptr %.ce1.n, align 4, !dbg !507
// CHECK:STDOUT:   %.94f.n = getelementptr inbounds nuw i8, ptr %c.var, i64 12, !dbg !509
// CHECK:STDOUT:   %.402 = load i32, ptr %.94f.n, align 4, !dbg !509
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.af2e79c75b41983f(ptr %c.var), !dbg !504
// CHECK:STDOUT:   ret i32 %.402, !dbg !510
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.af2e79c75b41983f(ptr %t) #0 !dbg !512 {
// CHECK:STDOUT:   ret void, !dbg !517
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!493}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !492 = !DIFile(filename: "var_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !493 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !492, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !494 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !492, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !493)
// CHECK:STDOUT: !497 = !DILocation(line: 14, column: 10, scope: !494)
// CHECK:STDOUT: !498 = !DILocation(line: 14, column: 3, scope: !494)
// CHECK:STDOUT: !499 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !492, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !493, retainedNodes: !511)
// CHECK:STDOUT: !500 = !DILocalVariable(arg: 1, scope: !499, type: !6)
// CHECK:STDOUT: !504 = !DILocation(line: 9, column: 3, scope: !499)
// CHECK:STDOUT: !506 = !DILocation(line: 9, column: 25, scope: !499)
// CHECK:STDOUT: !507 = !DILocation(line: 9, column: 19, scope: !499)
// CHECK:STDOUT: !509 = !DILocation(line: 10, column: 10, scope: !499)
// CHECK:STDOUT: !510 = !DILocation(line: 10, column: 3, scope: !499)
// CHECK:STDOUT: !511 = !{!500}
// CHECK:STDOUT: !512 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.af2e79c75b41983f", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !493, retainedNodes: !518)
// CHECK:STDOUT: !513 = !DILocalVariable(arg: 1, scope: !512, type: !7)
// CHECK:STDOUT: !517 = !DILocation(line: 32, column: 1, scope: !512)
// CHECK:STDOUT: !518 = !{!513}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "return_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ [3 x i32], i32 }) %return) #0 !dbg !521 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 5), !dbg !524
// CHECK:STDOUT:   ret void, !dbg !525
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ [3 x i32], i32 }) %return, i32 %x) #0 !dbg !526 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.352.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !533
// CHECK:STDOUT:   %.9371a.array.index = getelementptr inbounds i8, ptr %.352.a, i64 0, !dbg !532
// CHECK:STDOUT:   %.0ae.array.index = getelementptr inbounds i8, ptr %.352.a, i64 4, !dbg !532
// CHECK:STDOUT:   store i32 %x, ptr %.0ae.array.index, align 4, !dbg !532
// CHECK:STDOUT:   %.823.array.index = getelementptr inbounds i8, ptr %.352.a, i64 8, !dbg !532
// CHECK:STDOUT:   store i32 4, ptr %.9371a.array.index, align 4, !dbg !532
// CHECK:STDOUT:   store i32 6, ptr %.823.array.index, align 4, !dbg !532
// CHECK:STDOUT:   %.88e.n = getelementptr inbounds nuw i8, ptr %return, i64 12, !dbg !533
// CHECK:STDOUT:   store i32 3, ptr %.88e.n, align 4, !dbg !533
// CHECK:STDOUT:   ret void, !dbg !534
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!520}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !519 = !DIFile(filename: "return_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !520 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !519, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !521 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !519, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !520)
// CHECK:STDOUT: !524 = !DILocation(line: 13, column: 10, scope: !521)
// CHECK:STDOUT: !525 = !DILocation(line: 13, column: 3, scope: !521)
// CHECK:STDOUT: !526 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !519, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !520, retainedNodes: !535)
// CHECK:STDOUT: !527 = !DILocalVariable(arg: 1, scope: !526, type: !6)
// CHECK:STDOUT: !532 = !DILocation(line: 9, column: 16, scope: !526)
// CHECK:STDOUT: !533 = !DILocation(line: 9, column: 10, scope: !526)
// CHECK:STDOUT: !534 = !DILocation(line: 9, column: 3, scope: !526)
// CHECK:STDOUT: !535 = !{!527}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_struct_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_struct_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !538 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !541
// CHECK:STDOUT:   ret i32 %M.call, !dbg !542
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !543 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !548
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !548
// CHECK:STDOUT:   %.d2a.c = getelementptr inbounds nuw i8, ptr %s.var, i64 0, !dbg !553
// CHECK:STDOUT:   %.084.a = getelementptr inbounds nuw i8, ptr %.d2a.c, i64 0, !dbg !551
// CHECK:STDOUT:   %.f53.array.index = getelementptr inbounds i8, ptr %.084.a, i64 0, !dbg !550
// CHECK:STDOUT:   store i32 %x, ptr %.f53.array.index, align 4, !dbg !550
// CHECK:STDOUT:   %.3f3.array.index = getelementptr inbounds i8, ptr %.084.a, i64 4, !dbg !550
// CHECK:STDOUT:   %.375.array.index = getelementptr inbounds i8, ptr %.084.a, i64 8, !dbg !550
// CHECK:STDOUT:   store i32 2, ptr %.3f3.array.index, align 4, !dbg !550
// CHECK:STDOUT:   store i32 3, ptr %.375.array.index, align 4, !dbg !550
// CHECK:STDOUT:   %.60a.n = getelementptr inbounds nuw i8, ptr %.d2a.c, i64 12, !dbg !551
// CHECK:STDOUT:   store i32 3, ptr %.60a.n, align 4, !dbg !551
// CHECK:STDOUT:   %.loc9_72.3.d = getelementptr inbounds nuw i8, ptr %s.var, i64 16, !dbg !553
// CHECK:STDOUT:   store i32 %x, ptr %.loc9_72.3.d, align 4, !dbg !553
// CHECK:STDOUT:   %.bd9.d = getelementptr inbounds nuw i8, ptr %s.var, i64 16, !dbg !555
// CHECK:STDOUT:   %.454 = load i32, ptr %.bd9.d, align 4, !dbg !555
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.dd758749afe6c9e4(ptr %s.var), !dbg !548
// CHECK:STDOUT:   ret i32 %.454, !dbg !556
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.dd758749afe6c9e4(ptr %t) #0 !dbg !558 {
// CHECK:STDOUT:   ret void, !dbg !563
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!537}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !536 = !DIFile(filename: "var_struct_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !537 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !536, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !538 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !536, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !537)
// CHECK:STDOUT: !541 = !DILocation(line: 14, column: 10, scope: !538)
// CHECK:STDOUT: !542 = !DILocation(line: 14, column: 3, scope: !538)
// CHECK:STDOUT: !543 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !536, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !537, retainedNodes: !557)
// CHECK:STDOUT: !544 = !DILocalVariable(arg: 1, scope: !543, type: !6)
// CHECK:STDOUT: !548 = !DILocation(line: 9, column: 3, scope: !543)
// CHECK:STDOUT: !550 = !DILocation(line: 9, column: 46, scope: !543)
// CHECK:STDOUT: !551 = !DILocation(line: 9, column: 40, scope: !543)
// CHECK:STDOUT: !553 = !DILocation(line: 9, column: 34, scope: !543)
// CHECK:STDOUT: !555 = !DILocation(line: 10, column: 10, scope: !543)
// CHECK:STDOUT: !556 = !DILocation(line: 10, column: 3, scope: !543)
// CHECK:STDOUT: !557 = !{!544}
// CHECK:STDOUT: !558 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.dd758749afe6c9e4", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !537, retainedNodes: !564)
// CHECK:STDOUT: !559 = !DILocalVariable(arg: 1, scope: !558, type: !7)
// CHECK:STDOUT: !563 = !DILocation(line: 32, column: 1, scope: !558)
// CHECK:STDOUT: !564 = !{!559}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !567 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !570
// CHECK:STDOUT:   ret i32 %M.call, !dbg !571
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !572 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !577
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !577
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !582
// CHECK:STDOUT:   %.6cc.a = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 0, !dbg !580
// CHECK:STDOUT:   %.031.array.index = getelementptr inbounds i8, ptr %.6cc.a, i64 0, !dbg !579
// CHECK:STDOUT:   %.e7a.array.index = getelementptr inbounds i8, ptr %.6cc.a, i64 4, !dbg !579
// CHECK:STDOUT:   %.7cc.array.index = getelementptr inbounds i8, ptr %.6cc.a, i64 8, !dbg !579
// CHECK:STDOUT:   store i32 %x, ptr %.7cc.array.index, align 4, !dbg !579
// CHECK:STDOUT:   store i32 1, ptr %.031.array.index, align 4, !dbg !579
// CHECK:STDOUT:   store i32 2, ptr %.e7a.array.index, align 4, !dbg !579
// CHECK:STDOUT:   %.ece.n = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 12, !dbg !580
// CHECK:STDOUT:   store i32 3, ptr %.ece.n, align 4, !dbg !580
// CHECK:STDOUT:   %tuple.elem1.loc9.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 16, !dbg !582
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.loc9.tuple.elem, align 4, !dbg !582
// CHECK:STDOUT:   %tuple.elem1.loc10.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 16, !dbg !584
// CHECK:STDOUT:   %.loc10 = load i32, ptr %tuple.elem1.loc10.tuple.elem, align 4, !dbg !584
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.05bef0150439ed3f(ptr %t.var), !dbg !577
// CHECK:STDOUT:   ret i32 %.loc10, !dbg !585
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.05bef0150439ed3f(ptr %t) #0 !dbg !587 {
// CHECK:STDOUT:   ret void, !dbg !592
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!566}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !565 = !DIFile(filename: "var_tuple_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !566 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !565, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !567 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !565, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !566)
// CHECK:STDOUT: !570 = !DILocation(line: 14, column: 10, scope: !567)
// CHECK:STDOUT: !571 = !DILocation(line: 14, column: 3, scope: !567)
// CHECK:STDOUT: !572 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !565, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !566, retainedNodes: !586)
// CHECK:STDOUT: !573 = !DILocalVariable(arg: 1, scope: !572, type: !6)
// CHECK:STDOUT: !577 = !DILocation(line: 9, column: 3, scope: !572)
// CHECK:STDOUT: !579 = !DILocation(line: 9, column: 33, scope: !572)
// CHECK:STDOUT: !580 = !DILocation(line: 9, column: 27, scope: !572)
// CHECK:STDOUT: !582 = !DILocation(line: 9, column: 26, scope: !572)
// CHECK:STDOUT: !584 = !DILocation(line: 10, column: 10, scope: !572)
// CHECK:STDOUT: !585 = !DILocation(line: 10, column: 3, scope: !572)
// CHECK:STDOUT: !586 = !{!573}
// CHECK:STDOUT: !587 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.05bef0150439ed3f", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !566, retainedNodes: !593)
// CHECK:STDOUT: !588 = !DILocalVariable(arg: 1, scope: !587, type: !7)
// CHECK:STDOUT: !592 = !DILocation(line: 32, column: 1, scope: !587)
// CHECK:STDOUT: !593 = !{!588}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_array_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_array_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.d3a = internal constant [3 x i32] [i32 4, i32 5, i32 6]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !596 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !599
// CHECK:STDOUT:   ret i32 %M.call, !dbg !600
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !601 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [2 x { [3 x i32], i32 }], align 4, !dbg !606
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !606
// CHECK:STDOUT:   %.d37.array.index = getelementptr inbounds i8, ptr %v.var, i64 0, !dbg !612
// CHECK:STDOUT:   %.f12.a = getelementptr inbounds nuw i8, ptr %.d37.array.index, i64 0, !dbg !609
// CHECK:STDOUT:   %.323.array.index = getelementptr inbounds i8, ptr %.f12.a, i64 0, !dbg !608
// CHECK:STDOUT:   store i32 %x, ptr %.323.array.index, align 4, !dbg !608
// CHECK:STDOUT:   %.699.array.index = getelementptr inbounds i8, ptr %.f12.a, i64 4, !dbg !608
// CHECK:STDOUT:   %.4d7.array.index = getelementptr inbounds i8, ptr %.f12.a, i64 8, !dbg !608
// CHECK:STDOUT:   store i32 2, ptr %.699.array.index, align 4, !dbg !608
// CHECK:STDOUT:   store i32 3, ptr %.4d7.array.index, align 4, !dbg !608
// CHECK:STDOUT:   %.b3e.n = getelementptr inbounds nuw i8, ptr %.d37.array.index, i64 12, !dbg !609
// CHECK:STDOUT:   store i32 3, ptr %.b3e.n, align 4, !dbg !609
// CHECK:STDOUT:   %.ad7.array.index = getelementptr inbounds i8, ptr %v.var, i64 16, !dbg !612
// CHECK:STDOUT:   %.afa.a = getelementptr inbounds nuw i8, ptr %.ad7.array.index, i64 0, !dbg !611
// CHECK:STDOUT:   %.a2a.array.index = getelementptr inbounds i8, ptr %.afa.a, i64 0, !dbg !613
// CHECK:STDOUT:   %.682.array.index = getelementptr inbounds i8, ptr %.afa.a, i64 4, !dbg !613
// CHECK:STDOUT:   %.f7f.array.index = getelementptr inbounds i8, ptr %.afa.a, i64 8, !dbg !613
// CHECK:STDOUT:   %.0b0.n = getelementptr inbounds nuw i8, ptr %.ad7.array.index, i64 12, !dbg !611
// CHECK:STDOUT:   store i32 %x, ptr %.0b0.n, align 4, !dbg !611
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.afa.a, ptr align 4 @array.d3a, i64 12, i1 false), !dbg !611
// CHECK:STDOUT:   %.aa9.array.index = getelementptr inbounds i8, ptr %v.var, i64 16, !dbg !615
// CHECK:STDOUT:   %.676.n = getelementptr inbounds nuw i8, ptr %.aa9.array.index, i64 12, !dbg !615
// CHECK:STDOUT:   %.ce9 = load i32, ptr %.676.n, align 4, !dbg !615
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab8720852b7b462d(ptr %v.var), !dbg !606
// CHECK:STDOUT:   ret i32 %.ce9, !dbg !616
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ab8720852b7b462d(ptr %t) #0 !dbg !618 {
// CHECK:STDOUT:   ret void, !dbg !623
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!595}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !594 = !DIFile(filename: "var_array_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !595 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !594, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !596 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !594, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !595)
// CHECK:STDOUT: !599 = !DILocation(line: 14, column: 10, scope: !596)
// CHECK:STDOUT: !600 = !DILocation(line: 14, column: 3, scope: !596)
// CHECK:STDOUT: !601 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !594, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !595, retainedNodes: !617)
// CHECK:STDOUT: !602 = !DILocalVariable(arg: 1, scope: !601, type: !6)
// CHECK:STDOUT: !606 = !DILocation(line: 9, column: 3, scope: !601)
// CHECK:STDOUT: !608 = !DILocation(line: 9, column: 36, scope: !601)
// CHECK:STDOUT: !609 = !DILocation(line: 9, column: 30, scope: !601)
// CHECK:STDOUT: !611 = !DILocation(line: 9, column: 56, scope: !601)
// CHECK:STDOUT: !612 = !DILocation(line: 9, column: 29, scope: !601)
// CHECK:STDOUT: !613 = !DILocation(line: 9, column: 62, scope: !601)
// CHECK:STDOUT: !615 = !DILocation(line: 10, column: 10, scope: !601)
// CHECK:STDOUT: !616 = !DILocation(line: 10, column: 3, scope: !601)
// CHECK:STDOUT: !617 = !{!602}
// CHECK:STDOUT: !618 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ab8720852b7b462d", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !595, retainedNodes: !624)
// CHECK:STDOUT: !619 = !DILocalVariable(arg: 1, scope: !618, type: !7)
// CHECK:STDOUT: !623 = !DILocation(line: 32, column: 1, scope: !618)
// CHECK:STDOUT: !624 = !{!619}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_template_value_field.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_template_value_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !627 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !630
// CHECK:STDOUT:   ret i32 %M.call, !dbg !631
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !632 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.232.temp = alloca { i32, i32 }, align 4, !dbg !638
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.232.temp), !dbg !638
// CHECK:STDOUT:   %.4b3.a = getelementptr inbounds nuw i8, ptr %.232.temp, i64 0, !dbg !638
// CHECK:STDOUT:   store i32 %x, ptr %.4b3.a, align 4, !dbg !638
// CHECK:STDOUT:   %.8b4.b = getelementptr inbounds nuw i8, ptr %.232.temp, i64 4, !dbg !638
// CHECK:STDOUT:   store i32 3, ptr %.8b4.b, align 4, !dbg !638
// CHECK:STDOUT:   %.54e.a = getelementptr inbounds nuw i8, ptr %.232.temp, i64 0, !dbg !641
// CHECK:STDOUT:   %.4be = load i32, ptr %.54e.a, align 4, !dbg !641
// CHECK:STDOUT:   ret i32 %.4be, !dbg !642
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!626}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !625 = !DIFile(filename: "let_class_value_with_template_value_field.carbon", directory: "")
// CHECK:STDOUT: !626 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !625, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !627 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !625, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !626)
// CHECK:STDOUT: !630 = !DILocation(line: 14, column: 10, scope: !627)
// CHECK:STDOUT: !631 = !DILocation(line: 14, column: 3, scope: !627)
// CHECK:STDOUT: !632 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !625, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !626, retainedNodes: !643)
// CHECK:STDOUT: !633 = !DILocalVariable(arg: 1, scope: !632, type: !6)
// CHECK:STDOUT: !638 = !DILocation(line: 9, column: 17, scope: !632)
// CHECK:STDOUT: !641 = !DILocation(line: 10, column: 10, scope: !632)
// CHECK:STDOUT: !642 = !DILocation(line: 10, column: 3, scope: !632)
// CHECK:STDOUT: !643 = !{!633}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @Box.val.634 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !646 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main.55456748a8a2eb70(i32 3), !dbg !649
// CHECK:STDOUT:   ret i32 %Get.call, !dbg !650
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Main.55456748a8a2eb70(i32 %x) #0 !dbg !651 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.ac9.temp = alloca { i32, i32 }, align 4, !dbg !656
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.ac9.temp), !dbg !656
// CHECK:STDOUT:   %.edf.item = getelementptr inbounds nuw i8, ptr %.ac9.temp, i64 0, !dbg !656
// CHECK:STDOUT:   %.180.n = getelementptr inbounds nuw i8, ptr %.ac9.temp, i64 4, !dbg !656
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.ac9.temp, ptr align 4 @Box.val.634, i64 8, i1 false), !dbg !656
// CHECK:STDOUT:   %.e04 = load i32, ptr @Box.val.634, align 4, !dbg !659
// CHECK:STDOUT:   %.560 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.634, i64 4), align 4, !dbg !660
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.e04, %.560, !dbg !659
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !661
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!645}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !644 = !DIFile(filename: "let_class_value_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !645 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !644, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !646 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !644, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !645)
// CHECK:STDOUT: !649 = !DILocation(line: 14, column: 10, scope: !646)
// CHECK:STDOUT: !650 = !DILocation(line: 14, column: 3, scope: !646)
// CHECK:STDOUT: !651 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.55456748a8a2eb70", scope: null, file: !644, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !645, retainedNodes: !662)
// CHECK:STDOUT: !652 = !DILocalVariable(arg: 1, scope: !651, type: !6)
// CHECK:STDOUT: !656 = !DILocation(line: 9, column: 19, scope: !651)
// CHECK:STDOUT: !659 = !DILocation(line: 10, column: 10, scope: !651)
// CHECK:STDOUT: !660 = !DILocation(line: 10, column: 19, scope: !651)
// CHECK:STDOUT: !661 = !DILocation(line: 10, column: 3, scope: !651)
// CHECK:STDOUT: !662 = !{!652}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_field_default_from_template_value.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_field_default_from_template_value.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.408 = internal constant { i32, i32 } { i32 3, i32 5 }
// CHECK:STDOUT: @C.val.408.loc9_21.8 = internal constant { i32, i32 } { i32 3, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !665 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !668
// CHECK:STDOUT:   ret i32 %G.call, !dbg !669
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !670 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.2.temp = alloca { i32, i32 }, align 4, !dbg !673
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_21.2.temp), !dbg !673
// CHECK:STDOUT:   %.loc9_21.3.a = getelementptr inbounds nuw i8, ptr %.loc9_21.2.temp, i64 0, !dbg !673
// CHECK:STDOUT:   %.e04.a = getelementptr inbounds nuw i8, ptr %.loc9_21.2.temp, i64 0, !dbg !673
// CHECK:STDOUT:   %.loc9_21.5.b = getelementptr inbounds nuw i8, ptr %.loc9_21.2.temp, i64 4, !dbg !673
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc9_21.2.temp, ptr align 4 @C.val.408.loc9_21.8, i64 8, i1 false), !dbg !673
// CHECK:STDOUT:   %.loc10_11.2 = load i32, ptr @C.val.408.loc9_21.8, align 4, !dbg !676
// CHECK:STDOUT:   %.loc10_17.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @C.val.408.loc9_21.8, i64 4), align 4, !dbg !677
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_11.2, %.loc10_17.2, !dbg !676
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !678
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!664}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !663 = !DIFile(filename: "let_class_value_with_field_default_from_template_value.carbon", directory: "")
// CHECK:STDOUT: !664 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !663, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !665 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !663, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !664)
// CHECK:STDOUT: !668 = !DILocation(line: 14, column: 10, scope: !665)
// CHECK:STDOUT: !669 = !DILocation(line: 14, column: 3, scope: !665)
// CHECK:STDOUT: !670 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !663, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !664)
// CHECK:STDOUT: !673 = !DILocation(line: 9, column: 14, scope: !670)
// CHECK:STDOUT: !676 = !DILocation(line: 10, column: 10, scope: !670)
// CHECK:STDOUT: !677 = !DILocation(line: 10, column: 16, scope: !670)
// CHECK:STDOUT: !678 = !DILocation(line: 10, column: 3, scope: !670)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_associated_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val.loc17_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !681 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !687
// CHECK:STDOUT:   ret i32 %G.call, !dbg !688
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x) #0 !dbg !690 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !695
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !695
// CHECK:STDOUT:   %.4e0.item = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !696
// CHECK:STDOUT:   %.fcf.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !696
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !695
// CHECK:STDOUT:   %.5e7.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !698
// CHECK:STDOUT:   %.112 = load i32, ptr %.5e7.n, align 4, !dbg !698
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bef48b1c6c00477e(ptr %b.var), !dbg !695
// CHECK:STDOUT:   ret i32 %.112, !dbg !699
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bef48b1c6c00477e(ptr %t) #0 !dbg !701 {
// CHECK:STDOUT:   ret void, !dbg !706
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!680}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !679 = !DIFile(filename: "var_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !680 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !679, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !681 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !679, line: 21, type: !186, spFlags: DISPFlagDefinition, unit: !680, retainedNodes: !689)
// CHECK:STDOUT: !682 = !DILocalVariable(arg: 1, scope: !681, type: !7)
// CHECK:STDOUT: !687 = !DILocation(line: 22, column: 10, scope: !681)
// CHECK:STDOUT: !688 = !DILocation(line: 22, column: 3, scope: !681)
// CHECK:STDOUT: !689 = !{!682}
// CHECK:STDOUT: !690 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !679, line: 16, type: !186, spFlags: DISPFlagDefinition, unit: !680, retainedNodes: !700)
// CHECK:STDOUT: !691 = !DILocalVariable(arg: 1, scope: !690, type: !7)
// CHECK:STDOUT: !695 = !DILocation(line: 17, column: 3, scope: !690)
// CHECK:STDOUT: !696 = !DILocation(line: 17, column: 19, scope: !690)
// CHECK:STDOUT: !698 = !DILocation(line: 18, column: 10, scope: !690)
// CHECK:STDOUT: !699 = !DILocation(line: 18, column: 3, scope: !690)
// CHECK:STDOUT: !700 = !{!691}
// CHECK:STDOUT: !701 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bef48b1c6c00477e", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !680, retainedNodes: !707)
// CHECK:STDOUT: !702 = !DILocalVariable(arg: 1, scope: !701, type: !7)
// CHECK:STDOUT: !706 = !DILocation(line: 32, column: 1, scope: !701)
// CHECK:STDOUT: !707 = !{!702}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_template_associated_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %h) #0 !dbg !710 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Main.c322af9c8c652b13(ptr %return, ptr %h, i32 4), !dbg !716
// CHECK:STDOUT:   ret void, !dbg !719
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.c322af9c8c652b13(ptr sret({ i32, i32 }) %return, ptr %x, i32 %y) #0 !dbg !721 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.441.item = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !729
// CHECK:STDOUT:   store i32 %y, ptr %.441.item, align 4, !dbg !729
// CHECK:STDOUT:   %.149.n = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !729
// CHECK:STDOUT:   store i32 5, ptr %.149.n, align 4, !dbg !729
// CHECK:STDOUT:   ret void, !dbg !730
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!709}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !708 = !DIFile(filename: "return_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !709 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !708, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !710 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !708, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !709, retainedNodes: !720)
// CHECK:STDOUT: !711 = !DILocalVariable(arg: 1, scope: !710, type: !7)
// CHECK:STDOUT: !716 = !DILocation(line: 21, column: 10, scope: !710)
// CHECK:STDOUT: !717 = !{!7, !7, !6}
// CHECK:STDOUT: !718 = !DISubroutineType(types: !717)
// CHECK:STDOUT: !719 = !DILocation(line: 21, column: 3, scope: !710)
// CHECK:STDOUT: !720 = !{!711}
// CHECK:STDOUT: !721 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !708, line: 16, type: !718, spFlags: DISPFlagDefinition, unit: !709, retainedNodes: !731)
// CHECK:STDOUT: !722 = !DILocalVariable(arg: 1, scope: !721, type: !7)
// CHECK:STDOUT: !723 = !DILocalVariable(arg: 2, scope: !721, type: !6)
// CHECK:STDOUT: !729 = !DILocation(line: 17, column: 10, scope: !721)
// CHECK:STDOUT: !730 = !DILocation(line: 17, column: 3, scope: !721)
// CHECK:STDOUT: !731 = !{!722, !723}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_factory_associated_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_factory_associated_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !734 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Box.Main.c322af9c8c652b13(ptr %return, i32 4), !dbg !737
// CHECK:STDOUT:   ret void, !dbg !738
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.c322af9c8c652b13(ptr sret({ i32, i32 }) %return, i32 %item) #0 !dbg !739 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.2bd.item = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !745
// CHECK:STDOUT:   store i32 %item, ptr %.2bd.item, align 4, !dbg !745
// CHECK:STDOUT:   %.da4.n = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !745
// CHECK:STDOUT:   store i32 5, ptr %.da4.n, align 4, !dbg !745
// CHECK:STDOUT:   ret void, !dbg !746
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!733}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !35 = !{!7, !6}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !732 = !DIFile(filename: "class_template_factory_associated_field.carbon", directory: "")
// CHECK:STDOUT: !733 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !732, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !734 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !732, line: 20, type: !30, spFlags: DISPFlagDefinition, unit: !733)
// CHECK:STDOUT: !737 = !DILocation(line: 21, column: 10, scope: !734)
// CHECK:STDOUT: !738 = !DILocation(line: 21, column: 3, scope: !734)
// CHECK:STDOUT: !739 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.c322af9c8c652b13", scope: null, file: !732, line: 15, type: !36, spFlags: DISPFlagDefinition, unit: !733, retainedNodes: !747)
// CHECK:STDOUT: !740 = !DILocalVariable(arg: 1, scope: !739, type: !6)
// CHECK:STDOUT: !745 = !DILocation(line: 16, column: 12, scope: !739)
// CHECK:STDOUT: !746 = !DILocation(line: 16, column: 5, scope: !739)
// CHECK:STDOUT: !747 = !{!740}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_associated_pointer_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_associated_pointer_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h, ptr %p) #0 !dbg !752 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h, ptr %p), !dbg !761
// CHECK:STDOUT:   ret i32 %G.call, !dbg !762
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x, ptr %p) #0 !dbg !764 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { ptr, i32 }, align 8, !dbg !771
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !771
// CHECK:STDOUT:   %.a82.p = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !773
// CHECK:STDOUT:   store ptr %p, ptr %.a82.p, align 8, !dbg !773
// CHECK:STDOUT:   %.cf0.n = getelementptr inbounds nuw i8, ptr %b.var, i64 8, !dbg !773
// CHECK:STDOUT:   store i32 5, ptr %.cf0.n, align 4, !dbg !773
// CHECK:STDOUT:   %.54b.n = getelementptr inbounds nuw i8, ptr %b.var, i64 8, !dbg !775
// CHECK:STDOUT:   %.9e9 = load i32, ptr %.54b.n, align 4, !dbg !775
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.655526ace63cbd39(ptr %b.var), !dbg !771
// CHECK:STDOUT:   ret i32 %.9e9, !dbg !776
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.655526ace63cbd39(ptr %t) #0 !dbg !778 {
// CHECK:STDOUT:   ret void, !dbg !783
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!749}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !748 = !DIFile(filename: "class_template_associated_pointer_field.carbon", directory: "")
// CHECK:STDOUT: !749 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !748, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !750 = !{!6, !7, !7}
// CHECK:STDOUT: !751 = !DISubroutineType(types: !750)
// CHECK:STDOUT: !752 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !748, line: 21, type: !751, spFlags: DISPFlagDefinition, unit: !749, retainedNodes: !763)
// CHECK:STDOUT: !753 = !DILocalVariable(arg: 1, scope: !752, type: !7)
// CHECK:STDOUT: !754 = !DILocalVariable(arg: 2, scope: !752, type: !7)
// CHECK:STDOUT: !761 = !DILocation(line: 22, column: 10, scope: !752)
// CHECK:STDOUT: !762 = !DILocation(line: 22, column: 3, scope: !752)
// CHECK:STDOUT: !763 = !{!753, !754}
// CHECK:STDOUT: !764 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !748, line: 16, type: !751, spFlags: DISPFlagDefinition, unit: !749, retainedNodes: !777)
// CHECK:STDOUT: !765 = !DILocalVariable(arg: 1, scope: !764, type: !7)
// CHECK:STDOUT: !766 = !DILocalVariable(arg: 2, scope: !764, type: !7)
// CHECK:STDOUT: !771 = !DILocation(line: 17, column: 3, scope: !764)
// CHECK:STDOUT: !773 = !DILocation(line: 17, column: 22, scope: !764)
// CHECK:STDOUT: !775 = !DILocation(line: 18, column: 10, scope: !764)
// CHECK:STDOUT: !776 = !DILocation(line: 18, column: 3, scope: !764)
// CHECK:STDOUT: !777 = !{!765, !766}
// CHECK:STDOUT: !778 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.655526ace63cbd39", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !749, retainedNodes: !784)
// CHECK:STDOUT: !779 = !DILocalVariable(arg: 1, scope: !778, type: !7)
// CHECK:STDOUT: !783 = !DILocation(line: 32, column: 1, scope: !778)
// CHECK:STDOUT: !784 = !{!779}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_class_template_computed_argument.carbon'
// CHECK:STDOUT: source_filename = "nested_class_template_computed_argument.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val.loc12_3.1 = internal constant { { i32 } } { { i32 } { i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !787 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(), !dbg !790
// CHECK:STDOUT:   ret i32 %G.call, !dbg !791
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540() #0 !dbg !792 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !795
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !795
// CHECK:STDOUT:   %.1f7.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !796
// CHECK:STDOUT:   %.920.a = getelementptr inbounds nuw i8, ptr %.1f7.c, i64 0, !dbg !797
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !795
// CHECK:STDOUT:   %.675.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !799
// CHECK:STDOUT:   %.33d.a = getelementptr inbounds nuw i8, ptr %.675.c, i64 0, !dbg !799
// CHECK:STDOUT:   %.738 = load i32, ptr %.33d.a, align 4, !dbg !799
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %o.var), !dbg !795
// CHECK:STDOUT:   ret i32 %.738, !dbg !800
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %t) #0 !dbg !801 {
// CHECK:STDOUT:   ret void, !dbg !806
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!786}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !785 = !DIFile(filename: "nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !786 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !785, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !787 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !785, line: 16, type: !98, spFlags: DISPFlagDefinition, unit: !786)
// CHECK:STDOUT: !790 = !DILocation(line: 17, column: 10, scope: !787)
// CHECK:STDOUT: !791 = !DILocation(line: 17, column: 3, scope: !787)
// CHECK:STDOUT: !792 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !785, line: 11, type: !98, spFlags: DISPFlagDefinition, unit: !786)
// CHECK:STDOUT: !795 = !DILocation(line: 12, column: 3, scope: !792)
// CHECK:STDOUT: !796 = !DILocation(line: 12, column: 21, scope: !792)
// CHECK:STDOUT: !797 = !DILocation(line: 12, column: 27, scope: !792)
// CHECK:STDOUT: !799 = !DILocation(line: 13, column: 10, scope: !792)
// CHECK:STDOUT: !800 = !DILocation(line: 13, column: 3, scope: !792)
// CHECK:STDOUT: !801 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.16e4d40979cc7eb0", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !786, retainedNodes: !807)
// CHECK:STDOUT: !802 = !DILocalVariable(arg: 1, scope: !801, type: !7)
// CHECK:STDOUT: !806 = !DILocation(line: 32, column: 1, scope: !801)
// CHECK:STDOUT: !807 = !{!802}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_nested_class_template_computed_argument.carbon'
// CHECK:STDOUT: source_filename = "assign_nested_class_template_computed_argument.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val.loc12_3.1 = internal constant { { i32 } } { { i32 } { i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !810 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(i32 6), !dbg !813
// CHECK:STDOUT:   ret i32 %G.call, !dbg !814
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540(i32 %x) #0 !dbg !815 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !820
// CHECK:STDOUT:   %.780.assign.temp = alloca { { i32 } }, align 4, !dbg !824
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !820
// CHECK:STDOUT:   %.1f7.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !821
// CHECK:STDOUT:   %.920.a = getelementptr inbounds nuw i8, ptr %.1f7.c, i64 0, !dbg !822
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !820
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.780.assign.temp), !dbg !824
// CHECK:STDOUT:   %.076.c = getelementptr inbounds nuw i8, ptr %.780.assign.temp, i64 0, !dbg !827
// CHECK:STDOUT:   %.6b3.a = getelementptr inbounds nuw i8, ptr %.076.c, i64 0, !dbg !826
// CHECK:STDOUT:   store i32 %x, ptr %.6b3.a, align 4, !dbg !826
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 %.780.assign.temp, i64 4, i1 false), !dbg !824
// CHECK:STDOUT:   %.675.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !828
// CHECK:STDOUT:   %.33d.a = getelementptr inbounds nuw i8, ptr %.675.c, i64 0, !dbg !828
// CHECK:STDOUT:   %.738 = load i32, ptr %.33d.a, align 4, !dbg !828
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %o.var), !dbg !820
// CHECK:STDOUT:   ret i32 %.738, !dbg !829
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %t) #0 !dbg !831 {
// CHECK:STDOUT:   ret void, !dbg !836
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!809}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !808 = !DIFile(filename: "assign_nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !809 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !808, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !810 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !808, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !809)
// CHECK:STDOUT: !813 = !DILocation(line: 18, column: 10, scope: !810)
// CHECK:STDOUT: !814 = !DILocation(line: 18, column: 3, scope: !810)
// CHECK:STDOUT: !815 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !808, line: 11, type: !104, spFlags: DISPFlagDefinition, unit: !809, retainedNodes: !830)
// CHECK:STDOUT: !816 = !DILocalVariable(arg: 1, scope: !815, type: !6)
// CHECK:STDOUT: !820 = !DILocation(line: 12, column: 3, scope: !815)
// CHECK:STDOUT: !821 = !DILocation(line: 12, column: 21, scope: !815)
// CHECK:STDOUT: !822 = !DILocation(line: 12, column: 27, scope: !815)
// CHECK:STDOUT: !824 = !DILocation(line: 13, column: 3, scope: !815)
// CHECK:STDOUT: !826 = !DILocation(line: 13, column: 13, scope: !815)
// CHECK:STDOUT: !827 = !DILocation(line: 13, column: 7, scope: !815)
// CHECK:STDOUT: !828 = !DILocation(line: 14, column: 10, scope: !815)
// CHECK:STDOUT: !829 = !DILocation(line: 14, column: 3, scope: !815)
// CHECK:STDOUT: !830 = !{!816}
// CHECK:STDOUT: !831 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.16e4d40979cc7eb0", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !809, retainedNodes: !837)
// CHECK:STDOUT: !832 = !DILocalVariable(arg: 1, scope: !831, type: !7)
// CHECK:STDOUT: !836 = !DILocation(line: 32, column: 1, scope: !831)
// CHECK:STDOUT: !837 = !{!832}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_field_of_class_of_associated_pointer.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_field_of_class_of_associated_pointer.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc21_3.1 = internal constant { { i32 }, i32 } { { i32 } { i32 1 }, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !840 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !846
// CHECK:STDOUT:   ret i32 %G.call, !dbg !847
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %t) #0 !dbg !849 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !854
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !854
// CHECK:STDOUT:   %.176.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !855
// CHECK:STDOUT:   %.b05.x = getelementptr inbounds nuw i8, ptr %.176.c, i64 0, !dbg !856
// CHECK:STDOUT:   %.79b.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !855
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !854
// CHECK:STDOUT:   %.76f.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !858
// CHECK:STDOUT:   %.656.x = getelementptr inbounds nuw i8, ptr %.76f.c, i64 0, !dbg !858
// CHECK:STDOUT:   %.fa1.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !859
// CHECK:STDOUT:   %.f0e = load i32, ptr %.656.x, align 4, !dbg !858
// CHECK:STDOUT:   %.c37 = load i32, ptr %.fa1.k, align 4, !dbg !859
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.f0e, %.c37, !dbg !858
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %d.var), !dbg !854
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !860
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %t) #0 !dbg !862 {
// CHECK:STDOUT:   ret void, !dbg !867
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!839}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !838 = !DIFile(filename: "var_class_template_field_of_class_of_associated_pointer.carbon", directory: "")
// CHECK:STDOUT: !839 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !838, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !840 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !838, line: 25, type: !186, spFlags: DISPFlagDefinition, unit: !839, retainedNodes: !848)
// CHECK:STDOUT: !841 = !DILocalVariable(arg: 1, scope: !840, type: !7)
// CHECK:STDOUT: !846 = !DILocation(line: 26, column: 10, scope: !840)
// CHECK:STDOUT: !847 = !DILocation(line: 26, column: 3, scope: !840)
// CHECK:STDOUT: !848 = !{!841}
// CHECK:STDOUT: !849 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !838, line: 20, type: !186, spFlags: DISPFlagDefinition, unit: !839, retainedNodes: !861)
// CHECK:STDOUT: !850 = !DILocalVariable(arg: 1, scope: !849, type: !7)
// CHECK:STDOUT: !854 = !DILocation(line: 21, column: 3, scope: !849)
// CHECK:STDOUT: !855 = !DILocation(line: 21, column: 17, scope: !849)
// CHECK:STDOUT: !856 = !DILocation(line: 21, column: 23, scope: !849)
// CHECK:STDOUT: !858 = !DILocation(line: 22, column: 10, scope: !849)
// CHECK:STDOUT: !859 = !DILocation(line: 22, column: 18, scope: !849)
// CHECK:STDOUT: !860 = !DILocation(line: 22, column: 3, scope: !849)
// CHECK:STDOUT: !861 = !{!850}
// CHECK:STDOUT: !862 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3f3bf06287d59507", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !839, retainedNodes: !868)
// CHECK:STDOUT: !863 = !DILocalVariable(arg: 1, scope: !862, type: !7)
// CHECK:STDOUT: !867 = !DILocation(line: 32, column: 1, scope: !862)
// CHECK:STDOUT: !868 = !{!863}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_field_of_class_of_associated_struct.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_field_of_class_of_associated_struct.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc21_3.1 = internal constant { { i32 }, i32 } { { i32 } { i32 1 }, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !871 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !877
// CHECK:STDOUT:   ret i32 %G.call, !dbg !878
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %t) #0 !dbg !880 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !885
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !885
// CHECK:STDOUT:   %.779.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !886
// CHECK:STDOUT:   %.992.x = getelementptr inbounds nuw i8, ptr %.779.c, i64 0, !dbg !887
// CHECK:STDOUT:   %.79b.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !886
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !885
// CHECK:STDOUT:   %.792.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !889
// CHECK:STDOUT:   %.50a.x = getelementptr inbounds nuw i8, ptr %.792.c, i64 0, !dbg !889
// CHECK:STDOUT:   %.fa1.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !890
// CHECK:STDOUT:   %.f3d = load i32, ptr %.50a.x, align 4, !dbg !889
// CHECK:STDOUT:   %.c37 = load i32, ptr %.fa1.k, align 4, !dbg !890
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.f3d, %.c37, !dbg !889
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %d.var), !dbg !885
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !891
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %t) #0 !dbg !893 {
// CHECK:STDOUT:   ret void, !dbg !898
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!870}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !869 = !DIFile(filename: "var_class_template_field_of_class_of_associated_struct.carbon", directory: "")
// CHECK:STDOUT: !870 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !869, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !871 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !869, line: 25, type: !186, spFlags: DISPFlagDefinition, unit: !870, retainedNodes: !879)
// CHECK:STDOUT: !872 = !DILocalVariable(arg: 1, scope: !871, type: !7)
// CHECK:STDOUT: !877 = !DILocation(line: 26, column: 10, scope: !871)
// CHECK:STDOUT: !878 = !DILocation(line: 26, column: 3, scope: !871)
// CHECK:STDOUT: !879 = !{!872}
// CHECK:STDOUT: !880 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !869, line: 20, type: !186, spFlags: DISPFlagDefinition, unit: !870, retainedNodes: !892)
// CHECK:STDOUT: !881 = !DILocalVariable(arg: 1, scope: !880, type: !7)
// CHECK:STDOUT: !885 = !DILocation(line: 21, column: 3, scope: !880)
// CHECK:STDOUT: !886 = !DILocation(line: 21, column: 17, scope: !880)
// CHECK:STDOUT: !887 = !DILocation(line: 21, column: 23, scope: !880)
// CHECK:STDOUT: !889 = !DILocation(line: 22, column: 10, scope: !880)
// CHECK:STDOUT: !890 = !DILocation(line: 22, column: 18, scope: !880)
// CHECK:STDOUT: !891 = !DILocation(line: 22, column: 3, scope: !880)
// CHECK:STDOUT: !892 = !{!881}
// CHECK:STDOUT: !893 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3f3bf06287d59507", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !870, retainedNodes: !899)
// CHECK:STDOUT: !894 = !DILocalVariable(arg: 1, scope: !893, type: !7)
// CHECK:STDOUT: !898 = !DILocation(line: 32, column: 1, scope: !893)
// CHECK:STDOUT: !899 = !{!894}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_literal_with_associated_field_default.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_literal_with_associated_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val.loc17_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !902 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !908
// CHECK:STDOUT:   ret i32 %G.call, !dbg !909
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x) #0 !dbg !911 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !916
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !916
// CHECK:STDOUT:   %.4e0.item = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !917
// CHECK:STDOUT:   %.fcf1.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !917
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !916
// CHECK:STDOUT:   %.5e7.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !919
// CHECK:STDOUT:   %.d10 = load i32, ptr %.5e7.n, align 4, !dbg !919
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79e3e2aacee0056b(ptr %b.var), !dbg !916
// CHECK:STDOUT:   ret i32 %.d10, !dbg !920
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.79e3e2aacee0056b(ptr %t) #0 !dbg !922 {
// CHECK:STDOUT:   ret void, !dbg !927
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!901}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !900 = !DIFile(filename: "var_class_template_literal_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !901 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !900, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !902 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !900, line: 21, type: !186, spFlags: DISPFlagDefinition, unit: !901, retainedNodes: !910)
// CHECK:STDOUT: !903 = !DILocalVariable(arg: 1, scope: !902, type: !7)
// CHECK:STDOUT: !908 = !DILocation(line: 22, column: 10, scope: !902)
// CHECK:STDOUT: !909 = !DILocation(line: 22, column: 3, scope: !902)
// CHECK:STDOUT: !910 = !{!903}
// CHECK:STDOUT: !911 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !900, line: 16, type: !186, spFlags: DISPFlagDefinition, unit: !901, retainedNodes: !921)
// CHECK:STDOUT: !912 = !DILocalVariable(arg: 1, scope: !911, type: !7)
// CHECK:STDOUT: !916 = !DILocation(line: 17, column: 3, scope: !911)
// CHECK:STDOUT: !917 = !DILocation(line: 17, column: 19, scope: !911)
// CHECK:STDOUT: !919 = !DILocation(line: 18, column: 10, scope: !911)
// CHECK:STDOUT: !920 = !DILocation(line: 18, column: 3, scope: !911)
// CHECK:STDOUT: !921 = !{!912}
// CHECK:STDOUT: !922 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.79e3e2aacee0056b", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !901, retainedNodes: !928)
// CHECK:STDOUT: !923 = !DILocalVariable(arg: 1, scope: !922, type: !7)
// CHECK:STDOUT: !927 = !DILocation(line: 32, column: 1, scope: !922)
// CHECK:STDOUT: !928 = !{!923}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_associated_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_associated_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @Box.val.746 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !931 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !937
// CHECK:STDOUT:   ret i32 %G.call, !dbg !938
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x) #0 !dbg !940 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7f9.temp = alloca { i32, i32 }, align 4, !dbg !945
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7f9.temp), !dbg !945
// CHECK:STDOUT:   %.d48.item = getelementptr inbounds nuw i8, ptr %.7f9.temp, i64 0, !dbg !945
// CHECK:STDOUT:   %.867.n = getelementptr inbounds nuw i8, ptr %.7f9.temp, i64 4, !dbg !945
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7f9.temp, ptr align 4 @Box.val.746, i64 8, i1 false), !dbg !945
// CHECK:STDOUT:   %.c1f = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.746, i64 4), align 4, !dbg !948
// CHECK:STDOUT:   ret i32 %.c1f, !dbg !949
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!930}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !929 = !DIFile(filename: "let_class_template_value_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !930 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !929, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !931 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !929, line: 21, type: !186, spFlags: DISPFlagDefinition, unit: !930, retainedNodes: !939)
// CHECK:STDOUT: !932 = !DILocalVariable(arg: 1, scope: !931, type: !7)
// CHECK:STDOUT: !937 = !DILocation(line: 22, column: 10, scope: !931)
// CHECK:STDOUT: !938 = !DILocation(line: 22, column: 3, scope: !931)
// CHECK:STDOUT: !939 = !{!932}
// CHECK:STDOUT: !940 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !929, line: 16, type: !186, spFlags: DISPFlagDefinition, unit: !930, retainedNodes: !950)
// CHECK:STDOUT: !941 = !DILocalVariable(arg: 1, scope: !940, type: !7)
// CHECK:STDOUT: !945 = !DILocation(line: 17, column: 19, scope: !940)
// CHECK:STDOUT: !948 = !DILocation(line: 18, column: 10, scope: !940)
// CHECK:STDOUT: !949 = !DILocation(line: 18, column: 3, scope: !940)
// CHECK:STDOUT: !950 = !{!941}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_literal_with_produced_field_default.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_literal_with_produced_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc9_3.1 = internal constant { i32, i32 } { i32 4, i32 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !953 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !956
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !957
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !958 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { i32, i32 }, align 4, !dbg !961
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !961
// CHECK:STDOUT:   %.3068.a = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !962
// CHECK:STDOUT:   %.306e.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !962
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc9_3.1, i64 8, i1 false), !dbg !961
// CHECK:STDOUT:   %.bfa7.a = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !964
// CHECK:STDOUT:   %.d7a.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !965
// CHECK:STDOUT:   %.b43 = load i32, ptr %.bfa7.a, align 4, !dbg !964
// CHECK:STDOUT:   %.5a3 = load i32, ptr %.d7a.k, align 4, !dbg !965
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.56d = add i32 %.b43, %.5a3, !dbg !964
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.23aca75a5e62ffa9(ptr %d.var), !dbg !961
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.56d, !dbg !966
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.23aca75a5e62ffa9(ptr %t) #0 !dbg !967 {
// CHECK:STDOUT:   ret void, !dbg !972
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!952}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !951 = !DIFile(filename: "var_class_template_literal_with_produced_field_default.carbon", directory: "")
// CHECK:STDOUT: !952 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !951, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !953 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !951, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !952)
// CHECK:STDOUT: !956 = !DILocation(line: 14, column: 10, scope: !953)
// CHECK:STDOUT: !957 = !DILocation(line: 14, column: 3, scope: !953)
// CHECK:STDOUT: !958 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !951, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !952)
// CHECK:STDOUT: !961 = !DILocation(line: 9, column: 3, scope: !958)
// CHECK:STDOUT: !962 = !DILocation(line: 9, column: 17, scope: !958)
// CHECK:STDOUT: !964 = !DILocation(line: 10, column: 10, scope: !958)
// CHECK:STDOUT: !965 = !DILocation(line: 10, column: 16, scope: !958)
// CHECK:STDOUT: !966 = !DILocation(line: 10, column: 3, scope: !958)
// CHECK:STDOUT: !967 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.23aca75a5e62ffa9", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !952, retainedNodes: !973)
// CHECK:STDOUT: !968 = !DILocalVariable(arg: 1, scope: !967, type: !7)
// CHECK:STDOUT: !972 = !DILocation(line: 32, column: 1, scope: !967)
// CHECK:STDOUT: !973 = !{!968}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_type_parameter_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_type_parameter_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val = internal constant { i32, i32 } { i32 4, i32 7 }
// CHECK:STDOUT: @D.val.68d = internal constant { i32, i32 } { i32 4, i32 7 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !976 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.55456748a8a2eb70(), !dbg !979
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !980
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.55456748a8a2eb70() #0 !dbg !981 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.685.temp = alloca { i32, i32 }, align 4, !dbg !984
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.685.temp), !dbg !984
// CHECK:STDOUT:   %.803.a = getelementptr inbounds nuw i8, ptr %.685.temp, i64 0, !dbg !984
// CHECK:STDOUT:   %.8e1.k = getelementptr inbounds nuw i8, ptr %.685.temp, i64 4, !dbg !984
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.685.temp, ptr align 4 @D.val.68d, i64 8, i1 false), !dbg !984
// CHECK:STDOUT:   %.422 = load i32, ptr @D.val.68d, align 4, !dbg !987
// CHECK:STDOUT:   %.fe5 = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.68d, i64 4), align 4, !dbg !988
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.422, %.fe5, !dbg !987
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !989
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!975}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !974 = !DIFile(filename: "let_class_template_value_with_type_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !975 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !974, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !976 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !974, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !975)
// CHECK:STDOUT: !979 = !DILocation(line: 14, column: 10, scope: !976)
// CHECK:STDOUT: !980 = !DILocation(line: 14, column: 3, scope: !976)
// CHECK:STDOUT: !981 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.55456748a8a2eb70", scope: null, file: !974, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !975)
// CHECK:STDOUT: !984 = !DILocation(line: 9, column: 17, scope: !981)
// CHECK:STDOUT: !987 = !DILocation(line: 10, column: 10, scope: !981)
// CHECK:STDOUT: !988 = !DILocation(line: 10, column: 16, scope: !981)
// CHECK:STDOUT: !989 = !DILocation(line: 10, column: 3, scope: !981)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_of_nested_literal_with_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_of_nested_literal_with_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val = internal constant { { i32, i32 } } { { i32, i32 } { i32 3, i32 2 } }
// CHECK:STDOUT: @Outer.val.29f = internal constant { { i32, i32 } } { { i32, i32 } { i32 3, i32 2 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !992 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !995
// CHECK:STDOUT:   ret i32 %G.call, !dbg !996
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !997 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.e60.temp = alloca { { i32, i32 } }, align 4, !dbg !1000
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.e60.temp), !dbg !1000
// CHECK:STDOUT:   %.694.inner = getelementptr inbounds nuw i8, ptr %.e60.temp, i64 0, !dbg !1000
// CHECK:STDOUT:   %.ff0.a = getelementptr inbounds nuw i8, ptr %.694.inner, i64 0, !dbg !1001
// CHECK:STDOUT:   %.4c1.b = getelementptr inbounds nuw i8, ptr %.694.inner, i64 4, !dbg !1001
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.e60.temp, ptr align 4 @Outer.val.29f, i64 8, i1 false), !dbg !1000
// CHECK:STDOUT:   %.loc14_17.2 = load i32, ptr @Outer.val.29f, align 4, !dbg !1004
// CHECK:STDOUT:   %.loc14_29.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Outer.val.29f, i64 4), align 4, !dbg !1005
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc14_17.2, %.loc14_29.2, !dbg !1004
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1006
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!991}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !990 = !DIFile(filename: "let_class_value_of_nested_literal_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !991 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !990, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !992 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !990, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !991)
// CHECK:STDOUT: !995 = !DILocation(line: 18, column: 10, scope: !992)
// CHECK:STDOUT: !996 = !DILocation(line: 18, column: 3, scope: !992)
// CHECK:STDOUT: !997 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !990, line: 12, type: !98, spFlags: DISPFlagDefinition, unit: !991)
// CHECK:STDOUT: !1000 = !DILocation(line: 13, column: 18, scope: !997)
// CHECK:STDOUT: !1001 = !DILocation(line: 13, column: 28, scope: !997)
// CHECK:STDOUT: !1004 = !DILocation(line: 14, column: 10, scope: !997)
// CHECK:STDOUT: !1005 = !DILocation(line: 14, column: 22, scope: !997)
// CHECK:STDOUT: !1006 = !DILocation(line: 14, column: 3, scope: !997)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_parameter_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_parameter_field_default.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val = internal constant { i32, i32 } { i32 4, i32 3 }
// CHECK:STDOUT: @D.val.0a4 = internal constant { i32, i32 } { i32 4, i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1009 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !1012
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1013
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !1014 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7d3cb.temp = alloca { i32, i32 }, align 4, !dbg !1017
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7d3cb.temp), !dbg !1017
// CHECK:STDOUT:   %.e11.a = getelementptr inbounds nuw i8, ptr %.7d3cb.temp, i64 0, !dbg !1017
// CHECK:STDOUT:   %.d06.k = getelementptr inbounds nuw i8, ptr %.7d3cb.temp, i64 4, !dbg !1017
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7d3cb.temp, ptr align 4 @D.val.0a4, i64 8, i1 false), !dbg !1017
// CHECK:STDOUT:   %.b9b = load i32, ptr @D.val.0a4, align 4, !dbg !1020
// CHECK:STDOUT:   %.eb5 = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.0a4, i64 4), align 4, !dbg !1021
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.b9b, %.eb5, !dbg !1020
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1022
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1008}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !1007 = !DIFile(filename: "let_class_template_value_with_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !1008 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1007, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1009 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1007, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1008)
// CHECK:STDOUT: !1012 = !DILocation(line: 14, column: 10, scope: !1009)
// CHECK:STDOUT: !1013 = !DILocation(line: 14, column: 3, scope: !1009)
// CHECK:STDOUT: !1014 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !1007, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1008)
// CHECK:STDOUT: !1017 = !DILocation(line: 9, column: 17, scope: !1014)
// CHECK:STDOUT: !1020 = !DILocation(line: 10, column: 10, scope: !1014)
// CHECK:STDOUT: !1021 = !DILocation(line: 10, column: 16, scope: !1014)
// CHECK:STDOUT: !1022 = !DILocation(line: 10, column: 3, scope: !1014)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_argument_in_two_specifics.carbon'
// CHECK:STDOUT: source_filename = "call_argument_in_two_specifics.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ i32, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTake.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CConvert.Number.Main:ImplicitAs.55456748a8a2eb70.Core"(ptr %self) #0 !dbg !1027 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_42.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !1032
// CHECK:STDOUT:   %.loc18_42.2 = load i32, ptr %.loc18_42.1.v, align 4, !dbg !1032
// CHECK:STDOUT:   ret i32 %.loc18_42.2, !dbg !1033
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(i32 %n, ptr %m) #0 !dbg !1035 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCall.Main.55456748a8a2eb70(i32 %n), !dbg !1041
// CHECK:STDOUT:   call void @_CCall.Main.124acaad20680602(ptr %m), !dbg !1043
// CHECK:STDOUT:   ret void, !dbg !1044
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.55456748a8a2eb70(i32 %x) #0 !dbg !1046 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7b2266.2.temp = alloca { { i32, i32 }, i32 }, align 4, !dbg !1050
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7b2266.2.temp), !dbg !1050
// CHECK:STDOUT:   %.642b51.2.item = getelementptr inbounds nuw i8, ptr %.7b2266.2.temp, i64 0, !dbg !1050
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.642b51.2.item), !dbg !1049
// CHECK:STDOUT:   %.6223a8.2.n = getelementptr inbounds nuw i8, ptr %.7b2266.2.temp, i64 8, !dbg !1050
// CHECK:STDOUT:   store i32 %x, ptr %.6223a8.2.n, align 4, !dbg !1050
// CHECK:STDOUT:   call void @_CTake.Main(ptr %.7b2266.2.temp), !dbg !1052
// CHECK:STDOUT:   ret void, !dbg !1053
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.124acaad20680602(ptr %x) #0 !dbg !1055 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7b2266.1.temp = alloca { { i32, i32 }, i32 }, align 4, !dbg !1059
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7b2266.1.temp), !dbg !1059
// CHECK:STDOUT:   %.642b51.1.item = getelementptr inbounds nuw i8, ptr %.7b2266.1.temp, i64 0, !dbg !1059
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.642b51.1.item), !dbg !1058
// CHECK:STDOUT:   %Number.as.ImplicitAs.impl.Convert.call = call i32 @"_CConvert.Number.Main:ImplicitAs.55456748a8a2eb70.Core"(ptr %x), !dbg !1059
// CHECK:STDOUT:   %.6223a8.1.n = getelementptr inbounds nuw i8, ptr %.7b2266.1.temp, i64 8, !dbg !1059
// CHECK:STDOUT:   store i32 %Number.as.ImplicitAs.impl.Convert.call, ptr %.6223a8.1.n, align 4, !dbg !1059
// CHECK:STDOUT:   call void @_CTake.Main(ptr %.7b2266.1.temp), !dbg !1061
// CHECK:STDOUT:   ret void, !dbg !1062
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1024}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !161 = !{null, !6}
// CHECK:STDOUT: !162 = !DISubroutineType(types: !161)
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !185 = !{!6, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !1023 = !DIFile(filename: "call_argument_in_two_specifics.carbon", directory: "")
// CHECK:STDOUT: !1024 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1023, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1025 = !{null, !6, !7}
// CHECK:STDOUT: !1026 = !DISubroutineType(types: !1025)
// CHECK:STDOUT: !1027 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Number.Main:ImplicitAs.55456748a8a2eb70.Core", scope: null, file: !1023, line: 18, type: !186, spFlags: DISPFlagDefinition, unit: !1024, retainedNodes: !1034)
// CHECK:STDOUT: !1028 = !DILocalVariable(arg: 1, scope: !1027, type: !7)
// CHECK:STDOUT: !1032 = !DILocation(line: 18, column: 38, scope: !1027)
// CHECK:STDOUT: !1033 = !DILocation(line: 18, column: 31, scope: !1027)
// CHECK:STDOUT: !1034 = !{!1028}
// CHECK:STDOUT: !1035 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1023, line: 26, type: !1026, spFlags: DISPFlagDefinition, unit: !1024, retainedNodes: !1045)
// CHECK:STDOUT: !1036 = !DILocalVariable(arg: 1, scope: !1035, type: !6)
// CHECK:STDOUT: !1037 = !DILocalVariable(arg: 2, scope: !1035, type: !7)
// CHECK:STDOUT: !1041 = !DILocation(line: 27, column: 3, scope: !1035)
// CHECK:STDOUT: !1043 = !DILocation(line: 28, column: 3, scope: !1035)
// CHECK:STDOUT: !1044 = !DILocation(line: 26, column: 1, scope: !1035)
// CHECK:STDOUT: !1045 = !{!1036, !1037}
// CHECK:STDOUT: !1046 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.55456748a8a2eb70", scope: null, file: !1023, line: 22, type: !162, spFlags: DISPFlagDefinition, unit: !1024, retainedNodes: !1054)
// CHECK:STDOUT: !1047 = !DILocalVariable(arg: 1, scope: !1046, type: !6)
// CHECK:STDOUT: !1049 = !DILocation(line: 23, column: 17, scope: !1046)
// CHECK:STDOUT: !1050 = !DILocation(line: 23, column: 8, scope: !1046)
// CHECK:STDOUT: !1052 = !DILocation(line: 23, column: 3, scope: !1046)
// CHECK:STDOUT: !1053 = !DILocation(line: 22, column: 1, scope: !1046)
// CHECK:STDOUT: !1054 = !{!1047}
// CHECK:STDOUT: !1055 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.124acaad20680602", scope: null, file: !1023, line: 22, type: !184, spFlags: DISPFlagDefinition, unit: !1024, retainedNodes: !1063)
// CHECK:STDOUT: !1056 = !DILocalVariable(arg: 1, scope: !1055, type: !7)
// CHECK:STDOUT: !1058 = !DILocation(line: 23, column: 17, scope: !1055)
// CHECK:STDOUT: !1059 = !DILocation(line: 23, column: 8, scope: !1055)
// CHECK:STDOUT: !1061 = !DILocation(line: 23, column: 3, scope: !1055)
// CHECK:STDOUT: !1062 = !DILocation(line: 22, column: 1, scope: !1055)
// CHECK:STDOUT: !1063 = !{!1056}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'constant_object.carbon'
// CHECK:STDOUT: source_filename = "constant_object.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Holder.val = internal constant { i32, {} } { i32 3, {} zeroinitializer }
// CHECK:STDOUT: @Holder.val.89e = internal constant { i32, {} } { i32 3, {} zeroinitializer }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Item.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTake.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakeVar.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !1068 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCall.Main.e5213e63d0e37a17(), !dbg !1069
// CHECK:STDOUT:   ret void, !dbg !1070
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e502e02168ac7e71:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1071 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.1.item = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !1073
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.25a206c4b984ee2d(ptr %.loc17_27.1.item), !dbg !1073
// CHECK:STDOUT:   %.loc17_27.4.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !1073
// CHECK:STDOUT:   ret void, !dbg !1073
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.e5213e63d0e37a17() #0 !dbg !1075 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7b2.temp = alloca { i32, {} }, align 4, !dbg !1076
// CHECK:STDOUT:   %h.var = alloca { i32, {} }, align 4, !dbg !1078
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7b2.temp), !dbg !1076
// CHECK:STDOUT:   %.705.n = getelementptr inbounds nuw i8, ptr %.7b2.temp, i64 0, !dbg !1076
// CHECK:STDOUT:   %.aa5.item = getelementptr inbounds nuw i8, ptr %.7b2.temp, i64 4, !dbg !1076
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7b2.temp, ptr align 4 @Holder.val.89e, i64 4, i1 false), !dbg !1076
// CHECK:STDOUT:   call void @_CTake.Main(ptr @Holder.val.89e), !dbg !1077
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c3c6c9e480d48785(ptr %.7b2.temp), !dbg !1076
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !1078
// CHECK:STDOUT:   %.32a.n = getelementptr inbounds nuw i8, ptr %h.var, i64 0, !dbg !1079
// CHECK:STDOUT:   %.0c9.item = getelementptr inbounds nuw i8, ptr %h.var, i64 4, !dbg !1079
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %h.var, ptr align 4 @Holder.val.89e, i64 4, i1 false), !dbg !1078
// CHECK:STDOUT:   call void @_CTakeVar.Main(ptr %h.var), !dbg !1080
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c3c6c9e480d48785(ptr %h.var), !dbg !1078
// CHECK:STDOUT:   ret void, !dbg !1081
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.25a206c4b984ee2d(ptr %t) #0 !dbg !1082 {
// CHECK:STDOUT:   call void @"_COp.Item.Main:DestroyImpl.Core"(ptr %t), !dbg !1085
// CHECK:STDOUT:   ret void, !dbg !1087
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c3c6c9e480d48785(ptr %t) #0 !dbg !1089 {
// CHECK:STDOUT:   call void @"_COp.e502e02168ac7e71:core.SubobjectDestroy.Core"(ptr %t), !dbg !1093
// CHECK:STDOUT:   ret void, !dbg !1094
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c3c6c9e480d48785, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1065}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !183 = !{null, !7}
// CHECK:STDOUT: !184 = !DISubroutineType(types: !183)
// CHECK:STDOUT: !1064 = !DIFile(filename: "constant_object.carbon", directory: "")
// CHECK:STDOUT: !1065 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1064, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1066 = !{null}
// CHECK:STDOUT: !1067 = !DISubroutineType(types: !1066)
// CHECK:STDOUT: !1068 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1064, line: 21, type: !1067, spFlags: DISPFlagDefinition, unit: !1065)
// CHECK:STDOUT: !1069 = !DILocation(line: 22, column: 3, scope: !1068)
// CHECK:STDOUT: !1070 = !DILocation(line: 21, column: 1, scope: !1068)
// CHECK:STDOUT: !1071 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e502e02168ac7e71:core.SubobjectDestroy.Core", scope: null, file: !1064, line: 17, type: !184, spFlags: DISPFlagDefinition, unit: !1065, retainedNodes: !1074)
// CHECK:STDOUT: !1072 = !DILocalVariable(arg: 1, scope: !1071, type: !7)
// CHECK:STDOUT: !1073 = !DILocation(line: 17, column: 8, scope: !1071)
// CHECK:STDOUT: !1074 = !{!1072}
// CHECK:STDOUT: !1075 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.e5213e63d0e37a17", scope: null, file: !1064, line: 16, type: !1067, spFlags: DISPFlagDefinition, unit: !1065)
// CHECK:STDOUT: !1076 = !DILocation(line: 17, column: 8, scope: !1075)
// CHECK:STDOUT: !1077 = !DILocation(line: 17, column: 3, scope: !1075)
// CHECK:STDOUT: !1078 = !DILocation(line: 12, column: 12, scope: !1075)
// CHECK:STDOUT: !1079 = !DILocation(line: 18, column: 11, scope: !1075)
// CHECK:STDOUT: !1080 = !DILocation(line: 18, column: 3, scope: !1075)
// CHECK:STDOUT: !1081 = !DILocation(line: 16, column: 1, scope: !1075)
// CHECK:STDOUT: !1082 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.25a206c4b984ee2d", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !1065, retainedNodes: !1088)
// CHECK:STDOUT: !1083 = !DILocalVariable(arg: 1, scope: !1082, type: !7)
// CHECK:STDOUT: !1085 = !DILocation(line: 33, column: 5, scope: !1082)
// CHECK:STDOUT: !1087 = !DILocation(line: 32, column: 1, scope: !1082)
// CHECK:STDOUT: !1088 = !{!1083}
// CHECK:STDOUT: !1089 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c3c6c9e480d48785", scope: null, file: !173, line: 32, type: !184, spFlags: DISPFlagDefinition, unit: !1065, retainedNodes: !1095)
// CHECK:STDOUT: !1090 = !DILocalVariable(arg: 1, scope: !1089, type: !7)
// CHECK:STDOUT: !1093 = !DILocation(line: 34, column: 5, scope: !1089)
// CHECK:STDOUT: !1094 = !DILocation(line: 32, column: 1, scope: !1089)
// CHECK:STDOUT: !1095 = !{!1090}
// CHECK:STDOUT:
