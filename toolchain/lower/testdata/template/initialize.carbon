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
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !159
// CHECK:STDOUT:   %2 = sext i32 %1 to i64, !dbg !160
// CHECK:STDOUT:   ret i64 %2, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !163 {
// CHECK:STDOUT:   ret i32 %self, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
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
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9", scope: null, file: !153, line: 64, type: !151, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !162)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !6)
// CHECK:STDOUT: !159 = !DILocation(line: 66, column: 17, scope: !154)
// CHECK:STDOUT: !160 = !DILocation(line: 66, column: 12, scope: !154)
// CHECK:STDOUT: !161 = !DILocation(line: 66, column: 5, scope: !154)
// CHECK:STDOUT: !162 = !{!155}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !153, line: 59, type: !104, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !170)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !6)
// CHECK:STDOUT: !169 = !DILocation(line: 59, column: 28, scope: !163)
// CHECK:STDOUT: !170 = !{!164}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_with_destructor.carbon'
// CHECK:STDOUT: source_filename = "var_with_destructor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !182
// CHECK:STDOUT:   %.loc6_44.2 = load i32, ptr %.loc6_44.1.n, align 4, !dbg !182
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_44.2, 10, !dbg !182
// CHECK:STDOUT:   %.loc6_51.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !183
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc6_51.2.n, align 4, !dbg !183
// CHECK:STDOUT:   ret void, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %d) #0 !dbg !191 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.931317eeae6ffe17(ptr %d), !dbg !197
// CHECK:STDOUT:   ret i32 %F.call, !dbg !198
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.931317eeae6ffe17(ptr %x) #0 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %y.var = alloca { i32 }, align 4, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !205
// CHECK:STDOUT:   call void @"_COp.D.Main:Copy.Core"(ptr %y.var, ptr %x), !dbg !206
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.340eaccac037a4a9(ptr %y.var), !dbg !205
// CHECK:STDOUT:   ret i32 0, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.340eaccac037a4a9(ptr %t) #0 !dbg !211 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !214
// CHECK:STDOUT:   ret void, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!172}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !171 = !DIFile(filename: "var_with_destructor.carbon", directory: "")
// CHECK:STDOUT: !172 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !171, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:Copy.Core", scope: null, file: !171, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !185)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !7)
// CHECK:STDOUT: !182 = !DILocation(line: 6, column: 40, scope: !177)
// CHECK:STDOUT: !183 = !DILocation(line: 6, column: 34, scope: !177)
// CHECK:STDOUT: !184 = !DILocation(line: 6, column: 27, scope: !177)
// CHECK:STDOUT: !185 = !{!178}
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:DestroyImpl.Core", scope: null, file: !171, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !190)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !7)
// CHECK:STDOUT: !189 = !DILocation(line: 9, column: 5, scope: !186)
// CHECK:STDOUT: !190 = !{!187}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !171, line: 18, type: !176, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !199)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !7)
// CHECK:STDOUT: !197 = !DILocation(line: 19, column: 10, scope: !191)
// CHECK:STDOUT: !198 = !DILocation(line: 19, column: 3, scope: !191)
// CHECK:STDOUT: !199 = !{!192}
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.931317eeae6ffe17", scope: null, file: !171, line: 13, type: !176, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !209)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !7)
// CHECK:STDOUT: !205 = !DILocation(line: 14, column: 3, scope: !200)
// CHECK:STDOUT: !206 = !DILocation(line: 14, column: 21, scope: !200)
// CHECK:STDOUT: !208 = !DILocation(line: 15, column: 3, scope: !200)
// CHECK:STDOUT: !209 = !{!201}
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.340eaccac037a4a9", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !217)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !7)
// CHECK:STDOUT: !214 = !DILocation(line: 33, column: 5, scope: !211)
// CHECK:STDOUT: !216 = !DILocation(line: 32, column: 1, scope: !211)
// CHECK:STDOUT: !217 = !{!212}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destructure_param.carbon'
// CHECK:STDOUT: source_filename = "destructure_param.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %t) #0 !dbg !220 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i32 @_CSum.Main.21463f880400c67f(ptr %t), !dbg !226
// CHECK:STDOUT:   ret i32 %Sum.call, !dbg !227
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSum.Main.21463f880400c67f(ptr %p) #0 !dbg !229 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !234
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem0.loc4_26.1.tuple.elem, align 4, !dbg !234
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !234
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem1.loc4_26.1.tuple.elem, align 4, !dbg !234
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %tuple.elem0.loc4_26.1.tuple.elem.load, %tuple.elem1.loc4_26.1.tuple.elem.load, !dbg !239
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!219}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !218 = !DIFile(filename: "destructure_param.carbon", directory: "")
// CHECK:STDOUT: !219 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !218, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !218, line: 8, type: !176, spFlags: DISPFlagDefinition, unit: !219, retainedNodes: !228)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !7)
// CHECK:STDOUT: !226 = !DILocation(line: 9, column: 10, scope: !220)
// CHECK:STDOUT: !227 = !DILocation(line: 9, column: 3, scope: !220)
// CHECK:STDOUT: !228 = !{!221}
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.21463f880400c67f", scope: null, file: !218, line: 3, type: !176, spFlags: DISPFlagDefinition, unit: !219, retainedNodes: !242)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 1, scope: !229, type: !7)
// CHECK:STDOUT: !234 = !DILocation(line: 4, column: 26, scope: !229)
// CHECK:STDOUT: !239 = !DILocation(line: 5, column: 10, scope: !229)
// CHECK:STDOUT: !241 = !DILocation(line: 5, column: 3, scope: !229)
// CHECK:STDOUT: !242 = !{!230}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !248
// CHECK:STDOUT:   ret void, !dbg !249
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !250 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !256
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !256
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !256
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !256
// CHECK:STDOUT:   ret void, !dbg !257
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!244}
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
// CHECK:STDOUT: !243 = !DIFile(filename: "return_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !244 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !243, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !243, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !244)
// CHECK:STDOUT: !248 = !DILocation(line: 8, column: 10, scope: !245)
// CHECK:STDOUT: !249 = !DILocation(line: 8, column: 3, scope: !245)
// CHECK:STDOUT: !250 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !243, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !258)
// CHECK:STDOUT: !251 = !DILocalVariable(arg: 1, scope: !250, type: !6)
// CHECK:STDOUT: !256 = !DILocation(line: 4, column: 10, scope: !250)
// CHECK:STDOUT: !257 = !DILocation(line: 4, column: 3, scope: !250)
// CHECK:STDOUT: !258 = !{!251}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_struct_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_struct_constant_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !261 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !264
// CHECK:STDOUT:   ret void, !dbg !265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !266 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.60d.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !272
// CHECK:STDOUT:   store i32 %x, ptr %.60d.a, align 4, !dbg !272
// CHECK:STDOUT:   %.76e.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !272
// CHECK:STDOUT:   store i32 2, ptr %.76e.b, align 4, !dbg !272
// CHECK:STDOUT:   ret void, !dbg !273
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!260}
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
// CHECK:STDOUT: !259 = !DIFile(filename: "return_struct_constant_field.carbon", directory: "")
// CHECK:STDOUT: !260 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !259, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !259, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !260)
// CHECK:STDOUT: !264 = !DILocation(line: 8, column: 10, scope: !261)
// CHECK:STDOUT: !265 = !DILocation(line: 8, column: 3, scope: !261)
// CHECK:STDOUT: !266 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !259, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !260, retainedNodes: !274)
// CHECK:STDOUT: !267 = !DILocalVariable(arg: 1, scope: !266, type: !6)
// CHECK:STDOUT: !272 = !DILocation(line: 4, column: 10, scope: !266)
// CHECK:STDOUT: !273 = !DILocation(line: 4, column: 3, scope: !266)
// CHECK:STDOUT: !274 = !{!267}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_array_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_array_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret([2 x i32]) %return) #0 !dbg !277 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !280
// CHECK:STDOUT:   ret void, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret([2 x i32]) %return, i32 %x) #0 !dbg !282 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.60e.array.index = getelementptr inbounds i8, ptr %return, i64 0, !dbg !288
// CHECK:STDOUT:   store i32 %x, ptr %.60e.array.index, align 4, !dbg !288
// CHECK:STDOUT:   %.974.array.index = getelementptr inbounds i8, ptr %return, i64 4, !dbg !288
// CHECK:STDOUT:   store i32 3, ptr %.974.array.index, align 4, !dbg !288
// CHECK:STDOUT:   ret void, !dbg !289
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!276}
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
// CHECK:STDOUT: !275 = !DIFile(filename: "return_array_constant_element.carbon", directory: "")
// CHECK:STDOUT: !276 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !275, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !277 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !275, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !276)
// CHECK:STDOUT: !280 = !DILocation(line: 8, column: 10, scope: !277)
// CHECK:STDOUT: !281 = !DILocation(line: 8, column: 3, scope: !277)
// CHECK:STDOUT: !282 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !275, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !276, retainedNodes: !290)
// CHECK:STDOUT: !283 = !DILocalVariable(arg: 1, scope: !282, type: !6)
// CHECK:STDOUT: !288 = !DILocation(line: 4, column: 10, scope: !282)
// CHECK:STDOUT: !289 = !DILocation(line: 4, column: 3, scope: !282)
// CHECK:STDOUT: !290 = !{!283}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !293 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !296
// CHECK:STDOUT:   ret void, !dbg !297
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !298 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !303
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !303
// CHECK:STDOUT:   %tuple.elem0.a6b.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !305
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.a6b.tuple.elem, align 4, !dbg !305
// CHECK:STDOUT:   %tuple.elem1.30b.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !305
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.30b.tuple.elem, align 4, !dbg !305
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !307
// CHECK:STDOUT:   %.8db = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !307
// CHECK:STDOUT:   %tuple.elem0.a48.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !307
// CHECK:STDOUT:   store i32 %.8db, ptr %tuple.elem0.a48.tuple.elem, align 4, !dbg !307
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !307
// CHECK:STDOUT:   %.688 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !307
// CHECK:STDOUT:   %tuple.elem1.ee9.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !307
// CHECK:STDOUT:   store i32 %.688, ptr %tuple.elem1.ee9.tuple.elem, align 4, !dbg !307
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %p.var), !dbg !303
// CHECK:STDOUT:   ret void, !dbg !308
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t) #0 !dbg !310 {
// CHECK:STDOUT:   ret void, !dbg !315
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!292}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !291 = !DIFile(filename: "var_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !292 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !291, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !293 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !291, line: 8, type: !30, spFlags: DISPFlagDefinition, unit: !292)
// CHECK:STDOUT: !296 = !DILocation(line: 9, column: 10, scope: !293)
// CHECK:STDOUT: !297 = !DILocation(line: 9, column: 3, scope: !293)
// CHECK:STDOUT: !298 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !291, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !292, retainedNodes: !309)
// CHECK:STDOUT: !299 = !DILocalVariable(arg: 1, scope: !298, type: !6)
// CHECK:STDOUT: !303 = !DILocation(line: 4, column: 3, scope: !298)
// CHECK:STDOUT: !305 = !DILocation(line: 4, column: 19, scope: !298)
// CHECK:STDOUT: !307 = !DILocation(line: 5, column: 10, scope: !298)
// CHECK:STDOUT: !308 = !DILocation(line: 5, column: 3, scope: !298)
// CHECK:STDOUT: !309 = !{!299}
// CHECK:STDOUT: !310 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15c9dcf53f38f780", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !292, retainedNodes: !316)
// CHECK:STDOUT: !311 = !DILocalVariable(arg: 1, scope: !310, type: !7)
// CHECK:STDOUT: !315 = !DILocation(line: 32, column: 1, scope: !310)
// CHECK:STDOUT: !316 = !{!311}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "assign_tuple_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !319 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4, i32 9), !dbg !322
// CHECK:STDOUT:   ret void, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x, i32 %y) #0 !dbg !326 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !333
// CHECK:STDOUT:   %.417.assign.temp = alloca { i32, i32 }, align 4, !dbg !338
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !333
// CHECK:STDOUT:   %tuple.elem0.9ef.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !336
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.9ef.tuple.elem, align 4, !dbg !336
// CHECK:STDOUT:   %tuple.elem1.a4e.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !336
// CHECK:STDOUT:   store i32 %y, ptr %tuple.elem1.a4e.tuple.elem, align 4, !dbg !336
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.417.assign.temp), !dbg !338
// CHECK:STDOUT:   %tuple.elem0.4a1.tuple.elem = getelementptr inbounds nuw i8, ptr %.417.assign.temp, i64 0, !dbg !340
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.4a1.tuple.elem, align 4, !dbg !340
// CHECK:STDOUT:   %tuple.elem1.3f8.tuple.elem = getelementptr inbounds nuw i8, ptr %.417.assign.temp, i64 4, !dbg !340
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.3f8.tuple.elem, align 4, !dbg !340
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 %.417.assign.temp, i64 8, i1 false), !dbg !338
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !341
// CHECK:STDOUT:   %.350 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !341
// CHECK:STDOUT:   %tuple.elem0.387.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !341
// CHECK:STDOUT:   store i32 %.350, ptr %tuple.elem0.387.tuple.elem, align 4, !dbg !341
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !341
// CHECK:STDOUT:   %.124 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !341
// CHECK:STDOUT:   %tuple.elem1.612.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !341
// CHECK:STDOUT:   store i32 %.124, ptr %tuple.elem1.612.tuple.elem, align 4, !dbg !341
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t.var), !dbg !333
// CHECK:STDOUT:   ret void, !dbg !342
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t) #0 !dbg !344 {
// CHECK:STDOUT:   ret void, !dbg !349
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!318}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !317 = !DIFile(filename: "assign_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !318 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !317, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !317, line: 9, type: !30, spFlags: DISPFlagDefinition, unit: !318)
// CHECK:STDOUT: !322 = !DILocation(line: 10, column: 10, scope: !319)
// CHECK:STDOUT: !323 = !{!7, !6, !6}
// CHECK:STDOUT: !324 = !DISubroutineType(types: !323)
// CHECK:STDOUT: !325 = !DILocation(line: 10, column: 3, scope: !319)
// CHECK:STDOUT: !326 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !317, line: 3, type: !324, spFlags: DISPFlagDefinition, unit: !318, retainedNodes: !343)
// CHECK:STDOUT: !327 = !DILocalVariable(arg: 1, scope: !326, type: !6)
// CHECK:STDOUT: !328 = !DILocalVariable(arg: 2, scope: !326, type: !6)
// CHECK:STDOUT: !333 = !DILocation(line: 4, column: 3, scope: !326)
// CHECK:STDOUT: !336 = !DILocation(line: 4, column: 19, scope: !326)
// CHECK:STDOUT: !338 = !DILocation(line: 5, column: 3, scope: !326)
// CHECK:STDOUT: !340 = !DILocation(line: 5, column: 7, scope: !326)
// CHECK:STDOUT: !341 = !DILocation(line: 6, column: 10, scope: !326)
// CHECK:STDOUT: !342 = !DILocation(line: 6, column: 3, scope: !326)
// CHECK:STDOUT: !343 = !{!327, !328}
// CHECK:STDOUT: !344 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15c9dcf53f38f780", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !318, retainedNodes: !350)
// CHECK:STDOUT: !345 = !DILocalVariable(arg: 1, scope: !344, type: !7)
// CHECK:STDOUT: !349 = !DILocation(line: 32, column: 1, scope: !344)
// CHECK:STDOUT: !350 = !{!345}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_nested_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_nested_constant_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !353 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !356
// CHECK:STDOUT:   ret void, !dbg !357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ { i32, i32 }, i32 }) %return, i32 %x) #0 !dbg !358 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.a50d84.2.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !365
// CHECK:STDOUT:   %tuple.elem0.b07.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.a50d84.2.tuple.elem, i64 0, !dbg !364
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.b07.tuple.elem, align 4, !dbg !364
// CHECK:STDOUT:   %tuple.elem0.a50d84.1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !365
// CHECK:STDOUT:   %tuple.elem1.529.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.a50d84.1.tuple.elem, i64 4, !dbg !364
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !365
// CHECK:STDOUT:   store i32 2, ptr %tuple.elem1.529.tuple.elem, align 4, !dbg !364
// CHECK:STDOUT:   %tuple.elem1.af4.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !365
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem1.af4.tuple.elem, align 4, !dbg !365
// CHECK:STDOUT:   ret void, !dbg !366
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!352}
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
// CHECK:STDOUT: !351 = !DIFile(filename: "return_nested_constant_element.carbon", directory: "")
// CHECK:STDOUT: !352 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !351, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !353 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !351, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !352)
// CHECK:STDOUT: !356 = !DILocation(line: 8, column: 10, scope: !353)
// CHECK:STDOUT: !357 = !DILocation(line: 8, column: 3, scope: !353)
// CHECK:STDOUT: !358 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !351, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !352, retainedNodes: !367)
// CHECK:STDOUT: !359 = !DILocalVariable(arg: 1, scope: !358, type: !6)
// CHECK:STDOUT: !364 = !DILocation(line: 4, column: 11, scope: !358)
// CHECK:STDOUT: !365 = !DILocation(line: 4, column: 10, scope: !358)
// CHECK:STDOUT: !366 = !DILocation(line: 4, column: 3, scope: !358)
// CHECK:STDOUT: !367 = !{!359}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_value_element.carbon'
// CHECK:STDOUT: source_filename = "template_value_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !370 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 4), !dbg !373
// CHECK:STDOUT:   ret void, !dbg !374
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !375 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !381
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !381
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !381
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem0.tuple.elem, align 4, !dbg !381
// CHECK:STDOUT:   ret void, !dbg !382
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!369}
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
// CHECK:STDOUT: !368 = !DIFile(filename: "template_value_element.carbon", directory: "")
// CHECK:STDOUT: !369 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !368, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !370 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !368, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !369)
// CHECK:STDOUT: !373 = !DILocation(line: 8, column: 10, scope: !370)
// CHECK:STDOUT: !374 = !DILocation(line: 8, column: 3, scope: !370)
// CHECK:STDOUT: !375 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !368, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !383)
// CHECK:STDOUT: !376 = !DILocalVariable(arg: 1, scope: !375, type: !6)
// CHECK:STDOUT: !381 = !DILocation(line: 4, column: 10, scope: !375)
// CHECK:STDOUT: !382 = !DILocation(line: 4, column: 3, scope: !375)
// CHECK:STDOUT: !383 = !{!376}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_constant_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !386 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !389
// CHECK:STDOUT:   ret void, !dbg !390
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !391 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.455b.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !397
// CHECK:STDOUT:   store i32 %x, ptr %.455b.a, align 4, !dbg !397
// CHECK:STDOUT:   %.4d4.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !397
// CHECK:STDOUT:   store i32 1, ptr %.4d4.b, align 4, !dbg !397
// CHECK:STDOUT:   ret void, !dbg !398
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!385}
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
// CHECK:STDOUT: !384 = !DIFile(filename: "return_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !385 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !384, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !386 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !384, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !385)
// CHECK:STDOUT: !389 = !DILocation(line: 13, column: 10, scope: !386)
// CHECK:STDOUT: !390 = !DILocation(line: 13, column: 3, scope: !386)
// CHECK:STDOUT: !391 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !384, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !385, retainedNodes: !399)
// CHECK:STDOUT: !392 = !DILocalVariable(arg: 1, scope: !391, type: !6)
// CHECK:STDOUT: !397 = !DILocation(line: 9, column: 10, scope: !391)
// CHECK:STDOUT: !398 = !DILocation(line: 9, column: 3, scope: !391)
// CHECK:STDOUT: !399 = !{!392}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_constant_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !402 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.55456748a8a2eb70(i32 4), !dbg !405
// CHECK:STDOUT:   ret i32 %M.call, !dbg !406
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.55456748a8a2eb70(i32 %x) #0 !dbg !407 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !412
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !412
// CHECK:STDOUT:   %.24e.a = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !414
// CHECK:STDOUT:   store i32 %x, ptr %.24e.a, align 4, !dbg !414
// CHECK:STDOUT:   %.5aa.b = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !414
// CHECK:STDOUT:   store i32 2, ptr %.5aa.b, align 4, !dbg !414
// CHECK:STDOUT:   %.44342.b = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !416
// CHECK:STDOUT:   %.700 = load i32, ptr %.44342.b, align 4, !dbg !416
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b7a9325e0fb8fc5b(ptr %p.var), !dbg !412
// CHECK:STDOUT:   ret i32 %.700, !dbg !417
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b7a9325e0fb8fc5b(ptr %t) #0 !dbg !419 {
// CHECK:STDOUT:   ret void, !dbg !424
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!401}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !400 = !DIFile(filename: "var_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !401 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !400, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !402 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !400, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !401)
// CHECK:STDOUT: !405 = !DILocation(line: 14, column: 10, scope: !402)
// CHECK:STDOUT: !406 = !DILocation(line: 14, column: 3, scope: !402)
// CHECK:STDOUT: !407 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !400, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !401, retainedNodes: !418)
// CHECK:STDOUT: !408 = !DILocalVariable(arg: 1, scope: !407, type: !6)
// CHECK:STDOUT: !412 = !DILocation(line: 9, column: 3, scope: !407)
// CHECK:STDOUT: !414 = !DILocation(line: 9, column: 17, scope: !407)
// CHECK:STDOUT: !416 = !DILocation(line: 10, column: 10, scope: !407)
// CHECK:STDOUT: !417 = !DILocation(line: 10, column: 3, scope: !407)
// CHECK:STDOUT: !418 = !{!408}
// CHECK:STDOUT: !419 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b7a9325e0fb8fc5b", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !401, retainedNodes: !425)
// CHECK:STDOUT: !420 = !DILocalVariable(arg: 1, scope: !419, type: !7)
// CHECK:STDOUT: !424 = !DILocation(line: 32, column: 1, scope: !419)
// CHECK:STDOUT: !425 = !{!420}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_of_associated_type.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Ints.Main:Container.Main"(ptr %self) #0 !dbg !428 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_38.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !433
// CHECK:STDOUT:   %.loc11_38.2 = load i32, ptr %.loc11_38.1.n, align 4, !dbg !433
// CHECK:STDOUT:   ret i32 %.loc11_38.2, !dbg !434
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %n) #0 !dbg !436 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.affb86d742fa9b06(ptr %return, ptr %n), !dbg !442
// CHECK:STDOUT:   ret void, !dbg !443
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.affb86d742fa9b06(ptr sret({ i32, i32 }) %return, ptr %x) #0 !dbg !445 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Ints.as.Container.impl.Get.call = call i32 @"_CGet.Ints.Main:Container.Main"(ptr %x), !dbg !450
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !451
// CHECK:STDOUT:   store i32 %Ints.as.Container.impl.Get.call, ptr %tuple.elem0.tuple.elem, align 4, !dbg !451
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !451
// CHECK:STDOUT:   store i32 5, ptr %tuple.elem1.tuple.elem, align 4, !dbg !451
// CHECK:STDOUT:   ret void, !dbg !452
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!427}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !426 = !DIFile(filename: "return_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !427 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !426, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !428 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Ints.Main:Container.Main", scope: null, file: !426, line: 11, type: !176, spFlags: DISPFlagDefinition, unit: !427, retainedNodes: !435)
// CHECK:STDOUT: !429 = !DILocalVariable(arg: 1, scope: !428, type: !7)
// CHECK:STDOUT: !433 = !DILocation(line: 11, column: 34, scope: !428)
// CHECK:STDOUT: !434 = !DILocation(line: 11, column: 27, scope: !428)
// CHECK:STDOUT: !435 = !{!429}
// CHECK:STDOUT: !436 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !426, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !427, retainedNodes: !444)
// CHECK:STDOUT: !437 = !DILocalVariable(arg: 1, scope: !436, type: !7)
// CHECK:STDOUT: !442 = !DILocation(line: 20, column: 10, scope: !436)
// CHECK:STDOUT: !443 = !DILocation(line: 20, column: 3, scope: !436)
// CHECK:STDOUT: !444 = !{!437}
// CHECK:STDOUT: !445 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.affb86d742fa9b06", scope: null, file: !426, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !427, retainedNodes: !453)
// CHECK:STDOUT: !446 = !DILocalVariable(arg: 1, scope: !445, type: !7)
// CHECK:STDOUT: !450 = !DILocation(line: 16, column: 11, scope: !445)
// CHECK:STDOUT: !451 = !DILocation(line: 16, column: 10, scope: !445)
// CHECK:STDOUT: !452 = !DILocation(line: 16, column: 3, scope: !445)
// CHECK:STDOUT: !453 = !{!446}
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
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %n) #0 !dbg !456 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.affb86d742fa9b06(ptr %n), !dbg !462
// CHECK:STDOUT:   ret i32 %G.call, !dbg !463
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.affb86d742fa9b06(ptr %x) #0 !dbg !465 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !470
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !470
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !471
// CHECK:STDOUT:   %tuple.elem1.loc12.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !471
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 @tuple.a84.loc12_3.1, i64 8, i1 false), !dbg !470
// CHECK:STDOUT:   %tuple.elem1.loc13.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !473
// CHECK:STDOUT:   %.loc13 = load i32, ptr %tuple.elem1.loc13.tuple.elem, align 4, !dbg !473
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t.var), !dbg !470
// CHECK:STDOUT:   ret i32 %.loc13, !dbg !474
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15c9dcf53f38f780(ptr %t) #0 !dbg !476 {
// CHECK:STDOUT:   ret void, !dbg !481
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!455}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !454 = !DIFile(filename: "var_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !455 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !454, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !456 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !454, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !455, retainedNodes: !464)
// CHECK:STDOUT: !457 = !DILocalVariable(arg: 1, scope: !456, type: !7)
// CHECK:STDOUT: !462 = !DILocation(line: 17, column: 10, scope: !456)
// CHECK:STDOUT: !463 = !DILocation(line: 17, column: 3, scope: !456)
// CHECK:STDOUT: !464 = !{!457}
// CHECK:STDOUT: !465 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.affb86d742fa9b06", scope: null, file: !454, line: 11, type: !176, spFlags: DISPFlagDefinition, unit: !455, retainedNodes: !475)
// CHECK:STDOUT: !466 = !DILocalVariable(arg: 1, scope: !465, type: !7)
// CHECK:STDOUT: !470 = !DILocation(line: 12, column: 3, scope: !465)
// CHECK:STDOUT: !471 = !DILocation(line: 12, column: 26, scope: !465)
// CHECK:STDOUT: !473 = !DILocation(line: 13, column: 10, scope: !465)
// CHECK:STDOUT: !474 = !DILocation(line: 13, column: 3, scope: !465)
// CHECK:STDOUT: !475 = !{!466}
// CHECK:STDOUT: !476 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15c9dcf53f38f780", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !455, retainedNodes: !482)
// CHECK:STDOUT: !477 = !DILocalVariable(arg: 1, scope: !476, type: !7)
// CHECK:STDOUT: !481 = !DILocation(line: 32, column: 1, scope: !476)
// CHECK:STDOUT: !482 = !{!477}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !485 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !488
// CHECK:STDOUT:   ret i32 %M.call, !dbg !489
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !490 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { [3 x i32], i32 }, align 4, !dbg !495
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !495
// CHECK:STDOUT:   %.c0d.a = getelementptr inbounds nuw i8, ptr %c.var, i64 0, !dbg !498
// CHECK:STDOUT:   %.13a.array.index = getelementptr inbounds i8, ptr %.c0d.a, i64 0, !dbg !497
// CHECK:STDOUT:   store i32 %x, ptr %.13a.array.index, align 4, !dbg !497
// CHECK:STDOUT:   %.272.array.index = getelementptr inbounds i8, ptr %.c0d.a, i64 4, !dbg !497
// CHECK:STDOUT:   %.024.array.index = getelementptr inbounds i8, ptr %.c0d.a, i64 8, !dbg !497
// CHECK:STDOUT:   store i32 2, ptr %.272.array.index, align 4, !dbg !497
// CHECK:STDOUT:   store i32 3, ptr %.024.array.index, align 4, !dbg !497
// CHECK:STDOUT:   %.ce1.n = getelementptr inbounds nuw i8, ptr %c.var, i64 12, !dbg !498
// CHECK:STDOUT:   store i32 3, ptr %.ce1.n, align 4, !dbg !498
// CHECK:STDOUT:   %.94f.n = getelementptr inbounds nuw i8, ptr %c.var, i64 12, !dbg !500
// CHECK:STDOUT:   %.402 = load i32, ptr %.94f.n, align 4, !dbg !500
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.af2e79c75b41983f(ptr %c.var), !dbg !495
// CHECK:STDOUT:   ret i32 %.402, !dbg !501
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.af2e79c75b41983f(ptr %t) #0 !dbg !503 {
// CHECK:STDOUT:   ret void, !dbg !508
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!484}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !483 = !DIFile(filename: "var_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !484 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !483, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !485 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !483, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !484)
// CHECK:STDOUT: !488 = !DILocation(line: 14, column: 10, scope: !485)
// CHECK:STDOUT: !489 = !DILocation(line: 14, column: 3, scope: !485)
// CHECK:STDOUT: !490 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !483, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !484, retainedNodes: !502)
// CHECK:STDOUT: !491 = !DILocalVariable(arg: 1, scope: !490, type: !6)
// CHECK:STDOUT: !495 = !DILocation(line: 9, column: 3, scope: !490)
// CHECK:STDOUT: !497 = !DILocation(line: 9, column: 25, scope: !490)
// CHECK:STDOUT: !498 = !DILocation(line: 9, column: 19, scope: !490)
// CHECK:STDOUT: !500 = !DILocation(line: 10, column: 10, scope: !490)
// CHECK:STDOUT: !501 = !DILocation(line: 10, column: 3, scope: !490)
// CHECK:STDOUT: !502 = !{!491}
// CHECK:STDOUT: !503 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.af2e79c75b41983f", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !484, retainedNodes: !509)
// CHECK:STDOUT: !504 = !DILocalVariable(arg: 1, scope: !503, type: !7)
// CHECK:STDOUT: !508 = !DILocation(line: 32, column: 1, scope: !503)
// CHECK:STDOUT: !509 = !{!504}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "return_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ [3 x i32], i32 }) %return) #0 !dbg !512 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 5), !dbg !515
// CHECK:STDOUT:   ret void, !dbg !516
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ [3 x i32], i32 }) %return, i32 %x) #0 !dbg !517 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.352.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !524
// CHECK:STDOUT:   %.9371a.array.index = getelementptr inbounds i8, ptr %.352.a, i64 0, !dbg !523
// CHECK:STDOUT:   %.0ae.array.index = getelementptr inbounds i8, ptr %.352.a, i64 4, !dbg !523
// CHECK:STDOUT:   store i32 %x, ptr %.0ae.array.index, align 4, !dbg !523
// CHECK:STDOUT:   %.823.array.index = getelementptr inbounds i8, ptr %.352.a, i64 8, !dbg !523
// CHECK:STDOUT:   store i32 4, ptr %.9371a.array.index, align 4, !dbg !523
// CHECK:STDOUT:   store i32 6, ptr %.823.array.index, align 4, !dbg !523
// CHECK:STDOUT:   %.88e.n = getelementptr inbounds nuw i8, ptr %return, i64 12, !dbg !524
// CHECK:STDOUT:   store i32 3, ptr %.88e.n, align 4, !dbg !524
// CHECK:STDOUT:   ret void, !dbg !525
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!511}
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
// CHECK:STDOUT: !510 = !DIFile(filename: "return_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !511 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !510, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !512 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !510, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !511)
// CHECK:STDOUT: !515 = !DILocation(line: 13, column: 10, scope: !512)
// CHECK:STDOUT: !516 = !DILocation(line: 13, column: 3, scope: !512)
// CHECK:STDOUT: !517 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !510, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !511, retainedNodes: !526)
// CHECK:STDOUT: !518 = !DILocalVariable(arg: 1, scope: !517, type: !6)
// CHECK:STDOUT: !523 = !DILocation(line: 9, column: 16, scope: !517)
// CHECK:STDOUT: !524 = !DILocation(line: 9, column: 10, scope: !517)
// CHECK:STDOUT: !525 = !DILocation(line: 9, column: 3, scope: !517)
// CHECK:STDOUT: !526 = !{!518}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_struct_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_struct_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !529 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !532
// CHECK:STDOUT:   ret i32 %M.call, !dbg !533
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !534 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !539
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !539
// CHECK:STDOUT:   %.d2a.c = getelementptr inbounds nuw i8, ptr %s.var, i64 0, !dbg !544
// CHECK:STDOUT:   %.084.a = getelementptr inbounds nuw i8, ptr %.d2a.c, i64 0, !dbg !542
// CHECK:STDOUT:   %.f53.array.index = getelementptr inbounds i8, ptr %.084.a, i64 0, !dbg !541
// CHECK:STDOUT:   store i32 %x, ptr %.f53.array.index, align 4, !dbg !541
// CHECK:STDOUT:   %.3f3.array.index = getelementptr inbounds i8, ptr %.084.a, i64 4, !dbg !541
// CHECK:STDOUT:   %.375.array.index = getelementptr inbounds i8, ptr %.084.a, i64 8, !dbg !541
// CHECK:STDOUT:   store i32 2, ptr %.3f3.array.index, align 4, !dbg !541
// CHECK:STDOUT:   store i32 3, ptr %.375.array.index, align 4, !dbg !541
// CHECK:STDOUT:   %.60a.n = getelementptr inbounds nuw i8, ptr %.d2a.c, i64 12, !dbg !542
// CHECK:STDOUT:   store i32 3, ptr %.60a.n, align 4, !dbg !542
// CHECK:STDOUT:   %.loc9_72.3.d = getelementptr inbounds nuw i8, ptr %s.var, i64 16, !dbg !544
// CHECK:STDOUT:   store i32 %x, ptr %.loc9_72.3.d, align 4, !dbg !544
// CHECK:STDOUT:   %.bd9.d = getelementptr inbounds nuw i8, ptr %s.var, i64 16, !dbg !546
// CHECK:STDOUT:   %.454 = load i32, ptr %.bd9.d, align 4, !dbg !546
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.dd758749afe6c9e4(ptr %s.var), !dbg !539
// CHECK:STDOUT:   ret i32 %.454, !dbg !547
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.dd758749afe6c9e4(ptr %t) #0 !dbg !549 {
// CHECK:STDOUT:   ret void, !dbg !554
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!528}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !527 = !DIFile(filename: "var_struct_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !528 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !527, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !529 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !527, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !528)
// CHECK:STDOUT: !532 = !DILocation(line: 14, column: 10, scope: !529)
// CHECK:STDOUT: !533 = !DILocation(line: 14, column: 3, scope: !529)
// CHECK:STDOUT: !534 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !527, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !528, retainedNodes: !548)
// CHECK:STDOUT: !535 = !DILocalVariable(arg: 1, scope: !534, type: !6)
// CHECK:STDOUT: !539 = !DILocation(line: 9, column: 3, scope: !534)
// CHECK:STDOUT: !541 = !DILocation(line: 9, column: 46, scope: !534)
// CHECK:STDOUT: !542 = !DILocation(line: 9, column: 40, scope: !534)
// CHECK:STDOUT: !544 = !DILocation(line: 9, column: 34, scope: !534)
// CHECK:STDOUT: !546 = !DILocation(line: 10, column: 10, scope: !534)
// CHECK:STDOUT: !547 = !DILocation(line: 10, column: 3, scope: !534)
// CHECK:STDOUT: !548 = !{!535}
// CHECK:STDOUT: !549 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.dd758749afe6c9e4", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !528, retainedNodes: !555)
// CHECK:STDOUT: !550 = !DILocalVariable(arg: 1, scope: !549, type: !7)
// CHECK:STDOUT: !554 = !DILocation(line: 32, column: 1, scope: !549)
// CHECK:STDOUT: !555 = !{!550}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !558 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !561
// CHECK:STDOUT:   ret i32 %M.call, !dbg !562
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !563 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !568
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !568
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !573
// CHECK:STDOUT:   %.6cc.a = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 0, !dbg !571
// CHECK:STDOUT:   %.031.array.index = getelementptr inbounds i8, ptr %.6cc.a, i64 0, !dbg !570
// CHECK:STDOUT:   %.e7a.array.index = getelementptr inbounds i8, ptr %.6cc.a, i64 4, !dbg !570
// CHECK:STDOUT:   %.7cc.array.index = getelementptr inbounds i8, ptr %.6cc.a, i64 8, !dbg !570
// CHECK:STDOUT:   store i32 %x, ptr %.7cc.array.index, align 4, !dbg !570
// CHECK:STDOUT:   store i32 1, ptr %.031.array.index, align 4, !dbg !570
// CHECK:STDOUT:   store i32 2, ptr %.e7a.array.index, align 4, !dbg !570
// CHECK:STDOUT:   %.ece.n = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 12, !dbg !571
// CHECK:STDOUT:   store i32 3, ptr %.ece.n, align 4, !dbg !571
// CHECK:STDOUT:   %tuple.elem1.loc9.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 16, !dbg !573
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.loc9.tuple.elem, align 4, !dbg !573
// CHECK:STDOUT:   %tuple.elem1.loc10.tuple.elem = getelementptr inbounds nuw i8, ptr %t.var, i64 16, !dbg !575
// CHECK:STDOUT:   %.loc10 = load i32, ptr %tuple.elem1.loc10.tuple.elem, align 4, !dbg !575
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.05bef0150439ed3f(ptr %t.var), !dbg !568
// CHECK:STDOUT:   ret i32 %.loc10, !dbg !576
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.05bef0150439ed3f(ptr %t) #0 !dbg !578 {
// CHECK:STDOUT:   ret void, !dbg !583
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!557}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !556 = !DIFile(filename: "var_tuple_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !557 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !556, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !558 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !556, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !557)
// CHECK:STDOUT: !561 = !DILocation(line: 14, column: 10, scope: !558)
// CHECK:STDOUT: !562 = !DILocation(line: 14, column: 3, scope: !558)
// CHECK:STDOUT: !563 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !556, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !557, retainedNodes: !577)
// CHECK:STDOUT: !564 = !DILocalVariable(arg: 1, scope: !563, type: !6)
// CHECK:STDOUT: !568 = !DILocation(line: 9, column: 3, scope: !563)
// CHECK:STDOUT: !570 = !DILocation(line: 9, column: 33, scope: !563)
// CHECK:STDOUT: !571 = !DILocation(line: 9, column: 27, scope: !563)
// CHECK:STDOUT: !573 = !DILocation(line: 9, column: 26, scope: !563)
// CHECK:STDOUT: !575 = !DILocation(line: 10, column: 10, scope: !563)
// CHECK:STDOUT: !576 = !DILocation(line: 10, column: 3, scope: !563)
// CHECK:STDOUT: !577 = !{!564}
// CHECK:STDOUT: !578 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.05bef0150439ed3f", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !557, retainedNodes: !584)
// CHECK:STDOUT: !579 = !DILocalVariable(arg: 1, scope: !578, type: !7)
// CHECK:STDOUT: !583 = !DILocation(line: 32, column: 1, scope: !578)
// CHECK:STDOUT: !584 = !{!579}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !587 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !590
// CHECK:STDOUT:   ret i32 %M.call, !dbg !591
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !592 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [2 x { [3 x i32], i32 }], align 4, !dbg !597
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !597
// CHECK:STDOUT:   %.d37.array.index = getelementptr inbounds i8, ptr %v.var, i64 0, !dbg !603
// CHECK:STDOUT:   %.f12.a = getelementptr inbounds nuw i8, ptr %.d37.array.index, i64 0, !dbg !600
// CHECK:STDOUT:   %.323.array.index = getelementptr inbounds i8, ptr %.f12.a, i64 0, !dbg !599
// CHECK:STDOUT:   store i32 %x, ptr %.323.array.index, align 4, !dbg !599
// CHECK:STDOUT:   %.699.array.index = getelementptr inbounds i8, ptr %.f12.a, i64 4, !dbg !599
// CHECK:STDOUT:   %.4d7.array.index = getelementptr inbounds i8, ptr %.f12.a, i64 8, !dbg !599
// CHECK:STDOUT:   store i32 2, ptr %.699.array.index, align 4, !dbg !599
// CHECK:STDOUT:   store i32 3, ptr %.4d7.array.index, align 4, !dbg !599
// CHECK:STDOUT:   %.b3e.n = getelementptr inbounds nuw i8, ptr %.d37.array.index, i64 12, !dbg !600
// CHECK:STDOUT:   store i32 3, ptr %.b3e.n, align 4, !dbg !600
// CHECK:STDOUT:   %.ad7.array.index = getelementptr inbounds i8, ptr %v.var, i64 16, !dbg !603
// CHECK:STDOUT:   %.afa.a = getelementptr inbounds nuw i8, ptr %.ad7.array.index, i64 0, !dbg !602
// CHECK:STDOUT:   %.a2a.array.index = getelementptr inbounds i8, ptr %.afa.a, i64 0, !dbg !604
// CHECK:STDOUT:   %.682.array.index = getelementptr inbounds i8, ptr %.afa.a, i64 4, !dbg !604
// CHECK:STDOUT:   %.f7f.array.index = getelementptr inbounds i8, ptr %.afa.a, i64 8, !dbg !604
// CHECK:STDOUT:   %.0b0.n = getelementptr inbounds nuw i8, ptr %.ad7.array.index, i64 12, !dbg !602
// CHECK:STDOUT:   store i32 %x, ptr %.0b0.n, align 4, !dbg !602
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.afa.a, ptr align 4 @array.d3a, i64 12, i1 false), !dbg !602
// CHECK:STDOUT:   %.aa9.array.index = getelementptr inbounds i8, ptr %v.var, i64 16, !dbg !606
// CHECK:STDOUT:   %.676.n = getelementptr inbounds nuw i8, ptr %.aa9.array.index, i64 12, !dbg !606
// CHECK:STDOUT:   %.ce9 = load i32, ptr %.676.n, align 4, !dbg !606
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab8720852b7b462d(ptr %v.var), !dbg !597
// CHECK:STDOUT:   ret i32 %.ce9, !dbg !607
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ab8720852b7b462d(ptr %t) #0 !dbg !609 {
// CHECK:STDOUT:   ret void, !dbg !614
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!586}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !585 = !DIFile(filename: "var_array_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !586 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !585, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !587 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !585, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !586)
// CHECK:STDOUT: !590 = !DILocation(line: 14, column: 10, scope: !587)
// CHECK:STDOUT: !591 = !DILocation(line: 14, column: 3, scope: !587)
// CHECK:STDOUT: !592 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !585, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !586, retainedNodes: !608)
// CHECK:STDOUT: !593 = !DILocalVariable(arg: 1, scope: !592, type: !6)
// CHECK:STDOUT: !597 = !DILocation(line: 9, column: 3, scope: !592)
// CHECK:STDOUT: !599 = !DILocation(line: 9, column: 36, scope: !592)
// CHECK:STDOUT: !600 = !DILocation(line: 9, column: 30, scope: !592)
// CHECK:STDOUT: !602 = !DILocation(line: 9, column: 56, scope: !592)
// CHECK:STDOUT: !603 = !DILocation(line: 9, column: 29, scope: !592)
// CHECK:STDOUT: !604 = !DILocation(line: 9, column: 62, scope: !592)
// CHECK:STDOUT: !606 = !DILocation(line: 10, column: 10, scope: !592)
// CHECK:STDOUT: !607 = !DILocation(line: 10, column: 3, scope: !592)
// CHECK:STDOUT: !608 = !{!593}
// CHECK:STDOUT: !609 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ab8720852b7b462d", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !586, retainedNodes: !615)
// CHECK:STDOUT: !610 = !DILocalVariable(arg: 1, scope: !609, type: !7)
// CHECK:STDOUT: !614 = !DILocation(line: 32, column: 1, scope: !609)
// CHECK:STDOUT: !615 = !{!610}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_template_value_field.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_template_value_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !618 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !621
// CHECK:STDOUT:   ret i32 %M.call, !dbg !622
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !623 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.232.temp = alloca { i32, i32 }, align 4, !dbg !629
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.232.temp), !dbg !629
// CHECK:STDOUT:   %.4b3.a = getelementptr inbounds nuw i8, ptr %.232.temp, i64 0, !dbg !629
// CHECK:STDOUT:   store i32 %x, ptr %.4b3.a, align 4, !dbg !629
// CHECK:STDOUT:   %.8b4.b = getelementptr inbounds nuw i8, ptr %.232.temp, i64 4, !dbg !629
// CHECK:STDOUT:   store i32 3, ptr %.8b4.b, align 4, !dbg !629
// CHECK:STDOUT:   %.54e.a = getelementptr inbounds nuw i8, ptr %.232.temp, i64 0, !dbg !632
// CHECK:STDOUT:   %.4be = load i32, ptr %.54e.a, align 4, !dbg !632
// CHECK:STDOUT:   ret i32 %.4be, !dbg !633
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!617}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !616 = !DIFile(filename: "let_class_value_with_template_value_field.carbon", directory: "")
// CHECK:STDOUT: !617 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !616, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !618 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !616, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !617)
// CHECK:STDOUT: !621 = !DILocation(line: 14, column: 10, scope: !618)
// CHECK:STDOUT: !622 = !DILocation(line: 14, column: 3, scope: !618)
// CHECK:STDOUT: !623 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !616, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !617, retainedNodes: !634)
// CHECK:STDOUT: !624 = !DILocalVariable(arg: 1, scope: !623, type: !6)
// CHECK:STDOUT: !629 = !DILocation(line: 9, column: 17, scope: !623)
// CHECK:STDOUT: !632 = !DILocation(line: 10, column: 10, scope: !623)
// CHECK:STDOUT: !633 = !DILocation(line: 10, column: 3, scope: !623)
// CHECK:STDOUT: !634 = !{!624}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !637 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main.55456748a8a2eb70(i32 3), !dbg !640
// CHECK:STDOUT:   ret i32 %Get.call, !dbg !641
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Main.55456748a8a2eb70(i32 %x) #0 !dbg !642 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.ac9.temp = alloca { i32, i32 }, align 4, !dbg !647
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.ac9.temp), !dbg !647
// CHECK:STDOUT:   %.edf.item = getelementptr inbounds nuw i8, ptr %.ac9.temp, i64 0, !dbg !647
// CHECK:STDOUT:   %.180.n = getelementptr inbounds nuw i8, ptr %.ac9.temp, i64 4, !dbg !647
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.ac9.temp, ptr align 4 @Box.val.634, i64 8, i1 false), !dbg !647
// CHECK:STDOUT:   %.e04 = load i32, ptr @Box.val.634, align 4, !dbg !650
// CHECK:STDOUT:   %.560 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.634, i64 4), align 4, !dbg !651
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.e04, %.560, !dbg !650
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !652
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!636}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !635 = !DIFile(filename: "let_class_value_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !636 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !635, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !637 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !635, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !636)
// CHECK:STDOUT: !640 = !DILocation(line: 14, column: 10, scope: !637)
// CHECK:STDOUT: !641 = !DILocation(line: 14, column: 3, scope: !637)
// CHECK:STDOUT: !642 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.55456748a8a2eb70", scope: null, file: !635, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !636, retainedNodes: !653)
// CHECK:STDOUT: !643 = !DILocalVariable(arg: 1, scope: !642, type: !6)
// CHECK:STDOUT: !647 = !DILocation(line: 9, column: 19, scope: !642)
// CHECK:STDOUT: !650 = !DILocation(line: 10, column: 10, scope: !642)
// CHECK:STDOUT: !651 = !DILocation(line: 10, column: 19, scope: !642)
// CHECK:STDOUT: !652 = !DILocation(line: 10, column: 3, scope: !642)
// CHECK:STDOUT: !653 = !{!643}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !656 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !659
// CHECK:STDOUT:   ret i32 %G.call, !dbg !660
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !661 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.2.temp = alloca { i32, i32 }, align 4, !dbg !664
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_21.2.temp), !dbg !664
// CHECK:STDOUT:   %.loc9_21.3.a = getelementptr inbounds nuw i8, ptr %.loc9_21.2.temp, i64 0, !dbg !664
// CHECK:STDOUT:   %.e04.a = getelementptr inbounds nuw i8, ptr %.loc9_21.2.temp, i64 0, !dbg !664
// CHECK:STDOUT:   %.loc9_21.5.b = getelementptr inbounds nuw i8, ptr %.loc9_21.2.temp, i64 4, !dbg !664
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc9_21.2.temp, ptr align 4 @C.val.408.loc9_21.8, i64 8, i1 false), !dbg !664
// CHECK:STDOUT:   %.loc10_11.2 = load i32, ptr @C.val.408.loc9_21.8, align 4, !dbg !667
// CHECK:STDOUT:   %.loc10_17.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @C.val.408.loc9_21.8, i64 4), align 4, !dbg !668
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_11.2, %.loc10_17.2, !dbg !667
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !669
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!655}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !654 = !DIFile(filename: "let_class_value_with_field_default_from_template_value.carbon", directory: "")
// CHECK:STDOUT: !655 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !654, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !656 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !654, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !655)
// CHECK:STDOUT: !659 = !DILocation(line: 14, column: 10, scope: !656)
// CHECK:STDOUT: !660 = !DILocation(line: 14, column: 3, scope: !656)
// CHECK:STDOUT: !661 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !654, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !655)
// CHECK:STDOUT: !664 = !DILocation(line: 9, column: 14, scope: !661)
// CHECK:STDOUT: !667 = !DILocation(line: 10, column: 10, scope: !661)
// CHECK:STDOUT: !668 = !DILocation(line: 10, column: 16, scope: !661)
// CHECK:STDOUT: !669 = !DILocation(line: 10, column: 3, scope: !661)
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
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !672 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !678
// CHECK:STDOUT:   ret i32 %G.call, !dbg !679
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x) #0 !dbg !681 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !686
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !686
// CHECK:STDOUT:   %.4e0.item = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !687
// CHECK:STDOUT:   %.fcf.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !687
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !686
// CHECK:STDOUT:   %.5e7.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !689
// CHECK:STDOUT:   %.112 = load i32, ptr %.5e7.n, align 4, !dbg !689
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bef48b1c6c00477e(ptr %b.var), !dbg !686
// CHECK:STDOUT:   ret i32 %.112, !dbg !690
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bef48b1c6c00477e(ptr %t) #0 !dbg !692 {
// CHECK:STDOUT:   ret void, !dbg !697
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!671}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !670 = !DIFile(filename: "var_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !671 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !670, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !672 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !670, line: 21, type: !176, spFlags: DISPFlagDefinition, unit: !671, retainedNodes: !680)
// CHECK:STDOUT: !673 = !DILocalVariable(arg: 1, scope: !672, type: !7)
// CHECK:STDOUT: !678 = !DILocation(line: 22, column: 10, scope: !672)
// CHECK:STDOUT: !679 = !DILocation(line: 22, column: 3, scope: !672)
// CHECK:STDOUT: !680 = !{!673}
// CHECK:STDOUT: !681 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !670, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !671, retainedNodes: !691)
// CHECK:STDOUT: !682 = !DILocalVariable(arg: 1, scope: !681, type: !7)
// CHECK:STDOUT: !686 = !DILocation(line: 17, column: 3, scope: !681)
// CHECK:STDOUT: !687 = !DILocation(line: 17, column: 19, scope: !681)
// CHECK:STDOUT: !689 = !DILocation(line: 18, column: 10, scope: !681)
// CHECK:STDOUT: !690 = !DILocation(line: 18, column: 3, scope: !681)
// CHECK:STDOUT: !691 = !{!682}
// CHECK:STDOUT: !692 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bef48b1c6c00477e", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !671, retainedNodes: !698)
// CHECK:STDOUT: !693 = !DILocalVariable(arg: 1, scope: !692, type: !7)
// CHECK:STDOUT: !697 = !DILocation(line: 32, column: 1, scope: !692)
// CHECK:STDOUT: !698 = !{!693}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_template_associated_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %h) #0 !dbg !701 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Main.c322af9c8c652b13(ptr %return, ptr %h, i32 4), !dbg !707
// CHECK:STDOUT:   ret void, !dbg !710
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.c322af9c8c652b13(ptr sret({ i32, i32 }) %return, ptr %x, i32 %y) #0 !dbg !712 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.441.item = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !720
// CHECK:STDOUT:   store i32 %y, ptr %.441.item, align 4, !dbg !720
// CHECK:STDOUT:   %.149.n = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !720
// CHECK:STDOUT:   store i32 5, ptr %.149.n, align 4, !dbg !720
// CHECK:STDOUT:   ret void, !dbg !721
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!700}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !699 = !DIFile(filename: "return_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !700 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !699, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !701 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !699, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !700, retainedNodes: !711)
// CHECK:STDOUT: !702 = !DILocalVariable(arg: 1, scope: !701, type: !7)
// CHECK:STDOUT: !707 = !DILocation(line: 21, column: 10, scope: !701)
// CHECK:STDOUT: !708 = !{!7, !7, !6}
// CHECK:STDOUT: !709 = !DISubroutineType(types: !708)
// CHECK:STDOUT: !710 = !DILocation(line: 21, column: 3, scope: !701)
// CHECK:STDOUT: !711 = !{!702}
// CHECK:STDOUT: !712 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !699, line: 16, type: !709, spFlags: DISPFlagDefinition, unit: !700, retainedNodes: !722)
// CHECK:STDOUT: !713 = !DILocalVariable(arg: 1, scope: !712, type: !7)
// CHECK:STDOUT: !714 = !DILocalVariable(arg: 2, scope: !712, type: !6)
// CHECK:STDOUT: !720 = !DILocation(line: 17, column: 10, scope: !712)
// CHECK:STDOUT: !721 = !DILocation(line: 17, column: 3, scope: !712)
// CHECK:STDOUT: !722 = !{!713, !714}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_factory_associated_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_factory_associated_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !725 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Box.Main.c322af9c8c652b13(ptr %return, i32 4), !dbg !728
// CHECK:STDOUT:   ret void, !dbg !729
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.c322af9c8c652b13(ptr sret({ i32, i32 }) %return, i32 %item) #0 !dbg !730 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.2bd.item = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !736
// CHECK:STDOUT:   store i32 %item, ptr %.2bd.item, align 4, !dbg !736
// CHECK:STDOUT:   %.da4.n = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !736
// CHECK:STDOUT:   store i32 5, ptr %.da4.n, align 4, !dbg !736
// CHECK:STDOUT:   ret void, !dbg !737
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!724}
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
// CHECK:STDOUT: !723 = !DIFile(filename: "class_template_factory_associated_field.carbon", directory: "")
// CHECK:STDOUT: !724 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !723, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !725 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !723, line: 20, type: !30, spFlags: DISPFlagDefinition, unit: !724)
// CHECK:STDOUT: !728 = !DILocation(line: 21, column: 10, scope: !725)
// CHECK:STDOUT: !729 = !DILocation(line: 21, column: 3, scope: !725)
// CHECK:STDOUT: !730 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.c322af9c8c652b13", scope: null, file: !723, line: 15, type: !36, spFlags: DISPFlagDefinition, unit: !724, retainedNodes: !738)
// CHECK:STDOUT: !731 = !DILocalVariable(arg: 1, scope: !730, type: !6)
// CHECK:STDOUT: !736 = !DILocation(line: 16, column: 12, scope: !730)
// CHECK:STDOUT: !737 = !DILocation(line: 16, column: 5, scope: !730)
// CHECK:STDOUT: !738 = !{!731}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_associated_pointer_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_associated_pointer_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h, ptr %p) #0 !dbg !743 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h, ptr %p), !dbg !752
// CHECK:STDOUT:   ret i32 %G.call, !dbg !753
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x, ptr %p) #0 !dbg !755 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { ptr, i32 }, align 8, !dbg !762
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !762
// CHECK:STDOUT:   %.a82.p = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !764
// CHECK:STDOUT:   store ptr %p, ptr %.a82.p, align 8, !dbg !764
// CHECK:STDOUT:   %.cf0.n = getelementptr inbounds nuw i8, ptr %b.var, i64 8, !dbg !764
// CHECK:STDOUT:   store i32 5, ptr %.cf0.n, align 4, !dbg !764
// CHECK:STDOUT:   %.54b.n = getelementptr inbounds nuw i8, ptr %b.var, i64 8, !dbg !766
// CHECK:STDOUT:   %.9e9 = load i32, ptr %.54b.n, align 4, !dbg !766
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.655526ace63cbd39(ptr %b.var), !dbg !762
// CHECK:STDOUT:   ret i32 %.9e9, !dbg !767
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.655526ace63cbd39(ptr %t) #0 !dbg !769 {
// CHECK:STDOUT:   ret void, !dbg !774
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!740}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !739 = !DIFile(filename: "class_template_associated_pointer_field.carbon", directory: "")
// CHECK:STDOUT: !740 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !739, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !741 = !{!6, !7, !7}
// CHECK:STDOUT: !742 = !DISubroutineType(types: !741)
// CHECK:STDOUT: !743 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !739, line: 21, type: !742, spFlags: DISPFlagDefinition, unit: !740, retainedNodes: !754)
// CHECK:STDOUT: !744 = !DILocalVariable(arg: 1, scope: !743, type: !7)
// CHECK:STDOUT: !745 = !DILocalVariable(arg: 2, scope: !743, type: !7)
// CHECK:STDOUT: !752 = !DILocation(line: 22, column: 10, scope: !743)
// CHECK:STDOUT: !753 = !DILocation(line: 22, column: 3, scope: !743)
// CHECK:STDOUT: !754 = !{!744, !745}
// CHECK:STDOUT: !755 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !739, line: 16, type: !742, spFlags: DISPFlagDefinition, unit: !740, retainedNodes: !768)
// CHECK:STDOUT: !756 = !DILocalVariable(arg: 1, scope: !755, type: !7)
// CHECK:STDOUT: !757 = !DILocalVariable(arg: 2, scope: !755, type: !7)
// CHECK:STDOUT: !762 = !DILocation(line: 17, column: 3, scope: !755)
// CHECK:STDOUT: !764 = !DILocation(line: 17, column: 22, scope: !755)
// CHECK:STDOUT: !766 = !DILocation(line: 18, column: 10, scope: !755)
// CHECK:STDOUT: !767 = !DILocation(line: 18, column: 3, scope: !755)
// CHECK:STDOUT: !768 = !{!756, !757}
// CHECK:STDOUT: !769 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.655526ace63cbd39", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !740, retainedNodes: !775)
// CHECK:STDOUT: !770 = !DILocalVariable(arg: 1, scope: !769, type: !7)
// CHECK:STDOUT: !774 = !DILocation(line: 32, column: 1, scope: !769)
// CHECK:STDOUT: !775 = !{!770}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !778 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(), !dbg !781
// CHECK:STDOUT:   ret i32 %G.call, !dbg !782
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540() #0 !dbg !783 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !786
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !786
// CHECK:STDOUT:   %.1f7.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !787
// CHECK:STDOUT:   %.920.a = getelementptr inbounds nuw i8, ptr %.1f7.c, i64 0, !dbg !788
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !786
// CHECK:STDOUT:   %.675.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !790
// CHECK:STDOUT:   %.33d.a = getelementptr inbounds nuw i8, ptr %.675.c, i64 0, !dbg !790
// CHECK:STDOUT:   %.738 = load i32, ptr %.33d.a, align 4, !dbg !790
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %o.var), !dbg !786
// CHECK:STDOUT:   ret i32 %.738, !dbg !791
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %t) #0 !dbg !792 {
// CHECK:STDOUT:   ret void, !dbg !797
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!777}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !776 = !DIFile(filename: "nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !777 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !776, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !778 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !776, line: 16, type: !98, spFlags: DISPFlagDefinition, unit: !777)
// CHECK:STDOUT: !781 = !DILocation(line: 17, column: 10, scope: !778)
// CHECK:STDOUT: !782 = !DILocation(line: 17, column: 3, scope: !778)
// CHECK:STDOUT: !783 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !776, line: 11, type: !98, spFlags: DISPFlagDefinition, unit: !777)
// CHECK:STDOUT: !786 = !DILocation(line: 12, column: 3, scope: !783)
// CHECK:STDOUT: !787 = !DILocation(line: 12, column: 21, scope: !783)
// CHECK:STDOUT: !788 = !DILocation(line: 12, column: 27, scope: !783)
// CHECK:STDOUT: !790 = !DILocation(line: 13, column: 10, scope: !783)
// CHECK:STDOUT: !791 = !DILocation(line: 13, column: 3, scope: !783)
// CHECK:STDOUT: !792 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.16e4d40979cc7eb0", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !777, retainedNodes: !798)
// CHECK:STDOUT: !793 = !DILocalVariable(arg: 1, scope: !792, type: !7)
// CHECK:STDOUT: !797 = !DILocation(line: 32, column: 1, scope: !792)
// CHECK:STDOUT: !798 = !{!793}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !801 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(i32 6), !dbg !804
// CHECK:STDOUT:   ret i32 %G.call, !dbg !805
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540(i32 %x) #0 !dbg !806 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !811
// CHECK:STDOUT:   %.780.assign.temp = alloca { { i32 } }, align 4, !dbg !815
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !811
// CHECK:STDOUT:   %.1f7.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !812
// CHECK:STDOUT:   %.920.a = getelementptr inbounds nuw i8, ptr %.1f7.c, i64 0, !dbg !813
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !811
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.780.assign.temp), !dbg !815
// CHECK:STDOUT:   %.076.c = getelementptr inbounds nuw i8, ptr %.780.assign.temp, i64 0, !dbg !818
// CHECK:STDOUT:   %.6b3.a = getelementptr inbounds nuw i8, ptr %.076.c, i64 0, !dbg !817
// CHECK:STDOUT:   store i32 %x, ptr %.6b3.a, align 4, !dbg !817
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 %.780.assign.temp, i64 4, i1 false), !dbg !815
// CHECK:STDOUT:   %.675.c = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !819
// CHECK:STDOUT:   %.33d.a = getelementptr inbounds nuw i8, ptr %.675.c, i64 0, !dbg !819
// CHECK:STDOUT:   %.738 = load i32, ptr %.33d.a, align 4, !dbg !819
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %o.var), !dbg !811
// CHECK:STDOUT:   ret i32 %.738, !dbg !820
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.16e4d40979cc7eb0(ptr %t) #0 !dbg !822 {
// CHECK:STDOUT:   ret void, !dbg !827
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!800}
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
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !799 = !DIFile(filename: "assign_nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !800 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !799, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !801 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !799, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !800)
// CHECK:STDOUT: !804 = !DILocation(line: 18, column: 10, scope: !801)
// CHECK:STDOUT: !805 = !DILocation(line: 18, column: 3, scope: !801)
// CHECK:STDOUT: !806 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !799, line: 11, type: !104, spFlags: DISPFlagDefinition, unit: !800, retainedNodes: !821)
// CHECK:STDOUT: !807 = !DILocalVariable(arg: 1, scope: !806, type: !6)
// CHECK:STDOUT: !811 = !DILocation(line: 12, column: 3, scope: !806)
// CHECK:STDOUT: !812 = !DILocation(line: 12, column: 21, scope: !806)
// CHECK:STDOUT: !813 = !DILocation(line: 12, column: 27, scope: !806)
// CHECK:STDOUT: !815 = !DILocation(line: 13, column: 3, scope: !806)
// CHECK:STDOUT: !817 = !DILocation(line: 13, column: 13, scope: !806)
// CHECK:STDOUT: !818 = !DILocation(line: 13, column: 7, scope: !806)
// CHECK:STDOUT: !819 = !DILocation(line: 14, column: 10, scope: !806)
// CHECK:STDOUT: !820 = !DILocation(line: 14, column: 3, scope: !806)
// CHECK:STDOUT: !821 = !{!807}
// CHECK:STDOUT: !822 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.16e4d40979cc7eb0", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !800, retainedNodes: !828)
// CHECK:STDOUT: !823 = !DILocalVariable(arg: 1, scope: !822, type: !7)
// CHECK:STDOUT: !827 = !DILocation(line: 32, column: 1, scope: !822)
// CHECK:STDOUT: !828 = !{!823}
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
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !831 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !837
// CHECK:STDOUT:   ret i32 %G.call, !dbg !838
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %t) #0 !dbg !840 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !845
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !845
// CHECK:STDOUT:   %.176.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !846
// CHECK:STDOUT:   %.b05.x = getelementptr inbounds nuw i8, ptr %.176.c, i64 0, !dbg !847
// CHECK:STDOUT:   %.79b.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !846
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !845
// CHECK:STDOUT:   %.76f.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !849
// CHECK:STDOUT:   %.656.x = getelementptr inbounds nuw i8, ptr %.76f.c, i64 0, !dbg !849
// CHECK:STDOUT:   %.fa1.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !850
// CHECK:STDOUT:   %.f0e = load i32, ptr %.656.x, align 4, !dbg !849
// CHECK:STDOUT:   %.c37 = load i32, ptr %.fa1.k, align 4, !dbg !850
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.f0e, %.c37, !dbg !849
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %d.var), !dbg !845
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !851
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %t) #0 !dbg !853 {
// CHECK:STDOUT:   ret void, !dbg !858
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!830}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !829 = !DIFile(filename: "var_class_template_field_of_class_of_associated_pointer.carbon", directory: "")
// CHECK:STDOUT: !830 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !829, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !831 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !829, line: 25, type: !176, spFlags: DISPFlagDefinition, unit: !830, retainedNodes: !839)
// CHECK:STDOUT: !832 = !DILocalVariable(arg: 1, scope: !831, type: !7)
// CHECK:STDOUT: !837 = !DILocation(line: 26, column: 10, scope: !831)
// CHECK:STDOUT: !838 = !DILocation(line: 26, column: 3, scope: !831)
// CHECK:STDOUT: !839 = !{!832}
// CHECK:STDOUT: !840 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !829, line: 20, type: !176, spFlags: DISPFlagDefinition, unit: !830, retainedNodes: !852)
// CHECK:STDOUT: !841 = !DILocalVariable(arg: 1, scope: !840, type: !7)
// CHECK:STDOUT: !845 = !DILocation(line: 21, column: 3, scope: !840)
// CHECK:STDOUT: !846 = !DILocation(line: 21, column: 17, scope: !840)
// CHECK:STDOUT: !847 = !DILocation(line: 21, column: 23, scope: !840)
// CHECK:STDOUT: !849 = !DILocation(line: 22, column: 10, scope: !840)
// CHECK:STDOUT: !850 = !DILocation(line: 22, column: 18, scope: !840)
// CHECK:STDOUT: !851 = !DILocation(line: 22, column: 3, scope: !840)
// CHECK:STDOUT: !852 = !{!841}
// CHECK:STDOUT: !853 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3f3bf06287d59507", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !830, retainedNodes: !859)
// CHECK:STDOUT: !854 = !DILocalVariable(arg: 1, scope: !853, type: !7)
// CHECK:STDOUT: !858 = !DILocation(line: 32, column: 1, scope: !853)
// CHECK:STDOUT: !859 = !{!854}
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
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !862 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !868
// CHECK:STDOUT:   ret i32 %G.call, !dbg !869
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %t) #0 !dbg !871 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !876
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !876
// CHECK:STDOUT:   %.779.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !877
// CHECK:STDOUT:   %.992.x = getelementptr inbounds nuw i8, ptr %.779.c, i64 0, !dbg !878
// CHECK:STDOUT:   %.79b.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !877
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !876
// CHECK:STDOUT:   %.792.c = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !880
// CHECK:STDOUT:   %.50a.x = getelementptr inbounds nuw i8, ptr %.792.c, i64 0, !dbg !880
// CHECK:STDOUT:   %.fa1.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !881
// CHECK:STDOUT:   %.f3d = load i32, ptr %.50a.x, align 4, !dbg !880
// CHECK:STDOUT:   %.c37 = load i32, ptr %.fa1.k, align 4, !dbg !881
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.f3d, %.c37, !dbg !880
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %d.var), !dbg !876
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !882
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3f3bf06287d59507(ptr %t) #0 !dbg !884 {
// CHECK:STDOUT:   ret void, !dbg !889
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!861}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !860 = !DIFile(filename: "var_class_template_field_of_class_of_associated_struct.carbon", directory: "")
// CHECK:STDOUT: !861 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !860, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !862 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !860, line: 25, type: !176, spFlags: DISPFlagDefinition, unit: !861, retainedNodes: !870)
// CHECK:STDOUT: !863 = !DILocalVariable(arg: 1, scope: !862, type: !7)
// CHECK:STDOUT: !868 = !DILocation(line: 26, column: 10, scope: !862)
// CHECK:STDOUT: !869 = !DILocation(line: 26, column: 3, scope: !862)
// CHECK:STDOUT: !870 = !{!863}
// CHECK:STDOUT: !871 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !860, line: 20, type: !176, spFlags: DISPFlagDefinition, unit: !861, retainedNodes: !883)
// CHECK:STDOUT: !872 = !DILocalVariable(arg: 1, scope: !871, type: !7)
// CHECK:STDOUT: !876 = !DILocation(line: 21, column: 3, scope: !871)
// CHECK:STDOUT: !877 = !DILocation(line: 21, column: 17, scope: !871)
// CHECK:STDOUT: !878 = !DILocation(line: 21, column: 23, scope: !871)
// CHECK:STDOUT: !880 = !DILocation(line: 22, column: 10, scope: !871)
// CHECK:STDOUT: !881 = !DILocation(line: 22, column: 18, scope: !871)
// CHECK:STDOUT: !882 = !DILocation(line: 22, column: 3, scope: !871)
// CHECK:STDOUT: !883 = !{!872}
// CHECK:STDOUT: !884 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3f3bf06287d59507", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !861, retainedNodes: !890)
// CHECK:STDOUT: !885 = !DILocalVariable(arg: 1, scope: !884, type: !7)
// CHECK:STDOUT: !889 = !DILocation(line: 32, column: 1, scope: !884)
// CHECK:STDOUT: !890 = !{!885}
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
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !893 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !899
// CHECK:STDOUT:   ret i32 %G.call, !dbg !900
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x) #0 !dbg !902 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !907
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !907
// CHECK:STDOUT:   %.4e0.item = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !908
// CHECK:STDOUT:   %.fcf1.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !908
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !907
// CHECK:STDOUT:   %.5e7.n = getelementptr inbounds nuw i8, ptr %b.var, i64 4, !dbg !910
// CHECK:STDOUT:   %.d10 = load i32, ptr %.5e7.n, align 4, !dbg !910
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bef48b1c6c00477e(ptr %b.var), !dbg !907
// CHECK:STDOUT:   ret i32 %.d10, !dbg !911
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bef48b1c6c00477e(ptr %t) #0 !dbg !913 {
// CHECK:STDOUT:   ret void, !dbg !918
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!892}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !891 = !DIFile(filename: "var_class_template_literal_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !892 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !891, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !893 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !891, line: 21, type: !176, spFlags: DISPFlagDefinition, unit: !892, retainedNodes: !901)
// CHECK:STDOUT: !894 = !DILocalVariable(arg: 1, scope: !893, type: !7)
// CHECK:STDOUT: !899 = !DILocation(line: 22, column: 10, scope: !893)
// CHECK:STDOUT: !900 = !DILocation(line: 22, column: 3, scope: !893)
// CHECK:STDOUT: !901 = !{!894}
// CHECK:STDOUT: !902 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !891, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !892, retainedNodes: !912)
// CHECK:STDOUT: !903 = !DILocalVariable(arg: 1, scope: !902, type: !7)
// CHECK:STDOUT: !907 = !DILocation(line: 17, column: 3, scope: !902)
// CHECK:STDOUT: !908 = !DILocation(line: 17, column: 19, scope: !902)
// CHECK:STDOUT: !910 = !DILocation(line: 18, column: 10, scope: !902)
// CHECK:STDOUT: !911 = !DILocation(line: 18, column: 3, scope: !902)
// CHECK:STDOUT: !912 = !{!903}
// CHECK:STDOUT: !913 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bef48b1c6c00477e", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !892, retainedNodes: !919)
// CHECK:STDOUT: !914 = !DILocalVariable(arg: 1, scope: !913, type: !7)
// CHECK:STDOUT: !918 = !DILocation(line: 32, column: 1, scope: !913)
// CHECK:STDOUT: !919 = !{!914}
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
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !922 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.c322af9c8c652b13(ptr %h), !dbg !928
// CHECK:STDOUT:   ret i32 %G.call, !dbg !929
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.c322af9c8c652b13(ptr %x) #0 !dbg !931 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7f9.temp = alloca { i32, i32 }, align 4, !dbg !936
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7f9.temp), !dbg !936
// CHECK:STDOUT:   %.d48.item = getelementptr inbounds nuw i8, ptr %.7f9.temp, i64 0, !dbg !936
// CHECK:STDOUT:   %.867.n = getelementptr inbounds nuw i8, ptr %.7f9.temp, i64 4, !dbg !936
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7f9.temp, ptr align 4 @Box.val.746, i64 8, i1 false), !dbg !936
// CHECK:STDOUT:   %.c1f = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.746, i64 4), align 4, !dbg !939
// CHECK:STDOUT:   ret i32 %.c1f, !dbg !940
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!921}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !920 = !DIFile(filename: "let_class_template_value_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !921 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !920, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !922 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !920, line: 21, type: !176, spFlags: DISPFlagDefinition, unit: !921, retainedNodes: !930)
// CHECK:STDOUT: !923 = !DILocalVariable(arg: 1, scope: !922, type: !7)
// CHECK:STDOUT: !928 = !DILocation(line: 22, column: 10, scope: !922)
// CHECK:STDOUT: !929 = !DILocation(line: 22, column: 3, scope: !922)
// CHECK:STDOUT: !930 = !{!923}
// CHECK:STDOUT: !931 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.c322af9c8c652b13", scope: null, file: !920, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !921, retainedNodes: !941)
// CHECK:STDOUT: !932 = !DILocalVariable(arg: 1, scope: !931, type: !7)
// CHECK:STDOUT: !936 = !DILocation(line: 17, column: 19, scope: !931)
// CHECK:STDOUT: !939 = !DILocation(line: 18, column: 10, scope: !931)
// CHECK:STDOUT: !940 = !DILocation(line: 18, column: 3, scope: !931)
// CHECK:STDOUT: !941 = !{!932}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !944 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !947
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !948
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !949 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { i32, i32 }, align 4, !dbg !952
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !952
// CHECK:STDOUT:   %.3068.a = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !953
// CHECK:STDOUT:   %.306e.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !953
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc9_3.1, i64 8, i1 false), !dbg !952
// CHECK:STDOUT:   %.bfa7.a = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !955
// CHECK:STDOUT:   %.d7a.k = getelementptr inbounds nuw i8, ptr %d.var, i64 4, !dbg !956
// CHECK:STDOUT:   %.b43 = load i32, ptr %.bfa7.a, align 4, !dbg !955
// CHECK:STDOUT:   %.5a3 = load i32, ptr %.d7a.k, align 4, !dbg !956
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.56d = add i32 %.b43, %.5a3, !dbg !955
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.23aca75a5e62ffa9(ptr %d.var), !dbg !952
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.56d, !dbg !957
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.23aca75a5e62ffa9(ptr %t) #0 !dbg !958 {
// CHECK:STDOUT:   ret void, !dbg !963
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!943}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !942 = !DIFile(filename: "var_class_template_literal_with_produced_field_default.carbon", directory: "")
// CHECK:STDOUT: !943 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !942, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !944 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !942, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !943)
// CHECK:STDOUT: !947 = !DILocation(line: 14, column: 10, scope: !944)
// CHECK:STDOUT: !948 = !DILocation(line: 14, column: 3, scope: !944)
// CHECK:STDOUT: !949 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !942, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !943)
// CHECK:STDOUT: !952 = !DILocation(line: 9, column: 3, scope: !949)
// CHECK:STDOUT: !953 = !DILocation(line: 9, column: 17, scope: !949)
// CHECK:STDOUT: !955 = !DILocation(line: 10, column: 10, scope: !949)
// CHECK:STDOUT: !956 = !DILocation(line: 10, column: 16, scope: !949)
// CHECK:STDOUT: !957 = !DILocation(line: 10, column: 3, scope: !949)
// CHECK:STDOUT: !958 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.23aca75a5e62ffa9", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !943, retainedNodes: !964)
// CHECK:STDOUT: !959 = !DILocalVariable(arg: 1, scope: !958, type: !7)
// CHECK:STDOUT: !963 = !DILocation(line: 32, column: 1, scope: !958)
// CHECK:STDOUT: !964 = !{!959}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !967 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.55456748a8a2eb70(), !dbg !970
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !971
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.55456748a8a2eb70() #0 !dbg !972 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.685.temp = alloca { i32, i32 }, align 4, !dbg !975
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.685.temp), !dbg !975
// CHECK:STDOUT:   %.803.a = getelementptr inbounds nuw i8, ptr %.685.temp, i64 0, !dbg !975
// CHECK:STDOUT:   %.8e1.k = getelementptr inbounds nuw i8, ptr %.685.temp, i64 4, !dbg !975
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.685.temp, ptr align 4 @D.val.68d, i64 8, i1 false), !dbg !975
// CHECK:STDOUT:   %.422 = load i32, ptr @D.val.68d, align 4, !dbg !978
// CHECK:STDOUT:   %.fe5 = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.68d, i64 4), align 4, !dbg !979
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.422, %.fe5, !dbg !978
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !980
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!966}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !965 = !DIFile(filename: "let_class_template_value_with_type_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !966 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !965, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !967 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !965, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !966)
// CHECK:STDOUT: !970 = !DILocation(line: 14, column: 10, scope: !967)
// CHECK:STDOUT: !971 = !DILocation(line: 14, column: 3, scope: !967)
// CHECK:STDOUT: !972 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.55456748a8a2eb70", scope: null, file: !965, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !966)
// CHECK:STDOUT: !975 = !DILocation(line: 9, column: 17, scope: !972)
// CHECK:STDOUT: !978 = !DILocation(line: 10, column: 10, scope: !972)
// CHECK:STDOUT: !979 = !DILocation(line: 10, column: 16, scope: !972)
// CHECK:STDOUT: !980 = !DILocation(line: 10, column: 3, scope: !972)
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !983 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !986
// CHECK:STDOUT:   ret i32 %G.call, !dbg !987
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !988 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.e60.temp = alloca { { i32, i32 } }, align 4, !dbg !991
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.e60.temp), !dbg !991
// CHECK:STDOUT:   %.694.inner = getelementptr inbounds nuw i8, ptr %.e60.temp, i64 0, !dbg !991
// CHECK:STDOUT:   %.ff0.a = getelementptr inbounds nuw i8, ptr %.694.inner, i64 0, !dbg !992
// CHECK:STDOUT:   %.4c1.b = getelementptr inbounds nuw i8, ptr %.694.inner, i64 4, !dbg !992
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.e60.temp, ptr align 4 @Outer.val.29f, i64 8, i1 false), !dbg !991
// CHECK:STDOUT:   %.loc14_17.2 = load i32, ptr @Outer.val.29f, align 4, !dbg !995
// CHECK:STDOUT:   %.loc14_29.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Outer.val.29f, i64 4), align 4, !dbg !996
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc14_17.2, %.loc14_29.2, !dbg !995
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !997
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!982}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !981 = !DIFile(filename: "let_class_value_of_nested_literal_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !982 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !981, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !983 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !981, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !982)
// CHECK:STDOUT: !986 = !DILocation(line: 18, column: 10, scope: !983)
// CHECK:STDOUT: !987 = !DILocation(line: 18, column: 3, scope: !983)
// CHECK:STDOUT: !988 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !981, line: 12, type: !98, spFlags: DISPFlagDefinition, unit: !982)
// CHECK:STDOUT: !991 = !DILocation(line: 13, column: 18, scope: !988)
// CHECK:STDOUT: !992 = !DILocation(line: 13, column: 28, scope: !988)
// CHECK:STDOUT: !995 = !DILocation(line: 14, column: 10, scope: !988)
// CHECK:STDOUT: !996 = !DILocation(line: 14, column: 22, scope: !988)
// CHECK:STDOUT: !997 = !DILocation(line: 14, column: 3, scope: !988)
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1000 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !1003
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1004
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !1005 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7d3cb.temp = alloca { i32, i32 }, align 4, !dbg !1008
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7d3cb.temp), !dbg !1008
// CHECK:STDOUT:   %.e11.a = getelementptr inbounds nuw i8, ptr %.7d3cb.temp, i64 0, !dbg !1008
// CHECK:STDOUT:   %.d06.k = getelementptr inbounds nuw i8, ptr %.7d3cb.temp, i64 4, !dbg !1008
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7d3cb.temp, ptr align 4 @D.val.0a4, i64 8, i1 false), !dbg !1008
// CHECK:STDOUT:   %.b9b = load i32, ptr @D.val.0a4, align 4, !dbg !1011
// CHECK:STDOUT:   %.eb5 = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.0a4, i64 4), align 4, !dbg !1012
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.b9b, %.eb5, !dbg !1011
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1013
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!999}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !998 = !DIFile(filename: "let_class_template_value_with_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !999 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !998, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1000 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !998, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !999)
// CHECK:STDOUT: !1003 = !DILocation(line: 14, column: 10, scope: !1000)
// CHECK:STDOUT: !1004 = !DILocation(line: 14, column: 3, scope: !1000)
// CHECK:STDOUT: !1005 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !998, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !999)
// CHECK:STDOUT: !1008 = !DILocation(line: 9, column: 17, scope: !1005)
// CHECK:STDOUT: !1011 = !DILocation(line: 10, column: 10, scope: !1005)
// CHECK:STDOUT: !1012 = !DILocation(line: 10, column: 16, scope: !1005)
// CHECK:STDOUT: !1013 = !DILocation(line: 10, column: 3, scope: !1005)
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
// CHECK:STDOUT: define i32 @"_CConvert.Number.Main:ImplicitAs.55456748a8a2eb70.Core"(ptr %self) #0 !dbg !1018 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_42.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !1023
// CHECK:STDOUT:   %.loc18_42.2 = load i32, ptr %.loc18_42.1.v, align 4, !dbg !1023
// CHECK:STDOUT:   ret i32 %.loc18_42.2, !dbg !1024
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(i32 %n, ptr %m) #0 !dbg !1026 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCall.Main.55456748a8a2eb70(i32 %n), !dbg !1032
// CHECK:STDOUT:   call void @_CCall.Main.124acaad20680602(ptr %m), !dbg !1036
// CHECK:STDOUT:   ret void, !dbg !1037
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.55456748a8a2eb70(i32 %x) #0 !dbg !1039 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7b2266.2.temp = alloca { { i32, i32 }, i32 }, align 4, !dbg !1043
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7b2266.2.temp), !dbg !1043
// CHECK:STDOUT:   %.642b51.2.item = getelementptr inbounds nuw i8, ptr %.7b2266.2.temp, i64 0, !dbg !1043
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.642b51.2.item), !dbg !1042
// CHECK:STDOUT:   %.6223a8.2.n = getelementptr inbounds nuw i8, ptr %.7b2266.2.temp, i64 8, !dbg !1043
// CHECK:STDOUT:   store i32 %x, ptr %.6223a8.2.n, align 4, !dbg !1043
// CHECK:STDOUT:   call void @_CTake.Main(ptr %.7b2266.2.temp), !dbg !1045
// CHECK:STDOUT:   ret void, !dbg !1046
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.124acaad20680602(ptr %x) #0 !dbg !1048 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7b2266.1.temp = alloca { { i32, i32 }, i32 }, align 4, !dbg !1052
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7b2266.1.temp), !dbg !1052
// CHECK:STDOUT:   %.642b51.1.item = getelementptr inbounds nuw i8, ptr %.7b2266.1.temp, i64 0, !dbg !1052
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.642b51.1.item), !dbg !1051
// CHECK:STDOUT:   %Number.as.ImplicitAs.impl.Convert.call = call i32 @"_CConvert.Number.Main:ImplicitAs.55456748a8a2eb70.Core"(ptr %x), !dbg !1052
// CHECK:STDOUT:   %.6223a8.1.n = getelementptr inbounds nuw i8, ptr %.7b2266.1.temp, i64 8, !dbg !1052
// CHECK:STDOUT:   store i32 %Number.as.ImplicitAs.impl.Convert.call, ptr %.6223a8.1.n, align 4, !dbg !1052
// CHECK:STDOUT:   call void @_CTake.Main(ptr %.7b2266.1.temp), !dbg !1054
// CHECK:STDOUT:   ret void, !dbg !1055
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!1015}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !1014 = !DIFile(filename: "call_argument_in_two_specifics.carbon", directory: "")
// CHECK:STDOUT: !1015 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1014, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1016 = !{null, !6, !7}
// CHECK:STDOUT: !1017 = !DISubroutineType(types: !1016)
// CHECK:STDOUT: !1018 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Number.Main:ImplicitAs.55456748a8a2eb70.Core", scope: null, file: !1014, line: 18, type: !176, spFlags: DISPFlagDefinition, unit: !1015, retainedNodes: !1025)
// CHECK:STDOUT: !1019 = !DILocalVariable(arg: 1, scope: !1018, type: !7)
// CHECK:STDOUT: !1023 = !DILocation(line: 18, column: 38, scope: !1018)
// CHECK:STDOUT: !1024 = !DILocation(line: 18, column: 31, scope: !1018)
// CHECK:STDOUT: !1025 = !{!1019}
// CHECK:STDOUT: !1026 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1014, line: 26, type: !1017, spFlags: DISPFlagDefinition, unit: !1015, retainedNodes: !1038)
// CHECK:STDOUT: !1027 = !DILocalVariable(arg: 1, scope: !1026, type: !6)
// CHECK:STDOUT: !1028 = !DILocalVariable(arg: 2, scope: !1026, type: !7)
// CHECK:STDOUT: !1032 = !DILocation(line: 27, column: 3, scope: !1026)
// CHECK:STDOUT: !1033 = !{null, !6}
// CHECK:STDOUT: !1034 = !DISubroutineType(types: !1033)
// CHECK:STDOUT: !1036 = !DILocation(line: 28, column: 3, scope: !1026)
// CHECK:STDOUT: !1037 = !DILocation(line: 26, column: 1, scope: !1026)
// CHECK:STDOUT: !1038 = !{!1027, !1028}
// CHECK:STDOUT: !1039 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.55456748a8a2eb70", scope: null, file: !1014, line: 22, type: !1034, spFlags: DISPFlagDefinition, unit: !1015, retainedNodes: !1047)
// CHECK:STDOUT: !1040 = !DILocalVariable(arg: 1, scope: !1039, type: !6)
// CHECK:STDOUT: !1042 = !DILocation(line: 23, column: 17, scope: !1039)
// CHECK:STDOUT: !1043 = !DILocation(line: 23, column: 8, scope: !1039)
// CHECK:STDOUT: !1045 = !DILocation(line: 23, column: 3, scope: !1039)
// CHECK:STDOUT: !1046 = !DILocation(line: 22, column: 1, scope: !1039)
// CHECK:STDOUT: !1047 = !{!1040}
// CHECK:STDOUT: !1048 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.124acaad20680602", scope: null, file: !1014, line: 22, type: !174, spFlags: DISPFlagDefinition, unit: !1015, retainedNodes: !1056)
// CHECK:STDOUT: !1049 = !DILocalVariable(arg: 1, scope: !1048, type: !7)
// CHECK:STDOUT: !1051 = !DILocation(line: 23, column: 17, scope: !1048)
// CHECK:STDOUT: !1052 = !DILocation(line: 23, column: 8, scope: !1048)
// CHECK:STDOUT: !1054 = !DILocation(line: 23, column: 3, scope: !1048)
// CHECK:STDOUT: !1055 = !DILocation(line: 22, column: 1, scope: !1048)
// CHECK:STDOUT: !1056 = !{!1049}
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
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !1061 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCall.Main.e5213e63d0e37a17(), !dbg !1062
// CHECK:STDOUT:   ret void, !dbg !1063
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3c0ed58606004930:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1064 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.1.item = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !1066
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.25a206c4b984ee2d(ptr %.loc17_27.1.item), !dbg !1066
// CHECK:STDOUT:   %.loc17_27.4.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !1066
// CHECK:STDOUT:   ret void, !dbg !1066
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e502e02168ac7e71:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1068 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.1.item = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !1070
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.25a206c4b984ee2d(ptr %.loc17_27.1.item), !dbg !1070
// CHECK:STDOUT:   %.loc17_27.4.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !1070
// CHECK:STDOUT:   ret void, !dbg !1070
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.e5213e63d0e37a17() #0 !dbg !1072 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7b2.temp = alloca { i32, {} }, align 4, !dbg !1073
// CHECK:STDOUT:   %h.var = alloca { i32, {} }, align 4, !dbg !1075
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7b2.temp), !dbg !1073
// CHECK:STDOUT:   %.705.n = getelementptr inbounds nuw i8, ptr %.7b2.temp, i64 0, !dbg !1073
// CHECK:STDOUT:   %.aa5.item = getelementptr inbounds nuw i8, ptr %.7b2.temp, i64 4, !dbg !1073
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7b2.temp, ptr align 4 @Holder.val.89e, i64 4, i1 false), !dbg !1073
// CHECK:STDOUT:   call void @_CTake.Main(ptr @Holder.val.89e), !dbg !1074
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c3c6c9e480d48785(ptr %.7b2.temp), !dbg !1073
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !1075
// CHECK:STDOUT:   %.32a.n = getelementptr inbounds nuw i8, ptr %h.var, i64 0, !dbg !1076
// CHECK:STDOUT:   %.0c9.item = getelementptr inbounds nuw i8, ptr %h.var, i64 4, !dbg !1076
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %h.var, ptr align 4 @Holder.val.89e, i64 4, i1 false), !dbg !1075
// CHECK:STDOUT:   call void @_CTakeVar.Main(ptr %h.var), !dbg !1077
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c3c6c9e480d48785(ptr %h.var), !dbg !1075
// CHECK:STDOUT:   ret void, !dbg !1078
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.25a206c4b984ee2d(ptr %t) #0 !dbg !1079 {
// CHECK:STDOUT:   call void @"_COp.Item.Main:DestroyImpl.Core"(ptr %t), !dbg !1082
// CHECK:STDOUT:   ret void, !dbg !1084
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c3c6c9e480d48785(ptr %t) #0 !dbg !1086 {
// CHECK:STDOUT:   call void @"_COp.e502e02168ac7e71:core.SubobjectDestroy.Core"(ptr %t), !dbg !1090
// CHECK:STDOUT:   ret void, !dbg !1091
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.25a206c4b984ee2d, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c3c6c9e480d48785, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1058}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !210 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1057 = !DIFile(filename: "constant_object.carbon", directory: "")
// CHECK:STDOUT: !1058 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1057, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1059 = !{null}
// CHECK:STDOUT: !1060 = !DISubroutineType(types: !1059)
// CHECK:STDOUT: !1061 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1057, line: 21, type: !1060, spFlags: DISPFlagDefinition, unit: !1058)
// CHECK:STDOUT: !1062 = !DILocation(line: 22, column: 3, scope: !1061)
// CHECK:STDOUT: !1063 = !DILocation(line: 21, column: 1, scope: !1061)
// CHECK:STDOUT: !1064 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3c0ed58606004930:core.SubobjectDestroy.Core", scope: null, file: !1057, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !1058, retainedNodes: !1067)
// CHECK:STDOUT: !1065 = !DILocalVariable(arg: 1, scope: !1064, type: !7)
// CHECK:STDOUT: !1066 = !DILocation(line: 17, column: 8, scope: !1064)
// CHECK:STDOUT: !1067 = !{!1065}
// CHECK:STDOUT: !1068 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e502e02168ac7e71:core.SubobjectDestroy.Core", scope: null, file: !1057, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !1058, retainedNodes: !1071)
// CHECK:STDOUT: !1069 = !DILocalVariable(arg: 1, scope: !1068, type: !7)
// CHECK:STDOUT: !1070 = !DILocation(line: 17, column: 8, scope: !1068)
// CHECK:STDOUT: !1071 = !{!1069}
// CHECK:STDOUT: !1072 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.e5213e63d0e37a17", scope: null, file: !1057, line: 16, type: !1060, spFlags: DISPFlagDefinition, unit: !1058)
// CHECK:STDOUT: !1073 = !DILocation(line: 17, column: 8, scope: !1072)
// CHECK:STDOUT: !1074 = !DILocation(line: 17, column: 3, scope: !1072)
// CHECK:STDOUT: !1075 = !DILocation(line: 12, column: 12, scope: !1072)
// CHECK:STDOUT: !1076 = !DILocation(line: 18, column: 11, scope: !1072)
// CHECK:STDOUT: !1077 = !DILocation(line: 18, column: 3, scope: !1072)
// CHECK:STDOUT: !1078 = !DILocation(line: 16, column: 1, scope: !1072)
// CHECK:STDOUT: !1079 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.25a206c4b984ee2d", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !1058, retainedNodes: !1085)
// CHECK:STDOUT: !1080 = !DILocalVariable(arg: 1, scope: !1079, type: !7)
// CHECK:STDOUT: !1082 = !DILocation(line: 33, column: 5, scope: !1079)
// CHECK:STDOUT: !1084 = !DILocation(line: 32, column: 1, scope: !1079)
// CHECK:STDOUT: !1085 = !{!1080}
// CHECK:STDOUT: !1086 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c3c6c9e480d48785", scope: null, file: !210, line: 32, type: !174, spFlags: DISPFlagDefinition, unit: !1058, retainedNodes: !1092)
// CHECK:STDOUT: !1087 = !DILocalVariable(arg: 1, scope: !1086, type: !7)
// CHECK:STDOUT: !1090 = !DILocation(line: 34, column: 5, scope: !1086)
// CHECK:STDOUT: !1091 = !DILocation(line: 32, column: 1, scope: !1086)
// CHECK:STDOUT: !1092 = !{!1087}
// CHECK:STDOUT:
