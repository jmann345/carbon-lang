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

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_param_tuple.carbon'
// CHECK:STDOUT: source_filename = "return_param_tuple.carbon"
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
// CHECK:STDOUT:   %tuple.elem0.f55.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !24
// CHECK:STDOUT:   %tuple.elem0.f55.tuple.elem.load = load i32, ptr %tuple.elem0.f55.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem0.e31.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !24
// CHECK:STDOUT:   store i32 %tuple.elem0.f55.tuple.elem.load, ptr %tuple.elem0.e31.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.204.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 1, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.204.tuple.elem.load = load i32, ptr %tuple.elem1.204.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.bec.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !24
// CHECK:STDOUT:   store i32 %tuple.elem1.204.tuple.elem.load, ptr %tuple.elem1.bec.tuple.elem, align 4, !dbg !24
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
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !45
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !45
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !45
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
// CHECK:STDOUT:   %.ecc213.2.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !63
// CHECK:STDOUT:   %.bf6d99.2 = load i32, ptr %.ecc213.2.a, align 4, !dbg !63
// CHECK:STDOUT:   %.ecc213.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !64
// CHECK:STDOUT:   %.bf6d99.1 = load i32, ptr %.ecc213.1.a, align 4, !dbg !64
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !65
// CHECK:STDOUT:   store i32 %.bf6d99.2, ptr %tuple.elem0.tuple.elem, align 4, !dbg !65
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !65
// CHECK:STDOUT:   store i32 %.bf6d99.1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !65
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
// CHECK:STDOUT:   %tuple.elem0.a9d.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   call void @_CPair.Main.55456748a8a2eb70(ptr %tuple.elem0.a9d.tuple.elem, i32 %x), !dbg !81
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !82
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPair.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.a32.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.a32.tuple.elem, align 4, !dbg !92
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !92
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
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.55456748a8a2eb70(i32 3), !dbg !104
// CHECK:STDOUT:   ret i32 %G.call, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !108 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !110
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !110
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !110
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1a47ff21c33f01b8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_35.1.b = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !116
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_35.1.b), !dbg !116
// CHECK:STDOUT:   %.loc13_35.4.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %.loc13_35.4.a), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_35.1.b = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !120
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_35.1.b), !dbg !120
// CHECK:STDOUT:   %.loc13_35.4.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %.loc13_35.4.a), !dbg !120
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.55456748a8a2eb70(i32 %x) #0 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d.temp = alloca { { i32, i32 }, i32 }, align 4, !dbg !129
// CHECK:STDOUT:   %tuple.loc14_11 = alloca { i32, i32 }, align 4, !dbg !132
// CHECK:STDOUT:   %tuple.loc14_19 = alloca { i32, i32 }, align 4, !dbg !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d.temp), !dbg !129
// CHECK:STDOUT:   %.e62.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 0, !dbg !129
// CHECK:STDOUT:   call void @_CPair.Main.55456748a8a2eb70(ptr %.e62.a, i32 %x), !dbg !128
// CHECK:STDOUT:   %.195.b = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 1, !dbg !129
// CHECK:STDOUT:   store i32 1, ptr %.195.b, align 4, !dbg !129
// CHECK:STDOUT:   %.loc14_11.1.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   %tuple.elem0.loc14_11.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_11.1.a, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   %.loc14_11.2 = load i32, ptr %tuple.elem0.loc14_11.tuple.elem, align 4, !dbg !132
// CHECK:STDOUT:   %tuple.elem1.loc14_11.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_11.1.a, i32 0, i32 1, !dbg !132
// CHECK:STDOUT:   %.loc14_11.3 = load i32, ptr %tuple.elem1.loc14_11.tuple.elem, align 4, !dbg !132
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc14_11), !dbg !132
// CHECK:STDOUT:   %tuple.loc14_111 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_11, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   store i32 %.loc14_11.2, ptr %tuple.loc14_111, align 4, !dbg !132
// CHECK:STDOUT:   %tuple.loc14_112 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_11, i32 0, i32 1, !dbg !132
// CHECK:STDOUT:   store i32 %.loc14_11.3, ptr %tuple.loc14_112, align 4, !dbg !132
// CHECK:STDOUT:   %tuple.elem0.loc14_13.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_11, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   %tuple.elem0.loc14_13.tuple.elem.load = load i32, ptr %tuple.elem0.loc14_13.tuple.elem, align 4, !dbg !132
// CHECK:STDOUT:   %.loc14_19.1.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 0, !dbg !133
// CHECK:STDOUT:   %tuple.elem0.loc14_19.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_19.1.a, i32 0, i32 0, !dbg !133
// CHECK:STDOUT:   %.loc14_19.2 = load i32, ptr %tuple.elem0.loc14_19.tuple.elem, align 4, !dbg !133
// CHECK:STDOUT:   %tuple.elem1.loc14_19.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_19.1.a, i32 0, i32 1, !dbg !133
// CHECK:STDOUT:   %.loc14_19.3 = load i32, ptr %tuple.elem1.loc14_19.tuple.elem, align 4, !dbg !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc14_19), !dbg !133
// CHECK:STDOUT:   %tuple.loc14_193 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_19, i32 0, i32 0, !dbg !133
// CHECK:STDOUT:   store i32 %.loc14_19.2, ptr %tuple.loc14_193, align 4, !dbg !133
// CHECK:STDOUT:   %tuple.loc14_194 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_19, i32 0, i32 1, !dbg !133
// CHECK:STDOUT:   store i32 %.loc14_19.3, ptr %tuple.loc14_194, align 4, !dbg !133
// CHECK:STDOUT:   %tuple.elem1.loc14_21.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_19, i32 0, i32 1, !dbg !133
// CHECK:STDOUT:   %tuple.elem1.loc14_21.tuple.elem.load = load i32, ptr %tuple.elem1.loc14_21.tuple.elem, align 4, !dbg !133
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc14_16 = add i32 %tuple.elem0.loc14_13.tuple.elem.load, %tuple.elem1.loc14_21.tuple.elem.load, !dbg !132
// CHECK:STDOUT:   %.loc14_27.1.b = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 1, !dbg !134
// CHECK:STDOUT:   %.loc14_27.2 = load i32, ptr %.loc14_27.1.b, align 4, !dbg !134
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc14_24 = add i32 %Int.as.AddWith.impl.Op.call.loc14_16, %.loc14_27.2, !dbg !132
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.29d.temp), !dbg !129
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc14_24, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !138 {
// CHECK:STDOUT:   ret void, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !145 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !149
// CHECK:STDOUT:   ret void, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPair.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !152 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !159
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !159
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !159
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !162 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !166
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ffbc82e0019b7bf2, { 1, 0 }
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
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !95, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !96)
// CHECK:STDOUT: !104 = !DILocation(line: 18, column: 10, scope: !101)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !107 = !DILocation(line: 18, column: 3, scope: !101)
// CHECK:STDOUT: !108 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !95, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !113)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 1, scope: !108, type: !7)
// CHECK:STDOUT: !110 = !DILocation(line: 13, column: 14, scope: !108)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !113 = !{!109}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1a47ff21c33f01b8:core.SubobjectDestroy.Core", scope: null, file: !95, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !117)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !7)
// CHECK:STDOUT: !116 = !DILocation(line: 13, column: 14, scope: !114)
// CHECK:STDOUT: !117 = !{!115}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !95, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !121)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !7)
// CHECK:STDOUT: !120 = !DILocation(line: 13, column: 14, scope: !118)
// CHECK:STDOUT: !121 = !{!119}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.55456748a8a2eb70", scope: null, file: !95, line: 12, type: !106, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !136)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !6)
// CHECK:STDOUT: !128 = !DILocation(line: 13, column: 20, scope: !122)
// CHECK:STDOUT: !129 = !DILocation(line: 13, column: 14, scope: !122)
// CHECK:STDOUT: !132 = !DILocation(line: 14, column: 10, scope: !122)
// CHECK:STDOUT: !133 = !DILocation(line: 14, column: 18, scope: !122)
// CHECK:STDOUT: !134 = !DILocation(line: 14, column: 26, scope: !122)
// CHECK:STDOUT: !135 = !DILocation(line: 14, column: 3, scope: !122)
// CHECK:STDOUT: !136 = !{!123}
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !144)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !6)
// CHECK:STDOUT: !143 = !DILocation(line: 36, column: 1, scope: !138)
// CHECK:STDOUT: !144 = !{!139}
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !151)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !7)
// CHECK:STDOUT: !149 = !DILocation(line: 38, column: 5, scope: !145)
// CHECK:STDOUT: !150 = !DILocation(line: 36, column: 1, scope: !145)
// CHECK:STDOUT: !151 = !{!146}
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "Pair", linkageName: "_CPair.Main.55456748a8a2eb70", scope: null, file: !95, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !161)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !6)
// CHECK:STDOUT: !159 = !DILocation(line: 9, column: 10, scope: !152)
// CHECK:STDOUT: !160 = !DILocation(line: 9, column: 3, scope: !152)
// CHECK:STDOUT: !161 = !{!153}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !168)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !7)
// CHECK:STDOUT: !166 = !DILocation(line: 38, column: 5, scope: !162)
// CHECK:STDOUT: !167 = !DILocation(line: 36, column: 1, scope: !162)
// CHECK:STDOUT: !168 = !{!163}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_struct_convert.carbon'
// CHECK:STDOUT: source_filename = "return_struct_convert.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define { i64 } @_CUse.Main({ i32 } %s) #0 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call { i64 } @_CF.Main.9489abf6b21a0a30({ i32 } %s), !dbg !178
// CHECK:STDOUT:   ret { i64 } %F.call, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr { i64 } @_CF.Main.9489abf6b21a0a30({ i32 } %x) #0 !dbg !181 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.d75.a = extractvalue { i32 } %x, 0, !dbg !186
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b"(i32 %.d75.a), !dbg !186
// CHECK:STDOUT:   %.fb7.struct.init = insertvalue { i64 } poison, i64 %From.as_type.as.ImplicitAs.impl.Convert.call, 0, !dbg !186
// CHECK:STDOUT:   ret { i64 } %.fb7.struct.init, !dbg !187
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b"(i32 %self) #0 !dbg !192 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self), !dbg !197
// CHECK:STDOUT:   %2 = sext i32 %1 to i64, !dbg !198
// CHECK:STDOUT:   ret i64 %2, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !201 {
// CHECK:STDOUT:   ret i32 %self, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!170}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !169 = !DIFile(filename: "return_struct_convert.carbon", directory: "")
// CHECK:STDOUT: !170 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !169, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !171 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !169, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !180)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !7)
// CHECK:STDOUT: !178 = !DILocation(line: 8, column: 10, scope: !172)
// CHECK:STDOUT: !179 = !DILocation(line: 8, column: 3, scope: !172)
// CHECK:STDOUT: !180 = !{!173}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.9489abf6b21a0a30", scope: null, file: !169, line: 3, type: !9, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !190)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !7)
// CHECK:STDOUT: !186 = !DILocation(line: 4, column: 10, scope: !181)
// CHECK:STDOUT: !187 = !DILocation(line: 4, column: 3, scope: !181)
// CHECK:STDOUT: !188 = !{!171, !6}
// CHECK:STDOUT: !189 = !DISubroutineType(types: !188)
// CHECK:STDOUT: !190 = !{!182}
// CHECK:STDOUT: !191 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b", scope: null, file: !191, line: 64, type: !189, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !200)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !6)
// CHECK:STDOUT: !197 = !DILocation(line: 66, column: 17, scope: !192)
// CHECK:STDOUT: !198 = !DILocation(line: 66, column: 12, scope: !192)
// CHECK:STDOUT: !199 = !DILocation(line: 66, column: 5, scope: !192)
// CHECK:STDOUT: !200 = !{!193}
// CHECK:STDOUT: !201 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8", scope: null, file: !191, line: 59, type: !106, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !208)
// CHECK:STDOUT: !202 = !DILocalVariable(arg: 1, scope: !201, type: !6)
// CHECK:STDOUT: !207 = !DILocation(line: 59, column: 28, scope: !201)
// CHECK:STDOUT: !208 = !{!202}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_with_destructor.carbon'
// CHECK:STDOUT: source_filename = "var_with_destructor.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !213 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_44.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !218
// CHECK:STDOUT:   %.loc6_44.2 = load i32, ptr %.loc6_44.1.n, align 4, !dbg !218
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_44.2, 10, !dbg !218
// CHECK:STDOUT:   %.loc6_51.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !219
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc6_51.2.n, align 4, !dbg !219
// CHECK:STDOUT:   ret void, !dbg !220
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %d) #0 !dbg !227 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.931317eeae6ffe17(ptr %d), !dbg !233
// CHECK:STDOUT:   ret i32 %F.call, !dbg !234
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !236 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !238
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_3.1.n), !dbg !238
// CHECK:STDOUT:   ret void, !dbg !238
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !240 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !242
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_3.1.n), !dbg !242
// CHECK:STDOUT:   ret void, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.931317eeae6ffe17(ptr %x) #0 !dbg !244 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %y.var = alloca { i32 }, align 4, !dbg !249
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !249
// CHECK:STDOUT:   call void @"_COp.D.Main:Copy.Core"(ptr %y.var, ptr %x), !dbg !250
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5cb302b7e1c19481(ptr %y.var), !dbg !249
// CHECK:STDOUT:   ret i32 0, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !254 {
// CHECK:STDOUT:   ret void, !dbg !259
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5cb302b7e1c19481(ptr %t) #0 !dbg !261 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !264
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !265
// CHECK:STDOUT:   ret void, !dbg !266
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!210}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !209 = !DIFile(filename: "var_with_destructor.carbon", directory: "")
// CHECK:STDOUT: !210 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !209, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:Copy.Core", scope: null, file: !209, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !221)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !7)
// CHECK:STDOUT: !218 = !DILocation(line: 6, column: 40, scope: !213)
// CHECK:STDOUT: !219 = !DILocation(line: 6, column: 34, scope: !213)
// CHECK:STDOUT: !220 = !DILocation(line: 6, column: 27, scope: !213)
// CHECK:STDOUT: !221 = !{!214}
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:DestroyImpl.Core", scope: null, file: !209, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !226)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !7)
// CHECK:STDOUT: !225 = !DILocation(line: 9, column: 5, scope: !222)
// CHECK:STDOUT: !226 = !{!223}
// CHECK:STDOUT: !227 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !209, line: 18, type: !212, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !235)
// CHECK:STDOUT: !228 = !DILocalVariable(arg: 1, scope: !227, type: !7)
// CHECK:STDOUT: !233 = !DILocation(line: 19, column: 10, scope: !227)
// CHECK:STDOUT: !234 = !DILocation(line: 19, column: 3, scope: !227)
// CHECK:STDOUT: !235 = !{!228}
// CHECK:STDOUT: !236 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !209, line: 14, type: !100, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !239)
// CHECK:STDOUT: !237 = !DILocalVariable(arg: 1, scope: !236, type: !7)
// CHECK:STDOUT: !238 = !DILocation(line: 14, column: 3, scope: !236)
// CHECK:STDOUT: !239 = !{!237}
// CHECK:STDOUT: !240 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !209, line: 14, type: !100, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !243)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 1, scope: !240, type: !7)
// CHECK:STDOUT: !242 = !DILocation(line: 14, column: 3, scope: !240)
// CHECK:STDOUT: !243 = !{!241}
// CHECK:STDOUT: !244 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.931317eeae6ffe17", scope: null, file: !209, line: 13, type: !212, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !253)
// CHECK:STDOUT: !245 = !DILocalVariable(arg: 1, scope: !244, type: !7)
// CHECK:STDOUT: !249 = !DILocation(line: 14, column: 3, scope: !244)
// CHECK:STDOUT: !250 = !DILocation(line: 14, column: 21, scope: !244)
// CHECK:STDOUT: !252 = !DILocation(line: 15, column: 3, scope: !244)
// CHECK:STDOUT: !253 = !{!245}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !260)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !6)
// CHECK:STDOUT: !259 = !DILocation(line: 36, column: 1, scope: !254)
// CHECK:STDOUT: !260 = !{!255}
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5cb302b7e1c19481", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !210, retainedNodes: !267)
// CHECK:STDOUT: !262 = !DILocalVariable(arg: 1, scope: !261, type: !7)
// CHECK:STDOUT: !264 = !DILocation(line: 37, column: 5, scope: !261)
// CHECK:STDOUT: !265 = !DILocation(line: 38, column: 5, scope: !261)
// CHECK:STDOUT: !266 = !DILocation(line: 36, column: 1, scope: !261)
// CHECK:STDOUT: !267 = !{!262}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destructure_param.carbon'
// CHECK:STDOUT: source_filename = "destructure_param.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %t) #0 !dbg !270 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i32 @_CSum.Main.21463f880400c67f(ptr %t), !dbg !276
// CHECK:STDOUT:   ret i32 %Sum.call, !dbg !277
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSum.Main.21463f880400c67f(ptr %p) #0 !dbg !279 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !284
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem0.loc4_26.1.tuple.elem, align 4, !dbg !284
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 1, !dbg !284
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem1.loc4_26.1.tuple.elem, align 4, !dbg !284
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %tuple.elem0.loc4_26.1.tuple.elem.load, %tuple.elem1.loc4_26.1.tuple.elem.load, !dbg !289
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !291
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
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !268 = !DIFile(filename: "destructure_param.carbon", directory: "")
// CHECK:STDOUT: !269 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !268, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !268, line: 8, type: !212, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !278)
// CHECK:STDOUT: !271 = !DILocalVariable(arg: 1, scope: !270, type: !7)
// CHECK:STDOUT: !276 = !DILocation(line: 9, column: 10, scope: !270)
// CHECK:STDOUT: !277 = !DILocation(line: 9, column: 3, scope: !270)
// CHECK:STDOUT: !278 = !{!271}
// CHECK:STDOUT: !279 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.21463f880400c67f", scope: null, file: !268, line: 3, type: !212, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !292)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 1, scope: !279, type: !7)
// CHECK:STDOUT: !284 = !DILocation(line: 4, column: 26, scope: !279)
// CHECK:STDOUT: !289 = !DILocation(line: 5, column: 10, scope: !279)
// CHECK:STDOUT: !291 = !DILocation(line: 5, column: 3, scope: !279)
// CHECK:STDOUT: !292 = !{!280}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !295 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !298
// CHECK:STDOUT:   ret void, !dbg !299
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !300 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !306
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !306
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !306
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !306
// CHECK:STDOUT:   ret void, !dbg !307
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!294}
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
// CHECK:STDOUT: !293 = !DIFile(filename: "return_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !294 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !293, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !295 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !293, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !294)
// CHECK:STDOUT: !298 = !DILocation(line: 8, column: 10, scope: !295)
// CHECK:STDOUT: !299 = !DILocation(line: 8, column: 3, scope: !295)
// CHECK:STDOUT: !300 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !293, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !294, retainedNodes: !308)
// CHECK:STDOUT: !301 = !DILocalVariable(arg: 1, scope: !300, type: !6)
// CHECK:STDOUT: !306 = !DILocation(line: 4, column: 10, scope: !300)
// CHECK:STDOUT: !307 = !DILocation(line: 4, column: 3, scope: !300)
// CHECK:STDOUT: !308 = !{!301}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_struct_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_struct_constant_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !314
// CHECK:STDOUT:   ret void, !dbg !315
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !316 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.c27.a = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !322
// CHECK:STDOUT:   store i32 %x, ptr %.c27.a, align 4, !dbg !322
// CHECK:STDOUT:   %.ed7.b = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !322
// CHECK:STDOUT:   store i32 2, ptr %.ed7.b, align 4, !dbg !322
// CHECK:STDOUT:   ret void, !dbg !323
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!310}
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
// CHECK:STDOUT: !309 = !DIFile(filename: "return_struct_constant_field.carbon", directory: "")
// CHECK:STDOUT: !310 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !309, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !309, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !310)
// CHECK:STDOUT: !314 = !DILocation(line: 8, column: 10, scope: !311)
// CHECK:STDOUT: !315 = !DILocation(line: 8, column: 3, scope: !311)
// CHECK:STDOUT: !316 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !309, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !310, retainedNodes: !324)
// CHECK:STDOUT: !317 = !DILocalVariable(arg: 1, scope: !316, type: !6)
// CHECK:STDOUT: !322 = !DILocation(line: 4, column: 10, scope: !316)
// CHECK:STDOUT: !323 = !DILocation(line: 4, column: 3, scope: !316)
// CHECK:STDOUT: !324 = !{!317}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_array_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_array_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret([2 x i32]) %return) #0 !dbg !327 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !330
// CHECK:STDOUT:   ret void, !dbg !331
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret([2 x i32]) %return, i32 %x) #0 !dbg !332 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.66f.array.index = getelementptr inbounds [2 x i32], ptr %return, i32 0, i64 0, !dbg !338
// CHECK:STDOUT:   store i32 %x, ptr %.66f.array.index, align 4, !dbg !338
// CHECK:STDOUT:   %.58d.array.index = getelementptr inbounds [2 x i32], ptr %return, i32 0, i64 1, !dbg !338
// CHECK:STDOUT:   store i32 3, ptr %.58d.array.index, align 4, !dbg !338
// CHECK:STDOUT:   ret void, !dbg !339
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!326}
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
// CHECK:STDOUT: !325 = !DIFile(filename: "return_array_constant_element.carbon", directory: "")
// CHECK:STDOUT: !326 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !325, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !325, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !326)
// CHECK:STDOUT: !330 = !DILocation(line: 8, column: 10, scope: !327)
// CHECK:STDOUT: !331 = !DILocation(line: 8, column: 3, scope: !327)
// CHECK:STDOUT: !332 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !325, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !326, retainedNodes: !340)
// CHECK:STDOUT: !333 = !DILocalVariable(arg: 1, scope: !332, type: !6)
// CHECK:STDOUT: !338 = !DILocation(line: 4, column: 10, scope: !332)
// CHECK:STDOUT: !339 = !DILocation(line: 4, column: 3, scope: !332)
// CHECK:STDOUT: !340 = !{!333}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !343 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !346
// CHECK:STDOUT:   ret void, !dbg !347
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !348 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !350
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !350
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !350
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !350
// CHECK:STDOUT:   ret void, !dbg !350
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !352 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !357
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !357
// CHECK:STDOUT:   %tuple.elem0.ca6.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 0, !dbg !359
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.ca6.tuple.elem, align 4, !dbg !359
// CHECK:STDOUT:   %tuple.elem1.4b9.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !359
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.4b9.tuple.elem, align 4, !dbg !359
// CHECK:STDOUT:   %tuple.elem0.loc5_10.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 0, !dbg !361
// CHECK:STDOUT:   %.e31 = load i32, ptr %tuple.elem0.loc5_10.1.tuple.elem, align 4, !dbg !361
// CHECK:STDOUT:   %tuple.elem0.a32.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !361
// CHECK:STDOUT:   store i32 %.e31, ptr %tuple.elem0.a32.tuple.elem, align 4, !dbg !361
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !361
// CHECK:STDOUT:   %.83a = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !361
// CHECK:STDOUT:   %tuple.elem1.0ab.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !361
// CHECK:STDOUT:   store i32 %.83a, ptr %tuple.elem1.0ab.tuple.elem, align 4, !dbg !361
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %p.var), !dbg !357
// CHECK:STDOUT:   ret void, !dbg !362
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !364 {
// CHECK:STDOUT:   ret void, !dbg !369
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !371 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !375
// CHECK:STDOUT:   ret void, !dbg !376
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!342}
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
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !341 = !DIFile(filename: "var_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !342 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !341, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !343 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !341, line: 8, type: !30, spFlags: DISPFlagDefinition, unit: !342)
// CHECK:STDOUT: !346 = !DILocation(line: 9, column: 10, scope: !343)
// CHECK:STDOUT: !347 = !DILocation(line: 9, column: 3, scope: !343)
// CHECK:STDOUT: !348 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !341, line: 4, type: !100, spFlags: DISPFlagDefinition, unit: !342, retainedNodes: !351)
// CHECK:STDOUT: !349 = !DILocalVariable(arg: 1, scope: !348, type: !7)
// CHECK:STDOUT: !350 = !DILocation(line: 4, column: 3, scope: !348)
// CHECK:STDOUT: !351 = !{!349}
// CHECK:STDOUT: !352 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !341, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !342, retainedNodes: !363)
// CHECK:STDOUT: !353 = !DILocalVariable(arg: 1, scope: !352, type: !6)
// CHECK:STDOUT: !357 = !DILocation(line: 4, column: 3, scope: !352)
// CHECK:STDOUT: !359 = !DILocation(line: 4, column: 19, scope: !352)
// CHECK:STDOUT: !361 = !DILocation(line: 5, column: 10, scope: !352)
// CHECK:STDOUT: !362 = !DILocation(line: 5, column: 3, scope: !352)
// CHECK:STDOUT: !363 = !{!353}
// CHECK:STDOUT: !364 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !342, retainedNodes: !370)
// CHECK:STDOUT: !365 = !DILocalVariable(arg: 1, scope: !364, type: !6)
// CHECK:STDOUT: !369 = !DILocation(line: 36, column: 1, scope: !364)
// CHECK:STDOUT: !370 = !{!365}
// CHECK:STDOUT: !371 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !342, retainedNodes: !377)
// CHECK:STDOUT: !372 = !DILocalVariable(arg: 1, scope: !371, type: !7)
// CHECK:STDOUT: !375 = !DILocation(line: 38, column: 5, scope: !371)
// CHECK:STDOUT: !376 = !DILocation(line: 36, column: 1, scope: !371)
// CHECK:STDOUT: !377 = !{!372}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "assign_tuple_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !380 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4, i32 9), !dbg !383
// CHECK:STDOUT:   ret void, !dbg !386
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !387 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !389
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !389
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !389
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !389
// CHECK:STDOUT:   ret void, !dbg !389
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x, i32 %y) #0 !dbg !391 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !398
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !398
// CHECK:STDOUT:   %tuple.elem0.cc5.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !401
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.cc5.tuple.elem, align 4, !dbg !401
// CHECK:STDOUT:   %tuple.elem1.8ed.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !401
// CHECK:STDOUT:   store i32 %y, ptr %tuple.elem1.8ed.tuple.elem, align 4, !dbg !401
// CHECK:STDOUT:   %tuple.elem0.86d.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !405
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.86d.tuple.elem, align 4, !dbg !405
// CHECK:STDOUT:   %tuple.elem1.018.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !405
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.018.tuple.elem, align 4, !dbg !405
// CHECK:STDOUT:   %tuple.elem0.loc6_10.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !406
// CHECK:STDOUT:   %.995 = load i32, ptr %tuple.elem0.loc6_10.1.tuple.elem, align 4, !dbg !406
// CHECK:STDOUT:   %tuple.elem0.e45.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !406
// CHECK:STDOUT:   store i32 %.995, ptr %tuple.elem0.e45.tuple.elem, align 4, !dbg !406
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !406
// CHECK:STDOUT:   %.c06 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !406
// CHECK:STDOUT:   %tuple.elem1.537.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !406
// CHECK:STDOUT:   store i32 %.c06, ptr %tuple.elem1.537.tuple.elem, align 4, !dbg !406
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t.var), !dbg !398
// CHECK:STDOUT:   ret void, !dbg !407
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !409 {
// CHECK:STDOUT:   ret void, !dbg !414
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !416 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !420
// CHECK:STDOUT:   ret void, !dbg !421
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!379}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !378 = !DIFile(filename: "assign_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !379 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !378, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !380 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !378, line: 9, type: !30, spFlags: DISPFlagDefinition, unit: !379)
// CHECK:STDOUT: !383 = !DILocation(line: 10, column: 10, scope: !380)
// CHECK:STDOUT: !384 = !{!7, !6, !6}
// CHECK:STDOUT: !385 = !DISubroutineType(types: !384)
// CHECK:STDOUT: !386 = !DILocation(line: 10, column: 3, scope: !380)
// CHECK:STDOUT: !387 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !378, line: 4, type: !100, spFlags: DISPFlagDefinition, unit: !379, retainedNodes: !390)
// CHECK:STDOUT: !388 = !DILocalVariable(arg: 1, scope: !387, type: !7)
// CHECK:STDOUT: !389 = !DILocation(line: 4, column: 3, scope: !387)
// CHECK:STDOUT: !390 = !{!388}
// CHECK:STDOUT: !391 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !378, line: 3, type: !385, spFlags: DISPFlagDefinition, unit: !379, retainedNodes: !408)
// CHECK:STDOUT: !392 = !DILocalVariable(arg: 1, scope: !391, type: !6)
// CHECK:STDOUT: !393 = !DILocalVariable(arg: 2, scope: !391, type: !6)
// CHECK:STDOUT: !398 = !DILocation(line: 4, column: 3, scope: !391)
// CHECK:STDOUT: !401 = !DILocation(line: 4, column: 19, scope: !391)
// CHECK:STDOUT: !405 = !DILocation(line: 5, column: 7, scope: !391)
// CHECK:STDOUT: !406 = !DILocation(line: 6, column: 10, scope: !391)
// CHECK:STDOUT: !407 = !DILocation(line: 6, column: 3, scope: !391)
// CHECK:STDOUT: !408 = !{!392, !393}
// CHECK:STDOUT: !409 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !379, retainedNodes: !415)
// CHECK:STDOUT: !410 = !DILocalVariable(arg: 1, scope: !409, type: !6)
// CHECK:STDOUT: !414 = !DILocation(line: 36, column: 1, scope: !409)
// CHECK:STDOUT: !415 = !{!410}
// CHECK:STDOUT: !416 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !379, retainedNodes: !422)
// CHECK:STDOUT: !417 = !DILocalVariable(arg: 1, scope: !416, type: !7)
// CHECK:STDOUT: !420 = !DILocation(line: 38, column: 5, scope: !416)
// CHECK:STDOUT: !421 = !DILocation(line: 36, column: 1, scope: !416)
// CHECK:STDOUT: !422 = !{!417}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_nested_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_nested_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !425 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !428
// CHECK:STDOUT:   ret void, !dbg !429
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ { i32, i32 }, i32 }) %return, i32 %x) #0 !dbg !430 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.9660ab.2.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !437
// CHECK:STDOUT:   %tuple.elem0.18b.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.9660ab.2.tuple.elem, i32 0, i32 0, !dbg !436
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.18b.tuple.elem, align 4, !dbg !436
// CHECK:STDOUT:   %tuple.elem0.9660ab.1.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !437
// CHECK:STDOUT:   %tuple.elem1.f67.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.9660ab.1.tuple.elem, i32 0, i32 1, !dbg !436
// CHECK:STDOUT:   %tuple.elem0.loc4_20.1.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !437
// CHECK:STDOUT:   store i32 2, ptr %tuple.elem1.f67.tuple.elem, align 4, !dbg !436
// CHECK:STDOUT:   %tuple.elem1.5d7.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !437
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem1.5d7.tuple.elem, align 4, !dbg !437
// CHECK:STDOUT:   ret void, !dbg !438
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!424}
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
// CHECK:STDOUT: !423 = !DIFile(filename: "return_nested_constant_element.carbon", directory: "")
// CHECK:STDOUT: !424 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !423, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !425 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !423, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !424)
// CHECK:STDOUT: !428 = !DILocation(line: 8, column: 10, scope: !425)
// CHECK:STDOUT: !429 = !DILocation(line: 8, column: 3, scope: !425)
// CHECK:STDOUT: !430 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !423, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !424, retainedNodes: !439)
// CHECK:STDOUT: !431 = !DILocalVariable(arg: 1, scope: !430, type: !6)
// CHECK:STDOUT: !436 = !DILocation(line: 4, column: 11, scope: !430)
// CHECK:STDOUT: !437 = !DILocation(line: 4, column: 10, scope: !430)
// CHECK:STDOUT: !438 = !DILocation(line: 4, column: 3, scope: !430)
// CHECK:STDOUT: !439 = !{!431}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_value_element.carbon'
// CHECK:STDOUT: source_filename = "template_value_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !442 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 4), !dbg !445
// CHECK:STDOUT:   ret void, !dbg !446
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !447 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !453
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !453
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !453
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem0.tuple.elem, align 4, !dbg !453
// CHECK:STDOUT:   ret void, !dbg !454
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!441}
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
// CHECK:STDOUT: !440 = !DIFile(filename: "template_value_element.carbon", directory: "")
// CHECK:STDOUT: !441 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !440, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !442 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !440, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !441)
// CHECK:STDOUT: !445 = !DILocation(line: 8, column: 10, scope: !442)
// CHECK:STDOUT: !446 = !DILocation(line: 8, column: 3, scope: !442)
// CHECK:STDOUT: !447 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !440, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !441, retainedNodes: !455)
// CHECK:STDOUT: !448 = !DILocalVariable(arg: 1, scope: !447, type: !6)
// CHECK:STDOUT: !453 = !DILocation(line: 4, column: 10, scope: !447)
// CHECK:STDOUT: !454 = !DILocation(line: 4, column: 3, scope: !447)
// CHECK:STDOUT: !455 = !{!448}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_constant_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !458 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !461
// CHECK:STDOUT:   ret void, !dbg !462
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !463 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.70e.a = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !469
// CHECK:STDOUT:   store i32 %x, ptr %.70e.a, align 4, !dbg !469
// CHECK:STDOUT:   %.509.b = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !469
// CHECK:STDOUT:   store i32 1, ptr %.509.b, align 4, !dbg !469
// CHECK:STDOUT:   ret void, !dbg !470
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!457}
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
// CHECK:STDOUT: !456 = !DIFile(filename: "return_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !457 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !456, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !458 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !456, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !457)
// CHECK:STDOUT: !461 = !DILocation(line: 13, column: 10, scope: !458)
// CHECK:STDOUT: !462 = !DILocation(line: 13, column: 3, scope: !458)
// CHECK:STDOUT: !463 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !456, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !457, retainedNodes: !471)
// CHECK:STDOUT: !464 = !DILocalVariable(arg: 1, scope: !463, type: !6)
// CHECK:STDOUT: !469 = !DILocation(line: 9, column: 10, scope: !463)
// CHECK:STDOUT: !470 = !DILocation(line: 9, column: 3, scope: !463)
// CHECK:STDOUT: !471 = !{!464}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_constant_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !474 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.55456748a8a2eb70(i32 4), !dbg !477
// CHECK:STDOUT:   ret i32 %M.call, !dbg !478
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !479 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !481
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.b), !dbg !481
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !481
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !481
// CHECK:STDOUT:   ret void, !dbg !481
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6d4ee9d61fafb4d0:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !483 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !485
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.b), !dbg !485
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !485
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !485
// CHECK:STDOUT:   ret void, !dbg !485
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.55456748a8a2eb70(i32 %x) #0 !dbg !487 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !492
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !492
// CHECK:STDOUT:   %.ffb.a = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 0, !dbg !494
// CHECK:STDOUT:   store i32 %x, ptr %.ffb.a, align 4, !dbg !494
// CHECK:STDOUT:   %.174.b = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !494
// CHECK:STDOUT:   store i32 2, ptr %.174.b, align 4, !dbg !494
// CHECK:STDOUT:   %.8ce.b = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !496
// CHECK:STDOUT:   %.751 = load i32, ptr %.8ce.b, align 4, !dbg !496
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2f37eca455dae738(ptr %p.var), !dbg !492
// CHECK:STDOUT:   ret i32 %.751, !dbg !497
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !499 {
// CHECK:STDOUT:   ret void, !dbg !504
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2f37eca455dae738(ptr %t) #0 !dbg !506 {
// CHECK:STDOUT:   call void @"_COp.6d4ee9d61fafb4d0:core.SubobjectDestroy.Core"(ptr %t), !dbg !510
// CHECK:STDOUT:   ret void, !dbg !511
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!473}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !472 = !DIFile(filename: "var_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !473 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !472, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !474 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !472, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !473)
// CHECK:STDOUT: !477 = !DILocation(line: 14, column: 10, scope: !474)
// CHECK:STDOUT: !478 = !DILocation(line: 14, column: 3, scope: !474)
// CHECK:STDOUT: !479 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !472, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !473, retainedNodes: !482)
// CHECK:STDOUT: !480 = !DILocalVariable(arg: 1, scope: !479, type: !7)
// CHECK:STDOUT: !481 = !DILocation(line: 9, column: 3, scope: !479)
// CHECK:STDOUT: !482 = !{!480}
// CHECK:STDOUT: !483 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6d4ee9d61fafb4d0:core.SubobjectDestroy.Core", scope: null, file: !472, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !473, retainedNodes: !486)
// CHECK:STDOUT: !484 = !DILocalVariable(arg: 1, scope: !483, type: !7)
// CHECK:STDOUT: !485 = !DILocation(line: 9, column: 3, scope: !483)
// CHECK:STDOUT: !486 = !{!484}
// CHECK:STDOUT: !487 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !472, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !473, retainedNodes: !498)
// CHECK:STDOUT: !488 = !DILocalVariable(arg: 1, scope: !487, type: !6)
// CHECK:STDOUT: !492 = !DILocation(line: 9, column: 3, scope: !487)
// CHECK:STDOUT: !494 = !DILocation(line: 9, column: 17, scope: !487)
// CHECK:STDOUT: !496 = !DILocation(line: 10, column: 10, scope: !487)
// CHECK:STDOUT: !497 = !DILocation(line: 10, column: 3, scope: !487)
// CHECK:STDOUT: !498 = !{!488}
// CHECK:STDOUT: !499 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !473, retainedNodes: !505)
// CHECK:STDOUT: !500 = !DILocalVariable(arg: 1, scope: !499, type: !6)
// CHECK:STDOUT: !504 = !DILocation(line: 36, column: 1, scope: !499)
// CHECK:STDOUT: !505 = !{!500}
// CHECK:STDOUT: !506 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2f37eca455dae738", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !473, retainedNodes: !512)
// CHECK:STDOUT: !507 = !DILocalVariable(arg: 1, scope: !506, type: !7)
// CHECK:STDOUT: !510 = !DILocation(line: 38, column: 5, scope: !506)
// CHECK:STDOUT: !511 = !DILocation(line: 36, column: 1, scope: !506)
// CHECK:STDOUT: !512 = !{!507}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_of_associated_type.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Ints.Main:Container.Main"(ptr %self) #0 !dbg !515 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_38.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !520
// CHECK:STDOUT:   %.loc11_38.2 = load i32, ptr %.loc11_38.1.n, align 4, !dbg !520
// CHECK:STDOUT:   ret i32 %.loc11_38.2, !dbg !521
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %n) #0 !dbg !523 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.bd99b4c472800820(ptr %return, ptr %n), !dbg !529
// CHECK:STDOUT:   ret void, !dbg !530
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.bd99b4c472800820(ptr sret({ i32, i32 }) %return, ptr %x) #0 !dbg !532 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Ints.as.Container.impl.Get.call = call i32 @"_CGet.Ints.Main:Container.Main"(ptr %x), !dbg !537
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !538
// CHECK:STDOUT:   store i32 %Ints.as.Container.impl.Get.call, ptr %tuple.elem0.tuple.elem, align 4, !dbg !538
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !538
// CHECK:STDOUT:   store i32 5, ptr %tuple.elem1.tuple.elem, align 4, !dbg !538
// CHECK:STDOUT:   ret void, !dbg !539
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!514}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !513 = !DIFile(filename: "return_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !514 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !513, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !515 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Ints.Main:Container.Main", scope: null, file: !513, line: 11, type: !212, spFlags: DISPFlagDefinition, unit: !514, retainedNodes: !522)
// CHECK:STDOUT: !516 = !DILocalVariable(arg: 1, scope: !515, type: !7)
// CHECK:STDOUT: !520 = !DILocation(line: 11, column: 34, scope: !515)
// CHECK:STDOUT: !521 = !DILocation(line: 11, column: 27, scope: !515)
// CHECK:STDOUT: !522 = !{!516}
// CHECK:STDOUT: !523 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !513, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !514, retainedNodes: !531)
// CHECK:STDOUT: !524 = !DILocalVariable(arg: 1, scope: !523, type: !7)
// CHECK:STDOUT: !529 = !DILocation(line: 20, column: 10, scope: !523)
// CHECK:STDOUT: !530 = !DILocation(line: 20, column: 3, scope: !523)
// CHECK:STDOUT: !531 = !{!524}
// CHECK:STDOUT: !532 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.bd99b4c472800820", scope: null, file: !513, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !514, retainedNodes: !540)
// CHECK:STDOUT: !533 = !DILocalVariable(arg: 1, scope: !532, type: !7)
// CHECK:STDOUT: !537 = !DILocation(line: 16, column: 11, scope: !532)
// CHECK:STDOUT: !538 = !DILocation(line: 16, column: 10, scope: !532)
// CHECK:STDOUT: !539 = !DILocation(line: 16, column: 3, scope: !532)
// CHECK:STDOUT: !540 = !{!533}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_associated_type.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc12_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %n) #0 !dbg !543 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.bd99b4c472800820(ptr %n), !dbg !549
// CHECK:STDOUT:   ret i32 %G.call, !dbg !550
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !552 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !554
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !554
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !554
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !554
// CHECK:STDOUT:   ret void, !dbg !554
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.bd99b4c472800820(ptr %x) #0 !dbg !556 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !561
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !561
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !562
// CHECK:STDOUT:   %tuple.elem1.loc12.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !562
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 @tuple.a84.loc12_3.1, i64 8, i1 false), !dbg !561
// CHECK:STDOUT:   %tuple.elem1.loc13.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !564
// CHECK:STDOUT:   %.loc13 = load i32, ptr %tuple.elem1.loc13.tuple.elem, align 4, !dbg !564
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t.var), !dbg !561
// CHECK:STDOUT:   ret i32 %.loc13, !dbg !565
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !567 {
// CHECK:STDOUT:   ret void, !dbg !572
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !574 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !578
// CHECK:STDOUT:   ret void, !dbg !579
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!542}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !541 = !DIFile(filename: "var_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !542 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !541, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !543 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !541, line: 16, type: !212, spFlags: DISPFlagDefinition, unit: !542, retainedNodes: !551)
// CHECK:STDOUT: !544 = !DILocalVariable(arg: 1, scope: !543, type: !7)
// CHECK:STDOUT: !549 = !DILocation(line: 17, column: 10, scope: !543)
// CHECK:STDOUT: !550 = !DILocation(line: 17, column: 3, scope: !543)
// CHECK:STDOUT: !551 = !{!544}
// CHECK:STDOUT: !552 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !541, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !542, retainedNodes: !555)
// CHECK:STDOUT: !553 = !DILocalVariable(arg: 1, scope: !552, type: !7)
// CHECK:STDOUT: !554 = !DILocation(line: 12, column: 3, scope: !552)
// CHECK:STDOUT: !555 = !{!553}
// CHECK:STDOUT: !556 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.bd99b4c472800820", scope: null, file: !541, line: 11, type: !212, spFlags: DISPFlagDefinition, unit: !542, retainedNodes: !566)
// CHECK:STDOUT: !557 = !DILocalVariable(arg: 1, scope: !556, type: !7)
// CHECK:STDOUT: !561 = !DILocation(line: 12, column: 3, scope: !556)
// CHECK:STDOUT: !562 = !DILocation(line: 12, column: 26, scope: !556)
// CHECK:STDOUT: !564 = !DILocation(line: 13, column: 10, scope: !556)
// CHECK:STDOUT: !565 = !DILocation(line: 13, column: 3, scope: !556)
// CHECK:STDOUT: !566 = !{!557}
// CHECK:STDOUT: !567 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !542, retainedNodes: !573)
// CHECK:STDOUT: !568 = !DILocalVariable(arg: 1, scope: !567, type: !6)
// CHECK:STDOUT: !572 = !DILocation(line: 36, column: 1, scope: !567)
// CHECK:STDOUT: !573 = !{!568}
// CHECK:STDOUT: !574 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !542, retainedNodes: !580)
// CHECK:STDOUT: !575 = !DILocalVariable(arg: 1, scope: !574, type: !7)
// CHECK:STDOUT: !578 = !DILocation(line: 38, column: 5, scope: !574)
// CHECK:STDOUT: !579 = !DILocation(line: 36, column: 1, scope: !574)
// CHECK:STDOUT: !580 = !{!575}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !583 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !586
// CHECK:STDOUT:   ret i32 %M.call, !dbg !587
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !588 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !590
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !590
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !590
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !590
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !590
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !590
// CHECK:STDOUT:   ret void, !dbg !590
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !592 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !594
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !594
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !594
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !594
// CHECK:STDOUT:   ret void, !dbg !594
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !596 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !598
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !598
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !598
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !598
// CHECK:STDOUT:   ret void, !dbg !598
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !600 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { [3 x i32], i32 }, align 4, !dbg !605
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !605
// CHECK:STDOUT:   %.ecd.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %c.var, i32 0, i32 0, !dbg !608
// CHECK:STDOUT:   %.69a.array.index = getelementptr inbounds [3 x i32], ptr %.ecd.a, i32 0, i64 0, !dbg !607
// CHECK:STDOUT:   store i32 %x, ptr %.69a.array.index, align 4, !dbg !607
// CHECK:STDOUT:   %.47e.array.index = getelementptr inbounds [3 x i32], ptr %.ecd.a, i32 0, i64 1, !dbg !607
// CHECK:STDOUT:   %.c0e.array.index = getelementptr inbounds [3 x i32], ptr %.ecd.a, i32 0, i64 2, !dbg !607
// CHECK:STDOUT:   store i32 2, ptr %.47e.array.index, align 4, !dbg !607
// CHECK:STDOUT:   store i32 3, ptr %.c0e.array.index, align 4, !dbg !607
// CHECK:STDOUT:   %.ae2.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %c.var, i32 0, i32 1, !dbg !608
// CHECK:STDOUT:   store i32 3, ptr %.ae2.n, align 4, !dbg !608
// CHECK:STDOUT:   %.dcb.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %c.var, i32 0, i32 1, !dbg !610
// CHECK:STDOUT:   %.f19 = load i32, ptr %.dcb.n, align 4, !dbg !610
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %c.var), !dbg !605
// CHECK:STDOUT:   ret i32 %.f19, !dbg !611
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !613 {
// CHECK:STDOUT:   ret void, !dbg !618
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !620 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !624
// CHECK:STDOUT:   ret void, !dbg !625
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !627 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !631
// CHECK:STDOUT:   ret void, !dbg !632
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!582}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !581 = !DIFile(filename: "var_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !582 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !581, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !583 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !581, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !582)
// CHECK:STDOUT: !586 = !DILocation(line: 14, column: 10, scope: !583)
// CHECK:STDOUT: !587 = !DILocation(line: 14, column: 3, scope: !583)
// CHECK:STDOUT: !588 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !581, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !591)
// CHECK:STDOUT: !589 = !DILocalVariable(arg: 1, scope: !588, type: !7)
// CHECK:STDOUT: !590 = !DILocation(line: 9, column: 3, scope: !588)
// CHECK:STDOUT: !591 = !{!589}
// CHECK:STDOUT: !592 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !581, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !595)
// CHECK:STDOUT: !593 = !DILocalVariable(arg: 1, scope: !592, type: !7)
// CHECK:STDOUT: !594 = !DILocation(line: 9, column: 3, scope: !592)
// CHECK:STDOUT: !595 = !{!593}
// CHECK:STDOUT: !596 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !581, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !599)
// CHECK:STDOUT: !597 = !DILocalVariable(arg: 1, scope: !596, type: !7)
// CHECK:STDOUT: !598 = !DILocation(line: 9, column: 3, scope: !596)
// CHECK:STDOUT: !599 = !{!597}
// CHECK:STDOUT: !600 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !581, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !612)
// CHECK:STDOUT: !601 = !DILocalVariable(arg: 1, scope: !600, type: !6)
// CHECK:STDOUT: !605 = !DILocation(line: 9, column: 3, scope: !600)
// CHECK:STDOUT: !607 = !DILocation(line: 9, column: 25, scope: !600)
// CHECK:STDOUT: !608 = !DILocation(line: 9, column: 19, scope: !600)
// CHECK:STDOUT: !610 = !DILocation(line: 10, column: 10, scope: !600)
// CHECK:STDOUT: !611 = !DILocation(line: 10, column: 3, scope: !600)
// CHECK:STDOUT: !612 = !{!601}
// CHECK:STDOUT: !613 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !619)
// CHECK:STDOUT: !614 = !DILocalVariable(arg: 1, scope: !613, type: !6)
// CHECK:STDOUT: !618 = !DILocation(line: 36, column: 1, scope: !613)
// CHECK:STDOUT: !619 = !{!614}
// CHECK:STDOUT: !620 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !626)
// CHECK:STDOUT: !621 = !DILocalVariable(arg: 1, scope: !620, type: !7)
// CHECK:STDOUT: !624 = !DILocation(line: 38, column: 5, scope: !620)
// CHECK:STDOUT: !625 = !DILocation(line: 36, column: 1, scope: !620)
// CHECK:STDOUT: !626 = !{!621}
// CHECK:STDOUT: !627 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !582, retainedNodes: !633)
// CHECK:STDOUT: !628 = !DILocalVariable(arg: 1, scope: !627, type: !7)
// CHECK:STDOUT: !631 = !DILocation(line: 38, column: 5, scope: !627)
// CHECK:STDOUT: !632 = !DILocation(line: 36, column: 1, scope: !627)
// CHECK:STDOUT: !633 = !{!628}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "return_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ [3 x i32], i32 }) %return) #0 !dbg !636 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 5), !dbg !639
// CHECK:STDOUT:   ret void, !dbg !640
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ [3 x i32], i32 }) %return, i32 %x) #0 !dbg !641 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.582.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %return, i32 0, i32 0, !dbg !648
// CHECK:STDOUT:   %.87b7.array.index = getelementptr inbounds [3 x i32], ptr %.582.a, i32 0, i64 0, !dbg !647
// CHECK:STDOUT:   %.a8e.array.index = getelementptr inbounds [3 x i32], ptr %.582.a, i32 0, i64 1, !dbg !647
// CHECK:STDOUT:   store i32 %x, ptr %.a8e.array.index, align 4, !dbg !647
// CHECK:STDOUT:   %.3d9.array.index = getelementptr inbounds [3 x i32], ptr %.582.a, i32 0, i64 2, !dbg !647
// CHECK:STDOUT:   store i32 4, ptr %.87b7.array.index, align 4, !dbg !647
// CHECK:STDOUT:   store i32 6, ptr %.3d9.array.index, align 4, !dbg !647
// CHECK:STDOUT:   %.19a.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %return, i32 0, i32 1, !dbg !648
// CHECK:STDOUT:   store i32 3, ptr %.19a.n, align 4, !dbg !648
// CHECK:STDOUT:   ret void, !dbg !649
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!635}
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
// CHECK:STDOUT: !634 = !DIFile(filename: "return_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !635 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !634, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !636 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !634, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !635)
// CHECK:STDOUT: !639 = !DILocation(line: 13, column: 10, scope: !636)
// CHECK:STDOUT: !640 = !DILocation(line: 13, column: 3, scope: !636)
// CHECK:STDOUT: !641 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !634, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !635, retainedNodes: !650)
// CHECK:STDOUT: !642 = !DILocalVariable(arg: 1, scope: !641, type: !6)
// CHECK:STDOUT: !647 = !DILocation(line: 9, column: 16, scope: !641)
// CHECK:STDOUT: !648 = !DILocation(line: 9, column: 10, scope: !641)
// CHECK:STDOUT: !649 = !DILocation(line: 9, column: 3, scope: !641)
// CHECK:STDOUT: !650 = !{!642}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_struct_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_struct_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !653 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !656
// CHECK:STDOUT:   ret i32 %M.call, !dbg !657
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !658 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !660
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !660
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !660
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !660
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !660
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !660
// CHECK:STDOUT:   ret void, !dbg !660
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !662 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !664
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !664
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !664
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !664
// CHECK:STDOUT:   ret void, !dbg !664
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !666 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !668
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !668
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !668
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !668
// CHECK:STDOUT:   ret void, !dbg !668
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.717124795a559f7c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !670 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.d = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !672
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.d), !dbg !672
// CHECK:STDOUT:   %.loc9_3.4.c = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !672
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %.loc9_3.4.c), !dbg !672
// CHECK:STDOUT:   ret void, !dbg !672
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !674 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !679
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !679
// CHECK:STDOUT:   %.e6a.c = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %s.var, i32 0, i32 0, !dbg !684
// CHECK:STDOUT:   %.87c.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.e6a.c, i32 0, i32 0, !dbg !682
// CHECK:STDOUT:   %.360.array.index = getelementptr inbounds [3 x i32], ptr %.87c.a, i32 0, i64 0, !dbg !681
// CHECK:STDOUT:   store i32 %x, ptr %.360.array.index, align 4, !dbg !681
// CHECK:STDOUT:   %.75e.array.index = getelementptr inbounds [3 x i32], ptr %.87c.a, i32 0, i64 1, !dbg !681
// CHECK:STDOUT:   %.76f.array.index = getelementptr inbounds [3 x i32], ptr %.87c.a, i32 0, i64 2, !dbg !681
// CHECK:STDOUT:   store i32 2, ptr %.75e.array.index, align 4, !dbg !681
// CHECK:STDOUT:   store i32 3, ptr %.76f.array.index, align 4, !dbg !681
// CHECK:STDOUT:   %.5ad.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.e6a.c, i32 0, i32 1, !dbg !682
// CHECK:STDOUT:   store i32 3, ptr %.5ad.n, align 4, !dbg !682
// CHECK:STDOUT:   %.loc9_72.3.d = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %s.var, i32 0, i32 1, !dbg !684
// CHECK:STDOUT:   store i32 %x, ptr %.loc9_72.3.d, align 4, !dbg !684
// CHECK:STDOUT:   %.713.d = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %s.var, i32 0, i32 1, !dbg !686
// CHECK:STDOUT:   %.9c3 = load i32, ptr %.713.d, align 4, !dbg !686
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.cf466dc31bb5a099(ptr %s.var), !dbg !679
// CHECK:STDOUT:   ret i32 %.9c3, !dbg !687
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !689 {
// CHECK:STDOUT:   ret void, !dbg !694
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !696 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !700
// CHECK:STDOUT:   ret void, !dbg !701
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !703 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !707
// CHECK:STDOUT:   ret void, !dbg !708
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.cf466dc31bb5a099(ptr %t) #0 !dbg !710 {
// CHECK:STDOUT:   call void @"_COp.717124795a559f7c:core.SubobjectDestroy.Core"(ptr %t), !dbg !714
// CHECK:STDOUT:   ret void, !dbg !715
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!652}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !651 = !DIFile(filename: "var_struct_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !652 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !651, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !653 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !651, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !652)
// CHECK:STDOUT: !656 = !DILocation(line: 14, column: 10, scope: !653)
// CHECK:STDOUT: !657 = !DILocation(line: 14, column: 3, scope: !653)
// CHECK:STDOUT: !658 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !651, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !661)
// CHECK:STDOUT: !659 = !DILocalVariable(arg: 1, scope: !658, type: !7)
// CHECK:STDOUT: !660 = !DILocation(line: 9, column: 3, scope: !658)
// CHECK:STDOUT: !661 = !{!659}
// CHECK:STDOUT: !662 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !651, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !665)
// CHECK:STDOUT: !663 = !DILocalVariable(arg: 1, scope: !662, type: !7)
// CHECK:STDOUT: !664 = !DILocation(line: 9, column: 3, scope: !662)
// CHECK:STDOUT: !665 = !{!663}
// CHECK:STDOUT: !666 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !651, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !669)
// CHECK:STDOUT: !667 = !DILocalVariable(arg: 1, scope: !666, type: !7)
// CHECK:STDOUT: !668 = !DILocation(line: 9, column: 3, scope: !666)
// CHECK:STDOUT: !669 = !{!667}
// CHECK:STDOUT: !670 = distinct !DISubprogram(name: "Op", linkageName: "_COp.717124795a559f7c:core.SubobjectDestroy.Core", scope: null, file: !651, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !673)
// CHECK:STDOUT: !671 = !DILocalVariable(arg: 1, scope: !670, type: !7)
// CHECK:STDOUT: !672 = !DILocation(line: 9, column: 3, scope: !670)
// CHECK:STDOUT: !673 = !{!671}
// CHECK:STDOUT: !674 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !651, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !688)
// CHECK:STDOUT: !675 = !DILocalVariable(arg: 1, scope: !674, type: !6)
// CHECK:STDOUT: !679 = !DILocation(line: 9, column: 3, scope: !674)
// CHECK:STDOUT: !681 = !DILocation(line: 9, column: 46, scope: !674)
// CHECK:STDOUT: !682 = !DILocation(line: 9, column: 40, scope: !674)
// CHECK:STDOUT: !684 = !DILocation(line: 9, column: 34, scope: !674)
// CHECK:STDOUT: !686 = !DILocation(line: 10, column: 10, scope: !674)
// CHECK:STDOUT: !687 = !DILocation(line: 10, column: 3, scope: !674)
// CHECK:STDOUT: !688 = !{!675}
// CHECK:STDOUT: !689 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !695)
// CHECK:STDOUT: !690 = !DILocalVariable(arg: 1, scope: !689, type: !6)
// CHECK:STDOUT: !694 = !DILocation(line: 36, column: 1, scope: !689)
// CHECK:STDOUT: !695 = !{!690}
// CHECK:STDOUT: !696 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !702)
// CHECK:STDOUT: !697 = !DILocalVariable(arg: 1, scope: !696, type: !7)
// CHECK:STDOUT: !700 = !DILocation(line: 38, column: 5, scope: !696)
// CHECK:STDOUT: !701 = !DILocation(line: 36, column: 1, scope: !696)
// CHECK:STDOUT: !702 = !{!697}
// CHECK:STDOUT: !703 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !709)
// CHECK:STDOUT: !704 = !DILocalVariable(arg: 1, scope: !703, type: !7)
// CHECK:STDOUT: !707 = !DILocation(line: 38, column: 5, scope: !703)
// CHECK:STDOUT: !708 = !DILocation(line: 36, column: 1, scope: !703)
// CHECK:STDOUT: !709 = !{!704}
// CHECK:STDOUT: !710 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.cf466dc31bb5a099", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !652, retainedNodes: !716)
// CHECK:STDOUT: !711 = !DILocalVariable(arg: 1, scope: !710, type: !7)
// CHECK:STDOUT: !714 = !DILocation(line: 38, column: 5, scope: !710)
// CHECK:STDOUT: !715 = !DILocation(line: 36, column: 1, scope: !710)
// CHECK:STDOUT: !716 = !{!711}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !719 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !722
// CHECK:STDOUT:   ret i32 %M.call, !dbg !723
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !724 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !726
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !726
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !726
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !726
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !726
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !726
// CHECK:STDOUT:   ret void, !dbg !726
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !728 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !730
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !730
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !730
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !730
// CHECK:STDOUT:   ret void, !dbg !730
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !732 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !734
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !734
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !734
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !734
// CHECK:STDOUT:   ret void, !dbg !734
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f52c9a9981890fb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !736 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !738
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !738
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !738
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %tuple.elem0.tuple.elem), !dbg !738
// CHECK:STDOUT:   ret void, !dbg !738
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !740 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !745
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !745
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %t.var, i32 0, i32 0, !dbg !750
// CHECK:STDOUT:   %.c8a.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %tuple.elem0.tuple.elem, i32 0, i32 0, !dbg !748
// CHECK:STDOUT:   %.855.array.index = getelementptr inbounds [3 x i32], ptr %.c8a.a, i32 0, i64 0, !dbg !747
// CHECK:STDOUT:   %.441.array.index = getelementptr inbounds [3 x i32], ptr %.c8a.a, i32 0, i64 1, !dbg !747
// CHECK:STDOUT:   %.95e.array.index = getelementptr inbounds [3 x i32], ptr %.c8a.a, i32 0, i64 2, !dbg !747
// CHECK:STDOUT:   store i32 %x, ptr %.95e.array.index, align 4, !dbg !747
// CHECK:STDOUT:   store i32 1, ptr %.855.array.index, align 4, !dbg !747
// CHECK:STDOUT:   store i32 2, ptr %.441.array.index, align 4, !dbg !747
// CHECK:STDOUT:   %.d30.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %tuple.elem0.tuple.elem, i32 0, i32 1, !dbg !748
// CHECK:STDOUT:   store i32 3, ptr %.d30.n, align 4, !dbg !748
// CHECK:STDOUT:   %tuple.elem1.loc9.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %t.var, i32 0, i32 1, !dbg !750
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.loc9.tuple.elem, align 4, !dbg !750
// CHECK:STDOUT:   %tuple.elem1.loc10.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %t.var, i32 0, i32 1, !dbg !752
// CHECK:STDOUT:   %.loc10 = load i32, ptr %tuple.elem1.loc10.tuple.elem, align 4, !dbg !752
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f73c89ac6c4f0b60(ptr %t.var), !dbg !745
// CHECK:STDOUT:   ret i32 %.loc10, !dbg !753
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !755 {
// CHECK:STDOUT:   ret void, !dbg !760
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !762 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !766
// CHECK:STDOUT:   ret void, !dbg !767
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !769 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !773
// CHECK:STDOUT:   ret void, !dbg !774
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f73c89ac6c4f0b60(ptr %t) #0 !dbg !776 {
// CHECK:STDOUT:   call void @"_COp.6f52c9a9981890fb:core.SubobjectDestroy.Core"(ptr %t), !dbg !780
// CHECK:STDOUT:   ret void, !dbg !781
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!718}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !717 = !DIFile(filename: "var_tuple_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !718 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !717, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !719 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !717, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !718)
// CHECK:STDOUT: !722 = !DILocation(line: 14, column: 10, scope: !719)
// CHECK:STDOUT: !723 = !DILocation(line: 14, column: 3, scope: !719)
// CHECK:STDOUT: !724 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !717, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !727)
// CHECK:STDOUT: !725 = !DILocalVariable(arg: 1, scope: !724, type: !7)
// CHECK:STDOUT: !726 = !DILocation(line: 9, column: 3, scope: !724)
// CHECK:STDOUT: !727 = !{!725}
// CHECK:STDOUT: !728 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !717, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !731)
// CHECK:STDOUT: !729 = !DILocalVariable(arg: 1, scope: !728, type: !7)
// CHECK:STDOUT: !730 = !DILocation(line: 9, column: 3, scope: !728)
// CHECK:STDOUT: !731 = !{!729}
// CHECK:STDOUT: !732 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !717, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !735)
// CHECK:STDOUT: !733 = !DILocalVariable(arg: 1, scope: !732, type: !7)
// CHECK:STDOUT: !734 = !DILocation(line: 9, column: 3, scope: !732)
// CHECK:STDOUT: !735 = !{!733}
// CHECK:STDOUT: !736 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f52c9a9981890fb:core.SubobjectDestroy.Core", scope: null, file: !717, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !739)
// CHECK:STDOUT: !737 = !DILocalVariable(arg: 1, scope: !736, type: !7)
// CHECK:STDOUT: !738 = !DILocation(line: 9, column: 3, scope: !736)
// CHECK:STDOUT: !739 = !{!737}
// CHECK:STDOUT: !740 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !717, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !754)
// CHECK:STDOUT: !741 = !DILocalVariable(arg: 1, scope: !740, type: !6)
// CHECK:STDOUT: !745 = !DILocation(line: 9, column: 3, scope: !740)
// CHECK:STDOUT: !747 = !DILocation(line: 9, column: 33, scope: !740)
// CHECK:STDOUT: !748 = !DILocation(line: 9, column: 27, scope: !740)
// CHECK:STDOUT: !750 = !DILocation(line: 9, column: 26, scope: !740)
// CHECK:STDOUT: !752 = !DILocation(line: 10, column: 10, scope: !740)
// CHECK:STDOUT: !753 = !DILocation(line: 10, column: 3, scope: !740)
// CHECK:STDOUT: !754 = !{!741}
// CHECK:STDOUT: !755 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !761)
// CHECK:STDOUT: !756 = !DILocalVariable(arg: 1, scope: !755, type: !6)
// CHECK:STDOUT: !760 = !DILocation(line: 36, column: 1, scope: !755)
// CHECK:STDOUT: !761 = !{!756}
// CHECK:STDOUT: !762 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !768)
// CHECK:STDOUT: !763 = !DILocalVariable(arg: 1, scope: !762, type: !7)
// CHECK:STDOUT: !766 = !DILocation(line: 38, column: 5, scope: !762)
// CHECK:STDOUT: !767 = !DILocation(line: 36, column: 1, scope: !762)
// CHECK:STDOUT: !768 = !{!763}
// CHECK:STDOUT: !769 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !775)
// CHECK:STDOUT: !770 = !DILocalVariable(arg: 1, scope: !769, type: !7)
// CHECK:STDOUT: !773 = !DILocation(line: 38, column: 5, scope: !769)
// CHECK:STDOUT: !774 = !DILocation(line: 36, column: 1, scope: !769)
// CHECK:STDOUT: !775 = !{!770}
// CHECK:STDOUT: !776 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f73c89ac6c4f0b60", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !718, retainedNodes: !782)
// CHECK:STDOUT: !777 = !DILocalVariable(arg: 1, scope: !776, type: !7)
// CHECK:STDOUT: !780 = !DILocation(line: 38, column: 5, scope: !776)
// CHECK:STDOUT: !781 = !DILocation(line: 36, column: 1, scope: !776)
// CHECK:STDOUT: !782 = !{!777}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_array_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_array_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.dd8 = internal constant [3 x i32] [i32 4, i32 5, i32 6]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !785 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !788
// CHECK:STDOUT:   ret i32 %M.call, !dbg !789
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !790 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !792
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !792
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !792
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !792
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !792
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !792
// CHECK:STDOUT:   ret void, !dbg !792
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !794 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !796
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !796
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !796
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !796
// CHECK:STDOUT:   ret void, !dbg !796
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !798 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !800
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !800
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !800
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !800
// CHECK:STDOUT:   ret void, !dbg !800
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f0598c3f7182fb18:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !802 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %self, i32 0, i64 1, !dbg !804
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %.loc9_3.1.array.index), !dbg !804
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %self, i32 0, i64 0, !dbg !804
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %.loc9_3.4.array.index), !dbg !804
// CHECK:STDOUT:   ret void, !dbg !804
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !806 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [2 x { [3 x i32], i32 }], align 4, !dbg !811
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !811
// CHECK:STDOUT:   %.607.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %v.var, i32 0, i64 0, !dbg !817
// CHECK:STDOUT:   %.ee0.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.607.array.index, i32 0, i32 0, !dbg !814
// CHECK:STDOUT:   %.f3c.array.index = getelementptr inbounds [3 x i32], ptr %.ee0.a, i32 0, i64 0, !dbg !813
// CHECK:STDOUT:   store i32 %x, ptr %.f3c.array.index, align 4, !dbg !813
// CHECK:STDOUT:   %.1b4.array.index = getelementptr inbounds [3 x i32], ptr %.ee0.a, i32 0, i64 1, !dbg !813
// CHECK:STDOUT:   %.bfb.array.index = getelementptr inbounds [3 x i32], ptr %.ee0.a, i32 0, i64 2, !dbg !813
// CHECK:STDOUT:   store i32 2, ptr %.1b4.array.index, align 4, !dbg !813
// CHECK:STDOUT:   store i32 3, ptr %.bfb.array.index, align 4, !dbg !813
// CHECK:STDOUT:   %.dcf.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.607.array.index, i32 0, i32 1, !dbg !814
// CHECK:STDOUT:   store i32 3, ptr %.dcf.n, align 4, !dbg !814
// CHECK:STDOUT:   %.fa4.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %v.var, i32 0, i64 1, !dbg !817
// CHECK:STDOUT:   %.34f.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.fa4.array.index, i32 0, i32 0, !dbg !816
// CHECK:STDOUT:   %.58b.array.index = getelementptr inbounds [3 x i32], ptr %.34f.a, i32 0, i64 0, !dbg !818
// CHECK:STDOUT:   %.a8f.array.index = getelementptr inbounds [3 x i32], ptr %.34f.a, i32 0, i64 1, !dbg !818
// CHECK:STDOUT:   %.7fa.array.index = getelementptr inbounds [3 x i32], ptr %.34f.a, i32 0, i64 2, !dbg !818
// CHECK:STDOUT:   %.ca5.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.fa4.array.index, i32 0, i32 1, !dbg !816
// CHECK:STDOUT:   store i32 %x, ptr %.ca5.n, align 4, !dbg !816
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.34f.a, ptr align 4 @array.dd8, i64 12, i1 false), !dbg !816
// CHECK:STDOUT:   %.b34.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %v.var, i32 0, i32 1, !dbg !820
// CHECK:STDOUT:   %.dd1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.b34.array.index, i32 0, i32 1, !dbg !820
// CHECK:STDOUT:   %.2a6 = load i32, ptr %.dd1.n, align 4, !dbg !820
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8b96a92e58aca424(ptr %v.var), !dbg !811
// CHECK:STDOUT:   ret i32 %.2a6, !dbg !821
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !823 {
// CHECK:STDOUT:   ret void, !dbg !828
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !830 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !834
// CHECK:STDOUT:   ret void, !dbg !835
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !837 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !841
// CHECK:STDOUT:   ret void, !dbg !842
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8b96a92e58aca424(ptr %t) #0 !dbg !844 {
// CHECK:STDOUT:   call void @"_COp.f0598c3f7182fb18:core.SubobjectDestroy.Core"(ptr %t), !dbg !848
// CHECK:STDOUT:   ret void, !dbg !849
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4bce4c96155993aa, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!784}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !783 = !DIFile(filename: "var_array_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !784 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !783, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !785 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !783, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !784)
// CHECK:STDOUT: !788 = !DILocation(line: 14, column: 10, scope: !785)
// CHECK:STDOUT: !789 = !DILocation(line: 14, column: 3, scope: !785)
// CHECK:STDOUT: !790 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !783, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !793)
// CHECK:STDOUT: !791 = !DILocalVariable(arg: 1, scope: !790, type: !7)
// CHECK:STDOUT: !792 = !DILocation(line: 9, column: 3, scope: !790)
// CHECK:STDOUT: !793 = !{!791}
// CHECK:STDOUT: !794 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !783, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !797)
// CHECK:STDOUT: !795 = !DILocalVariable(arg: 1, scope: !794, type: !7)
// CHECK:STDOUT: !796 = !DILocation(line: 9, column: 3, scope: !794)
// CHECK:STDOUT: !797 = !{!795}
// CHECK:STDOUT: !798 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !783, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !801)
// CHECK:STDOUT: !799 = !DILocalVariable(arg: 1, scope: !798, type: !7)
// CHECK:STDOUT: !800 = !DILocation(line: 9, column: 3, scope: !798)
// CHECK:STDOUT: !801 = !{!799}
// CHECK:STDOUT: !802 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f0598c3f7182fb18:core.SubobjectDestroy.Core", scope: null, file: !783, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !805)
// CHECK:STDOUT: !803 = !DILocalVariable(arg: 1, scope: !802, type: !7)
// CHECK:STDOUT: !804 = !DILocation(line: 9, column: 3, scope: !802)
// CHECK:STDOUT: !805 = !{!803}
// CHECK:STDOUT: !806 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !783, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !822)
// CHECK:STDOUT: !807 = !DILocalVariable(arg: 1, scope: !806, type: !6)
// CHECK:STDOUT: !811 = !DILocation(line: 9, column: 3, scope: !806)
// CHECK:STDOUT: !813 = !DILocation(line: 9, column: 36, scope: !806)
// CHECK:STDOUT: !814 = !DILocation(line: 9, column: 30, scope: !806)
// CHECK:STDOUT: !816 = !DILocation(line: 9, column: 56, scope: !806)
// CHECK:STDOUT: !817 = !DILocation(line: 9, column: 29, scope: !806)
// CHECK:STDOUT: !818 = !DILocation(line: 9, column: 62, scope: !806)
// CHECK:STDOUT: !820 = !DILocation(line: 10, column: 10, scope: !806)
// CHECK:STDOUT: !821 = !DILocation(line: 10, column: 3, scope: !806)
// CHECK:STDOUT: !822 = !{!807}
// CHECK:STDOUT: !823 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !829)
// CHECK:STDOUT: !824 = !DILocalVariable(arg: 1, scope: !823, type: !6)
// CHECK:STDOUT: !828 = !DILocation(line: 36, column: 1, scope: !823)
// CHECK:STDOUT: !829 = !{!824}
// CHECK:STDOUT: !830 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !836)
// CHECK:STDOUT: !831 = !DILocalVariable(arg: 1, scope: !830, type: !7)
// CHECK:STDOUT: !834 = !DILocation(line: 38, column: 5, scope: !830)
// CHECK:STDOUT: !835 = !DILocation(line: 36, column: 1, scope: !830)
// CHECK:STDOUT: !836 = !{!831}
// CHECK:STDOUT: !837 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !843)
// CHECK:STDOUT: !838 = !DILocalVariable(arg: 1, scope: !837, type: !7)
// CHECK:STDOUT: !841 = !DILocation(line: 38, column: 5, scope: !837)
// CHECK:STDOUT: !842 = !DILocation(line: 36, column: 1, scope: !837)
// CHECK:STDOUT: !843 = !{!838}
// CHECK:STDOUT: !844 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8b96a92e58aca424", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !784, retainedNodes: !850)
// CHECK:STDOUT: !845 = !DILocalVariable(arg: 1, scope: !844, type: !7)
// CHECK:STDOUT: !848 = !DILocation(line: 38, column: 5, scope: !844)
// CHECK:STDOUT: !849 = !DILocation(line: 36, column: 1, scope: !844)
// CHECK:STDOUT: !850 = !{!845}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_template_value_field.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_template_value_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !853 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !856
// CHECK:STDOUT:   ret i32 %M.call, !dbg !857
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !858 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_32.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !860
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_32.1.b), !dbg !860
// CHECK:STDOUT:   %.loc9_32.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !860
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_32.4.a), !dbg !860
// CHECK:STDOUT:   ret void, !dbg !860
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.d83e65b7a24285da:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !862 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_32.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !864
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_32.1.b), !dbg !864
// CHECK:STDOUT:   %.loc9_32.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !864
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_32.4.a), !dbg !864
// CHECK:STDOUT:   ret void, !dbg !864
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !866 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.232.temp = alloca { i32, i32 }, align 4, !dbg !872
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.232.temp), !dbg !872
// CHECK:STDOUT:   %.4b3.a = getelementptr inbounds nuw { i32, i32 }, ptr %.232.temp, i32 0, i32 0, !dbg !872
// CHECK:STDOUT:   store i32 %x, ptr %.4b3.a, align 4, !dbg !872
// CHECK:STDOUT:   %.8b4.b = getelementptr inbounds nuw { i32, i32 }, ptr %.232.temp, i32 0, i32 1, !dbg !872
// CHECK:STDOUT:   store i32 3, ptr %.8b4.b, align 4, !dbg !872
// CHECK:STDOUT:   %.8c7.a = getelementptr inbounds nuw { i32, i32 }, ptr %.232.temp, i32 0, i32 0, !dbg !875
// CHECK:STDOUT:   %.d40 = load i32, ptr %.8c7.a, align 4, !dbg !875
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.601677d56bed83b7(ptr %.232.temp), !dbg !872
// CHECK:STDOUT:   ret i32 %.d40, !dbg !876
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !878 {
// CHECK:STDOUT:   ret void, !dbg !883
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.601677d56bed83b7(ptr %t) #0 !dbg !885 {
// CHECK:STDOUT:   call void @"_COp.d83e65b7a24285da:core.SubobjectDestroy.Core"(ptr %t), !dbg !889
// CHECK:STDOUT:   ret void, !dbg !890
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!852}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !851 = !DIFile(filename: "let_class_value_with_template_value_field.carbon", directory: "")
// CHECK:STDOUT: !852 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !851, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !853 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !851, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !852)
// CHECK:STDOUT: !856 = !DILocation(line: 14, column: 10, scope: !853)
// CHECK:STDOUT: !857 = !DILocation(line: 14, column: 3, scope: !853)
// CHECK:STDOUT: !858 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !851, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !852, retainedNodes: !861)
// CHECK:STDOUT: !859 = !DILocalVariable(arg: 1, scope: !858, type: !7)
// CHECK:STDOUT: !860 = !DILocation(line: 9, column: 17, scope: !858)
// CHECK:STDOUT: !861 = !{!859}
// CHECK:STDOUT: !862 = distinct !DISubprogram(name: "Op", linkageName: "_COp.d83e65b7a24285da:core.SubobjectDestroy.Core", scope: null, file: !851, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !852, retainedNodes: !865)
// CHECK:STDOUT: !863 = !DILocalVariable(arg: 1, scope: !862, type: !7)
// CHECK:STDOUT: !864 = !DILocation(line: 9, column: 17, scope: !862)
// CHECK:STDOUT: !865 = !{!863}
// CHECK:STDOUT: !866 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !851, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !852, retainedNodes: !877)
// CHECK:STDOUT: !867 = !DILocalVariable(arg: 1, scope: !866, type: !6)
// CHECK:STDOUT: !872 = !DILocation(line: 9, column: 17, scope: !866)
// CHECK:STDOUT: !875 = !DILocation(line: 10, column: 10, scope: !866)
// CHECK:STDOUT: !876 = !DILocation(line: 10, column: 3, scope: !866)
// CHECK:STDOUT: !877 = !{!867}
// CHECK:STDOUT: !878 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !852, retainedNodes: !884)
// CHECK:STDOUT: !879 = !DILocalVariable(arg: 1, scope: !878, type: !6)
// CHECK:STDOUT: !883 = !DILocation(line: 36, column: 1, scope: !878)
// CHECK:STDOUT: !884 = !{!879}
// CHECK:STDOUT: !885 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.601677d56bed83b7", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !852, retainedNodes: !891)
// CHECK:STDOUT: !886 = !DILocalVariable(arg: 1, scope: !885, type: !7)
// CHECK:STDOUT: !889 = !DILocation(line: 38, column: 5, scope: !885)
// CHECK:STDOUT: !890 = !DILocation(line: 36, column: 1, scope: !885)
// CHECK:STDOUT: !891 = !{!886}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @Box.val.loc9_29.2 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !894 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main.55456748a8a2eb70(i32 3), !dbg !897
// CHECK:STDOUT:   ret i32 %Get.call, !dbg !898
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !899 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_29.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !901
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_29.1.n), !dbg !901
// CHECK:STDOUT:   %.loc9_29.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !901
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_29.4.item), !dbg !901
// CHECK:STDOUT:   ret void, !dbg !901
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c708f2f86d538747:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !903 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_29.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !905
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_29.1.n), !dbg !905
// CHECK:STDOUT:   %.loc9_29.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !905
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_29.4.item), !dbg !905
// CHECK:STDOUT:   ret void, !dbg !905
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Main.55456748a8a2eb70(i32 %x) #0 !dbg !907 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.ac9.temp = alloca { i32, i32 }, align 4, !dbg !912
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.ac9.temp), !dbg !912
// CHECK:STDOUT:   %.edf.item = getelementptr inbounds nuw { i32, i32 }, ptr %.ac9.temp, i32 0, i32 0, !dbg !912
// CHECK:STDOUT:   %.897 = load i32, ptr @Box.val.loc9_29.2, align 4, !dbg !915
// CHECK:STDOUT:   %.340 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.loc9_29.2, i64 4), align 4, !dbg !916
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.897, %.340, !dbg !915
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2eba8abb3840c8c3(ptr @Box.val), !dbg !912
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !917
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !919 {
// CHECK:STDOUT:   ret void, !dbg !924
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2eba8abb3840c8c3(ptr %t) #0 !dbg !926 {
// CHECK:STDOUT:   call void @"_COp.c708f2f86d538747:core.SubobjectDestroy.Core"(ptr %t), !dbg !930
// CHECK:STDOUT:   ret void, !dbg !931
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!893}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !892 = !DIFile(filename: "let_class_value_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !893 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !892, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !894 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !892, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !893)
// CHECK:STDOUT: !897 = !DILocation(line: 14, column: 10, scope: !894)
// CHECK:STDOUT: !898 = !DILocation(line: 14, column: 3, scope: !894)
// CHECK:STDOUT: !899 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core", scope: null, file: !892, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !893, retainedNodes: !902)
// CHECK:STDOUT: !900 = !DILocalVariable(arg: 1, scope: !899, type: !7)
// CHECK:STDOUT: !901 = !DILocation(line: 9, column: 19, scope: !899)
// CHECK:STDOUT: !902 = !{!900}
// CHECK:STDOUT: !903 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c708f2f86d538747:core.SubobjectDestroy.Core", scope: null, file: !892, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !893, retainedNodes: !906)
// CHECK:STDOUT: !904 = !DILocalVariable(arg: 1, scope: !903, type: !7)
// CHECK:STDOUT: !905 = !DILocation(line: 9, column: 19, scope: !903)
// CHECK:STDOUT: !906 = !{!904}
// CHECK:STDOUT: !907 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.55456748a8a2eb70", scope: null, file: !892, line: 8, type: !106, spFlags: DISPFlagDefinition, unit: !893, retainedNodes: !918)
// CHECK:STDOUT: !908 = !DILocalVariable(arg: 1, scope: !907, type: !6)
// CHECK:STDOUT: !912 = !DILocation(line: 9, column: 19, scope: !907)
// CHECK:STDOUT: !915 = !DILocation(line: 10, column: 10, scope: !907)
// CHECK:STDOUT: !916 = !DILocation(line: 10, column: 19, scope: !907)
// CHECK:STDOUT: !917 = !DILocation(line: 10, column: 3, scope: !907)
// CHECK:STDOUT: !918 = !{!908}
// CHECK:STDOUT: !919 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !893, retainedNodes: !925)
// CHECK:STDOUT: !920 = !DILocalVariable(arg: 1, scope: !919, type: !6)
// CHECK:STDOUT: !924 = !DILocation(line: 36, column: 1, scope: !919)
// CHECK:STDOUT: !925 = !{!920}
// CHECK:STDOUT: !926 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2eba8abb3840c8c3", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !893, retainedNodes: !932)
// CHECK:STDOUT: !927 = !DILocalVariable(arg: 1, scope: !926, type: !7)
// CHECK:STDOUT: !930 = !DILocation(line: 38, column: 5, scope: !926)
// CHECK:STDOUT: !931 = !DILocation(line: 36, column: 1, scope: !926)
// CHECK:STDOUT: !932 = !{!927}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_field_default_from_template_value.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_field_default_from_template_value.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.408 = internal constant { i32, i32 } { i32 3, i32 5 }
// CHECK:STDOUT: @C.val.408.loc9_21.8 = internal constant { i32, i32 } { i32 3, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !935 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !938
// CHECK:STDOUT:   ret i32 %G.call, !dbg !939
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !940 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !942
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.1.b), !dbg !942
// CHECK:STDOUT:   %.loc9_21.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !942
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.4.a), !dbg !942
// CHECK:STDOUT:   ret void, !dbg !942
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !944 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !946
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.1.b), !dbg !946
// CHECK:STDOUT:   %.loc9_21.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !946
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.4.a), !dbg !946
// CHECK:STDOUT:   ret void, !dbg !946
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !948 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.2.temp = alloca { i32, i32 }, align 4, !dbg !951
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_21.2.temp), !dbg !951
// CHECK:STDOUT:   %.loc9_21.3.a = getelementptr inbounds nuw { i32, i32 }, ptr %.loc9_21.2.temp, i32 0, i32 0, !dbg !951
// CHECK:STDOUT:   %.e04.a = getelementptr inbounds nuw { i32, i32 }, ptr %.loc9_21.2.temp, i32 0, i32 0, !dbg !951
// CHECK:STDOUT:   %.loc10_11.2 = load i32, ptr @C.val.408.loc9_21.8, align 4, !dbg !954
// CHECK:STDOUT:   %.loc10_17.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @C.val.408.loc9_21.8, i64 4), align 4, !dbg !955
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_11.2, %.loc10_17.2, !dbg !954
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val.408), !dbg !951
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !956
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !957 {
// CHECK:STDOUT:   ret void, !dbg !962
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !964 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !968
// CHECK:STDOUT:   ret void, !dbg !969
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!934}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !933 = !DIFile(filename: "let_class_value_with_field_default_from_template_value.carbon", directory: "")
// CHECK:STDOUT: !934 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !933, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !935 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !933, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !934)
// CHECK:STDOUT: !938 = !DILocation(line: 14, column: 10, scope: !935)
// CHECK:STDOUT: !939 = !DILocation(line: 14, column: 3, scope: !935)
// CHECK:STDOUT: !940 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !933, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !934, retainedNodes: !943)
// CHECK:STDOUT: !941 = !DILocalVariable(arg: 1, scope: !940, type: !7)
// CHECK:STDOUT: !942 = !DILocation(line: 9, column: 14, scope: !940)
// CHECK:STDOUT: !943 = !{!941}
// CHECK:STDOUT: !944 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !933, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !934, retainedNodes: !947)
// CHECK:STDOUT: !945 = !DILocalVariable(arg: 1, scope: !944, type: !7)
// CHECK:STDOUT: !946 = !DILocation(line: 9, column: 14, scope: !944)
// CHECK:STDOUT: !947 = !{!945}
// CHECK:STDOUT: !948 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !933, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !934)
// CHECK:STDOUT: !951 = !DILocation(line: 9, column: 14, scope: !948)
// CHECK:STDOUT: !954 = !DILocation(line: 10, column: 10, scope: !948)
// CHECK:STDOUT: !955 = !DILocation(line: 10, column: 16, scope: !948)
// CHECK:STDOUT: !956 = !DILocation(line: 10, column: 3, scope: !948)
// CHECK:STDOUT: !957 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !934, retainedNodes: !963)
// CHECK:STDOUT: !958 = !DILocalVariable(arg: 1, scope: !957, type: !6)
// CHECK:STDOUT: !962 = !DILocation(line: 36, column: 1, scope: !957)
// CHECK:STDOUT: !963 = !{!958}
// CHECK:STDOUT: !964 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !934, retainedNodes: !970)
// CHECK:STDOUT: !965 = !DILocalVariable(arg: 1, scope: !964, type: !7)
// CHECK:STDOUT: !968 = !DILocation(line: 38, column: 5, scope: !964)
// CHECK:STDOUT: !969 = !DILocation(line: 36, column: 1, scope: !964)
// CHECK:STDOUT: !970 = !{!965}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_associated_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val.loc17_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !973 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !979
// CHECK:STDOUT:   ret i32 %G.call, !dbg !980
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !982 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !984
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !984
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !984
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !984
// CHECK:STDOUT:   ret void, !dbg !984
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !986 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !988
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !988
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !988
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !988
// CHECK:STDOUT:   ret void, !dbg !988
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x) #0 !dbg !990 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !995
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !995
// CHECK:STDOUT:   %.011.item = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 0, !dbg !996
// CHECK:STDOUT:   %.e46.n = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 1, !dbg !996
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !995
// CHECK:STDOUT:   %.2e1.n = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 1, !dbg !998
// CHECK:STDOUT:   %.95b = load i32, ptr %.2e1.n, align 4, !dbg !998
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %b.var), !dbg !995
// CHECK:STDOUT:   ret i32 %.95b, !dbg !999
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1001 {
// CHECK:STDOUT:   ret void, !dbg !1006
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %t) #0 !dbg !1008 {
// CHECK:STDOUT:   call void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1012
// CHECK:STDOUT:   ret void, !dbg !1013
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!972}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !971 = !DIFile(filename: "var_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !972 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !971, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !973 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !971, line: 21, type: !212, spFlags: DISPFlagDefinition, unit: !972, retainedNodes: !981)
// CHECK:STDOUT: !974 = !DILocalVariable(arg: 1, scope: !973, type: !7)
// CHECK:STDOUT: !979 = !DILocation(line: 22, column: 10, scope: !973)
// CHECK:STDOUT: !980 = !DILocation(line: 22, column: 3, scope: !973)
// CHECK:STDOUT: !981 = !{!974}
// CHECK:STDOUT: !982 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core", scope: null, file: !971, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !972, retainedNodes: !985)
// CHECK:STDOUT: !983 = !DILocalVariable(arg: 1, scope: !982, type: !7)
// CHECK:STDOUT: !984 = !DILocation(line: 17, column: 3, scope: !982)
// CHECK:STDOUT: !985 = !{!983}
// CHECK:STDOUT: !986 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core", scope: null, file: !971, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !972, retainedNodes: !989)
// CHECK:STDOUT: !987 = !DILocalVariable(arg: 1, scope: !986, type: !7)
// CHECK:STDOUT: !988 = !DILocation(line: 17, column: 3, scope: !986)
// CHECK:STDOUT: !989 = !{!987}
// CHECK:STDOUT: !990 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !971, line: 16, type: !212, spFlags: DISPFlagDefinition, unit: !972, retainedNodes: !1000)
// CHECK:STDOUT: !991 = !DILocalVariable(arg: 1, scope: !990, type: !7)
// CHECK:STDOUT: !995 = !DILocation(line: 17, column: 3, scope: !990)
// CHECK:STDOUT: !996 = !DILocation(line: 17, column: 19, scope: !990)
// CHECK:STDOUT: !998 = !DILocation(line: 18, column: 10, scope: !990)
// CHECK:STDOUT: !999 = !DILocation(line: 18, column: 3, scope: !990)
// CHECK:STDOUT: !1000 = !{!991}
// CHECK:STDOUT: !1001 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !972, retainedNodes: !1007)
// CHECK:STDOUT: !1002 = !DILocalVariable(arg: 1, scope: !1001, type: !6)
// CHECK:STDOUT: !1006 = !DILocation(line: 36, column: 1, scope: !1001)
// CHECK:STDOUT: !1007 = !{!1002}
// CHECK:STDOUT: !1008 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a2ad491e30eebf2f", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !972, retainedNodes: !1014)
// CHECK:STDOUT: !1009 = !DILocalVariable(arg: 1, scope: !1008, type: !7)
// CHECK:STDOUT: !1012 = !DILocation(line: 38, column: 5, scope: !1008)
// CHECK:STDOUT: !1013 = !DILocation(line: 36, column: 1, scope: !1008)
// CHECK:STDOUT: !1014 = !{!1009}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_template_associated_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %h) #0 !dbg !1017 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Main.882856c67732e28b(ptr %return, ptr %h, i32 4), !dbg !1023
// CHECK:STDOUT:   ret void, !dbg !1026
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.882856c67732e28b(ptr sret({ i32, i32 }) %return, ptr %x, i32 %y) #0 !dbg !1028 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.38b.item = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !1036
// CHECK:STDOUT:   store i32 %y, ptr %.38b.item, align 4, !dbg !1036
// CHECK:STDOUT:   %.acc.n = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !1036
// CHECK:STDOUT:   store i32 5, ptr %.acc.n, align 4, !dbg !1036
// CHECK:STDOUT:   ret void, !dbg !1037
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1016}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !1015 = !DIFile(filename: "return_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !1016 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1015, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1017 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1015, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !1016, retainedNodes: !1027)
// CHECK:STDOUT: !1018 = !DILocalVariable(arg: 1, scope: !1017, type: !7)
// CHECK:STDOUT: !1023 = !DILocation(line: 21, column: 10, scope: !1017)
// CHECK:STDOUT: !1024 = !{!7, !7, !6}
// CHECK:STDOUT: !1025 = !DISubroutineType(types: !1024)
// CHECK:STDOUT: !1026 = !DILocation(line: 21, column: 3, scope: !1017)
// CHECK:STDOUT: !1027 = !{!1018}
// CHECK:STDOUT: !1028 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1015, line: 16, type: !1025, spFlags: DISPFlagDefinition, unit: !1016, retainedNodes: !1038)
// CHECK:STDOUT: !1029 = !DILocalVariable(arg: 1, scope: !1028, type: !7)
// CHECK:STDOUT: !1030 = !DILocalVariable(arg: 2, scope: !1028, type: !6)
// CHECK:STDOUT: !1036 = !DILocation(line: 17, column: 10, scope: !1028)
// CHECK:STDOUT: !1037 = !DILocation(line: 17, column: 3, scope: !1028)
// CHECK:STDOUT: !1038 = !{!1029, !1030}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_factory_associated_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_factory_associated_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !1041 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Box.Main.882856c67732e28b(ptr %return, i32 4), !dbg !1044
// CHECK:STDOUT:   ret void, !dbg !1045
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.882856c67732e28b(ptr sret({ i32, i32 }) %return, i32 %item) #0 !dbg !1046 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.dad.item = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !1052
// CHECK:STDOUT:   store i32 %item, ptr %.dad.item, align 4, !dbg !1052
// CHECK:STDOUT:   %.d11.n = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !1052
// CHECK:STDOUT:   store i32 5, ptr %.d11.n, align 4, !dbg !1052
// CHECK:STDOUT:   ret void, !dbg !1053
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1040}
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
// CHECK:STDOUT: !1039 = !DIFile(filename: "class_template_factory_associated_field.carbon", directory: "")
// CHECK:STDOUT: !1040 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1039, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1041 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1039, line: 20, type: !30, spFlags: DISPFlagDefinition, unit: !1040)
// CHECK:STDOUT: !1044 = !DILocation(line: 21, column: 10, scope: !1041)
// CHECK:STDOUT: !1045 = !DILocation(line: 21, column: 3, scope: !1041)
// CHECK:STDOUT: !1046 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.882856c67732e28b", scope: null, file: !1039, line: 15, type: !36, spFlags: DISPFlagDefinition, unit: !1040, retainedNodes: !1054)
// CHECK:STDOUT: !1047 = !DILocalVariable(arg: 1, scope: !1046, type: !6)
// CHECK:STDOUT: !1052 = !DILocation(line: 16, column: 12, scope: !1046)
// CHECK:STDOUT: !1053 = !DILocation(line: 16, column: 5, scope: !1046)
// CHECK:STDOUT: !1054 = !{!1047}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_associated_pointer_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_associated_pointer_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h, ptr %p) #0 !dbg !1059 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h, ptr %p), !dbg !1068
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1069
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c7c5f587829da198:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1071 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 1, !dbg !1073
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1073
// CHECK:STDOUT:   %.loc17_3.4.p = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 0, !dbg !1073
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc17_3.4.p), !dbg !1073
// CHECK:STDOUT:   ret void, !dbg !1073
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7e8b2aae0019e436:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1075 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 1, !dbg !1077
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1077
// CHECK:STDOUT:   %.loc17_3.4.p = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 0, !dbg !1077
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc17_3.4.p), !dbg !1077
// CHECK:STDOUT:   ret void, !dbg !1077
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x, ptr %p) #0 !dbg !1079 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca <{ ptr, i32 }>, align 8, !dbg !1086
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !1086
// CHECK:STDOUT:   %.f19.p = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %b.var, i32 0, i32 0, !dbg !1088
// CHECK:STDOUT:   store ptr %p, ptr %.f19.p, align 8, !dbg !1088
// CHECK:STDOUT:   %.1ef.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %b.var, i32 0, i32 1, !dbg !1088
// CHECK:STDOUT:   store i32 5, ptr %.1ef.n, align 4, !dbg !1088
// CHECK:STDOUT:   %.f4f.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %b.var, i32 0, i32 1, !dbg !1090
// CHECK:STDOUT:   %.c16 = load i32, ptr %.f4f.n, align 4, !dbg !1090
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d6d6762635e76811(ptr %b.var), !dbg !1086
// CHECK:STDOUT:   ret i32 %.c16, !dbg !1091
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1093 {
// CHECK:STDOUT:   ret void, !dbg !1098
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %t) #0 !dbg !1100 {
// CHECK:STDOUT:   ret void, !dbg !1105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d6d6762635e76811(ptr %t) #0 !dbg !1107 {
// CHECK:STDOUT:   call void @"_COp.7e8b2aae0019e436:core.SubobjectDestroy.Core"(ptr %t), !dbg !1111
// CHECK:STDOUT:   ret void, !dbg !1112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4f29d15a20894e9b, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1056}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1055 = !DIFile(filename: "class_template_associated_pointer_field.carbon", directory: "")
// CHECK:STDOUT: !1056 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1055, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1057 = !{!6, !7, !7}
// CHECK:STDOUT: !1058 = !DISubroutineType(types: !1057)
// CHECK:STDOUT: !1059 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1055, line: 21, type: !1058, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1070)
// CHECK:STDOUT: !1060 = !DILocalVariable(arg: 1, scope: !1059, type: !7)
// CHECK:STDOUT: !1061 = !DILocalVariable(arg: 2, scope: !1059, type: !7)
// CHECK:STDOUT: !1068 = !DILocation(line: 22, column: 10, scope: !1059)
// CHECK:STDOUT: !1069 = !DILocation(line: 22, column: 3, scope: !1059)
// CHECK:STDOUT: !1070 = !{!1060, !1061}
// CHECK:STDOUT: !1071 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c7c5f587829da198:core.SubobjectDestroy.Core", scope: null, file: !1055, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1074)
// CHECK:STDOUT: !1072 = !DILocalVariable(arg: 1, scope: !1071, type: !7)
// CHECK:STDOUT: !1073 = !DILocation(line: 17, column: 3, scope: !1071)
// CHECK:STDOUT: !1074 = !{!1072}
// CHECK:STDOUT: !1075 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7e8b2aae0019e436:core.SubobjectDestroy.Core", scope: null, file: !1055, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1078)
// CHECK:STDOUT: !1076 = !DILocalVariable(arg: 1, scope: !1075, type: !7)
// CHECK:STDOUT: !1077 = !DILocation(line: 17, column: 3, scope: !1075)
// CHECK:STDOUT: !1078 = !{!1076}
// CHECK:STDOUT: !1079 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1055, line: 16, type: !1058, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1092)
// CHECK:STDOUT: !1080 = !DILocalVariable(arg: 1, scope: !1079, type: !7)
// CHECK:STDOUT: !1081 = !DILocalVariable(arg: 2, scope: !1079, type: !7)
// CHECK:STDOUT: !1086 = !DILocation(line: 17, column: 3, scope: !1079)
// CHECK:STDOUT: !1088 = !DILocation(line: 17, column: 22, scope: !1079)
// CHECK:STDOUT: !1090 = !DILocation(line: 18, column: 10, scope: !1079)
// CHECK:STDOUT: !1091 = !DILocation(line: 18, column: 3, scope: !1079)
// CHECK:STDOUT: !1092 = !{!1080, !1081}
// CHECK:STDOUT: !1093 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1099)
// CHECK:STDOUT: !1094 = !DILocalVariable(arg: 1, scope: !1093, type: !6)
// CHECK:STDOUT: !1098 = !DILocation(line: 36, column: 1, scope: !1093)
// CHECK:STDOUT: !1099 = !{!1094}
// CHECK:STDOUT: !1100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4f29d15a20894e9b", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1106)
// CHECK:STDOUT: !1101 = !DILocalVariable(arg: 1, scope: !1100, type: !7)
// CHECK:STDOUT: !1105 = !DILocation(line: 36, column: 1, scope: !1100)
// CHECK:STDOUT: !1106 = !{!1101}
// CHECK:STDOUT: !1107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d6d6762635e76811", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1056, retainedNodes: !1113)
// CHECK:STDOUT: !1108 = !DILocalVariable(arg: 1, scope: !1107, type: !7)
// CHECK:STDOUT: !1111 = !DILocation(line: 38, column: 5, scope: !1107)
// CHECK:STDOUT: !1112 = !DILocation(line: 36, column: 1, scope: !1107)
// CHECK:STDOUT: !1113 = !{!1108}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_class_template_computed_argument.carbon'
// CHECK:STDOUT: source_filename = "nested_class_template_computed_argument.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val.loc12_3.1 = internal constant { { i32 } } { { i32 } { i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(), !dbg !1119
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1123
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1123
// CHECK:STDOUT:   ret void, !dbg !1123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1125 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1127
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1127
// CHECK:STDOUT:   ret void, !dbg !1127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.261148a79c42f5a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1131
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1131
// CHECK:STDOUT:   ret void, !dbg !1131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1135
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1135
// CHECK:STDOUT:   ret void, !dbg !1135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540() #0 !dbg !1137 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !1140
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !1140
// CHECK:STDOUT:   %.8bf0.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1141
// CHECK:STDOUT:   %.f3b.a = getelementptr inbounds nuw { i32 }, ptr %.8bf0.c, i32 0, i32 0, !dbg !1142
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !1140
// CHECK:STDOUT:   %.099.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1144
// CHECK:STDOUT:   %.4ab.a = getelementptr inbounds nuw { i32 }, ptr %.099.c, i32 0, i32 0, !dbg !1144
// CHECK:STDOUT:   %.341 = load i32, ptr %.4ab.a, align 4, !dbg !1144
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %o.var), !dbg !1140
// CHECK:STDOUT:   ret i32 %.341, !dbg !1145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1146 {
// CHECK:STDOUT:   ret void, !dbg !1151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %t) #0 !dbg !1153 {
// CHECK:STDOUT:   call void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1157
// CHECK:STDOUT:   ret void, !dbg !1158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %t) #0 !dbg !1160 {
// CHECK:STDOUT:   call void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %t), !dbg !1164
// CHECK:STDOUT:   ret void, !dbg !1165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.794a24d0b06c8187, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1115}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1114 = !DIFile(filename: "nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !1115 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1114, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1116 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1114, line: 16, type: !98, spFlags: DISPFlagDefinition, unit: !1115)
// CHECK:STDOUT: !1119 = !DILocation(line: 17, column: 10, scope: !1116)
// CHECK:STDOUT: !1120 = !DILocation(line: 17, column: 3, scope: !1116)
// CHECK:STDOUT: !1121 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core", scope: null, file: !1114, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1124)
// CHECK:STDOUT: !1122 = !DILocalVariable(arg: 1, scope: !1121, type: !7)
// CHECK:STDOUT: !1123 = !DILocation(line: 12, column: 3, scope: !1121)
// CHECK:STDOUT: !1124 = !{!1122}
// CHECK:STDOUT: !1125 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core", scope: null, file: !1114, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1128)
// CHECK:STDOUT: !1126 = !DILocalVariable(arg: 1, scope: !1125, type: !7)
// CHECK:STDOUT: !1127 = !DILocation(line: 12, column: 3, scope: !1125)
// CHECK:STDOUT: !1128 = !{!1126}
// CHECK:STDOUT: !1129 = distinct !DISubprogram(name: "Op", linkageName: "_COp.261148a79c42f5a2:core.SubobjectDestroy.Core", scope: null, file: !1114, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1132)
// CHECK:STDOUT: !1130 = !DILocalVariable(arg: 1, scope: !1129, type: !7)
// CHECK:STDOUT: !1131 = !DILocation(line: 12, column: 3, scope: !1129)
// CHECK:STDOUT: !1132 = !{!1130}
// CHECK:STDOUT: !1133 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core", scope: null, file: !1114, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1136)
// CHECK:STDOUT: !1134 = !DILocalVariable(arg: 1, scope: !1133, type: !7)
// CHECK:STDOUT: !1135 = !DILocation(line: 12, column: 3, scope: !1133)
// CHECK:STDOUT: !1136 = !{!1134}
// CHECK:STDOUT: !1137 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !1114, line: 11, type: !98, spFlags: DISPFlagDefinition, unit: !1115)
// CHECK:STDOUT: !1140 = !DILocation(line: 12, column: 3, scope: !1137)
// CHECK:STDOUT: !1141 = !DILocation(line: 12, column: 21, scope: !1137)
// CHECK:STDOUT: !1142 = !DILocation(line: 12, column: 27, scope: !1137)
// CHECK:STDOUT: !1144 = !DILocation(line: 13, column: 10, scope: !1137)
// CHECK:STDOUT: !1145 = !DILocation(line: 13, column: 3, scope: !1137)
// CHECK:STDOUT: !1146 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1152)
// CHECK:STDOUT: !1147 = !DILocalVariable(arg: 1, scope: !1146, type: !6)
// CHECK:STDOUT: !1151 = !DILocation(line: 36, column: 1, scope: !1146)
// CHECK:STDOUT: !1152 = !{!1147}
// CHECK:STDOUT: !1153 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.794a24d0b06c8187", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1159)
// CHECK:STDOUT: !1154 = !DILocalVariable(arg: 1, scope: !1153, type: !7)
// CHECK:STDOUT: !1157 = !DILocation(line: 38, column: 5, scope: !1153)
// CHECK:STDOUT: !1158 = !DILocation(line: 36, column: 1, scope: !1153)
// CHECK:STDOUT: !1159 = !{!1154}
// CHECK:STDOUT: !1160 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2be7e388e59d57eb", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1115, retainedNodes: !1166)
// CHECK:STDOUT: !1161 = !DILocalVariable(arg: 1, scope: !1160, type: !7)
// CHECK:STDOUT: !1164 = !DILocation(line: 38, column: 5, scope: !1160)
// CHECK:STDOUT: !1165 = !DILocation(line: 36, column: 1, scope: !1160)
// CHECK:STDOUT: !1166 = !{!1161}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_nested_class_template_computed_argument.carbon'
// CHECK:STDOUT: source_filename = "assign_nested_class_template_computed_argument.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val.loc12_3.1 = internal constant { { i32 } } { { i32 } { i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1169 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(i32 6), !dbg !1172
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1174 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1176
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1176
// CHECK:STDOUT:   ret void, !dbg !1176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1178 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1180
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1180
// CHECK:STDOUT:   ret void, !dbg !1180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.261148a79c42f5a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1184
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1184
// CHECK:STDOUT:   ret void, !dbg !1184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1188
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1188
// CHECK:STDOUT:   ret void, !dbg !1188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540(i32 %x) #0 !dbg !1190 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !1195
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !1195
// CHECK:STDOUT:   %.8bf0.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1196
// CHECK:STDOUT:   %.f3b.a = getelementptr inbounds nuw { i32 }, ptr %.8bf0.c, i32 0, i32 0, !dbg !1197
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !1195
// CHECK:STDOUT:   %.099f45.2.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1202
// CHECK:STDOUT:   %.e45.a = getelementptr inbounds nuw { i32 }, ptr %.099f45.2.c, i32 0, i32 0, !dbg !1201
// CHECK:STDOUT:   store i32 %x, ptr %.e45.a, align 4, !dbg !1201
// CHECK:STDOUT:   %.099f45.1.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1203
// CHECK:STDOUT:   %.4ab.a = getelementptr inbounds nuw { i32 }, ptr %.099f45.1.c, i32 0, i32 0, !dbg !1203
// CHECK:STDOUT:   %.341 = load i32, ptr %.4ab.a, align 4, !dbg !1203
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %o.var), !dbg !1195
// CHECK:STDOUT:   ret i32 %.341, !dbg !1204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1206 {
// CHECK:STDOUT:   ret void, !dbg !1211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %t) #0 !dbg !1213 {
// CHECK:STDOUT:   call void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1217
// CHECK:STDOUT:   ret void, !dbg !1218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %t) #0 !dbg !1220 {
// CHECK:STDOUT:   call void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %t), !dbg !1224
// CHECK:STDOUT:   ret void, !dbg !1225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.794a24d0b06c8187, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1168}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !105 = !{!6, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1167 = !DIFile(filename: "assign_nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !1168 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1167, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1169 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1167, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !1168)
// CHECK:STDOUT: !1172 = !DILocation(line: 18, column: 10, scope: !1169)
// CHECK:STDOUT: !1173 = !DILocation(line: 18, column: 3, scope: !1169)
// CHECK:STDOUT: !1174 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core", scope: null, file: !1167, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1177)
// CHECK:STDOUT: !1175 = !DILocalVariable(arg: 1, scope: !1174, type: !7)
// CHECK:STDOUT: !1176 = !DILocation(line: 12, column: 3, scope: !1174)
// CHECK:STDOUT: !1177 = !{!1175}
// CHECK:STDOUT: !1178 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core", scope: null, file: !1167, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1181)
// CHECK:STDOUT: !1179 = !DILocalVariable(arg: 1, scope: !1178, type: !7)
// CHECK:STDOUT: !1180 = !DILocation(line: 12, column: 3, scope: !1178)
// CHECK:STDOUT: !1181 = !{!1179}
// CHECK:STDOUT: !1182 = distinct !DISubprogram(name: "Op", linkageName: "_COp.261148a79c42f5a2:core.SubobjectDestroy.Core", scope: null, file: !1167, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1185)
// CHECK:STDOUT: !1183 = !DILocalVariable(arg: 1, scope: !1182, type: !7)
// CHECK:STDOUT: !1184 = !DILocation(line: 12, column: 3, scope: !1182)
// CHECK:STDOUT: !1185 = !{!1183}
// CHECK:STDOUT: !1186 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core", scope: null, file: !1167, line: 12, type: !100, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1189)
// CHECK:STDOUT: !1187 = !DILocalVariable(arg: 1, scope: !1186, type: !7)
// CHECK:STDOUT: !1188 = !DILocation(line: 12, column: 3, scope: !1186)
// CHECK:STDOUT: !1189 = !{!1187}
// CHECK:STDOUT: !1190 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !1167, line: 11, type: !106, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1205)
// CHECK:STDOUT: !1191 = !DILocalVariable(arg: 1, scope: !1190, type: !6)
// CHECK:STDOUT: !1195 = !DILocation(line: 12, column: 3, scope: !1190)
// CHECK:STDOUT: !1196 = !DILocation(line: 12, column: 21, scope: !1190)
// CHECK:STDOUT: !1197 = !DILocation(line: 12, column: 27, scope: !1190)
// CHECK:STDOUT: !1201 = !DILocation(line: 13, column: 13, scope: !1190)
// CHECK:STDOUT: !1202 = !DILocation(line: 13, column: 7, scope: !1190)
// CHECK:STDOUT: !1203 = !DILocation(line: 14, column: 10, scope: !1190)
// CHECK:STDOUT: !1204 = !DILocation(line: 14, column: 3, scope: !1190)
// CHECK:STDOUT: !1205 = !{!1191}
// CHECK:STDOUT: !1206 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1212)
// CHECK:STDOUT: !1207 = !DILocalVariable(arg: 1, scope: !1206, type: !6)
// CHECK:STDOUT: !1211 = !DILocation(line: 36, column: 1, scope: !1206)
// CHECK:STDOUT: !1212 = !{!1207}
// CHECK:STDOUT: !1213 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.794a24d0b06c8187", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1219)
// CHECK:STDOUT: !1214 = !DILocalVariable(arg: 1, scope: !1213, type: !7)
// CHECK:STDOUT: !1217 = !DILocation(line: 38, column: 5, scope: !1213)
// CHECK:STDOUT: !1218 = !DILocation(line: 36, column: 1, scope: !1213)
// CHECK:STDOUT: !1219 = !{!1214}
// CHECK:STDOUT: !1220 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2be7e388e59d57eb", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1168, retainedNodes: !1226)
// CHECK:STDOUT: !1221 = !DILocalVariable(arg: 1, scope: !1220, type: !7)
// CHECK:STDOUT: !1224 = !DILocation(line: 38, column: 5, scope: !1220)
// CHECK:STDOUT: !1225 = !DILocation(line: 36, column: 1, scope: !1220)
// CHECK:STDOUT: !1226 = !{!1221}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_field_of_class_of_associated_pointer.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_field_of_class_of_associated_pointer.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc21_3.1 = internal constant { { i32 }, i32 } { { i32 } { i32 1 }, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1229 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1235
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1240
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1240
// CHECK:STDOUT:   ret void, !dbg !1240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.423e9609729764a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1242 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1244
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1244
// CHECK:STDOUT:   ret void, !dbg !1244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c353d39d13a3b1dc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1248
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1248
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1248
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba268610cde9a2fd(ptr %.loc21_3.4.c), !dbg !1248
// CHECK:STDOUT:   ret void, !dbg !1248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1250 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1252
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1252
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1252
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba268610cde9a2fd(ptr %.loc21_3.4.c), !dbg !1252
// CHECK:STDOUT:   ret void, !dbg !1252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %t) #0 !dbg !1254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !1259
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !1259
// CHECK:STDOUT:   %.be5.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1260
// CHECK:STDOUT:   %.e54.x = getelementptr inbounds nuw { i32 }, ptr %.be5.c, i32 0, i32 0, !dbg !1261
// CHECK:STDOUT:   %.ef0.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1260
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !1259
// CHECK:STDOUT:   %.d10.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1263
// CHECK:STDOUT:   %.c09.x = getelementptr inbounds nuw { i32 }, ptr %.d10.c, i32 0, i32 0, !dbg !1263
// CHECK:STDOUT:   %.72b.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1264
// CHECK:STDOUT:   %.bbe = load i32, ptr %.c09.x, align 4, !dbg !1263
// CHECK:STDOUT:   %.624 = load i32, ptr %.72b.k, align 4, !dbg !1264
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.bbe, %.624, !dbg !1263
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %d.var), !dbg !1259
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1267 {
// CHECK:STDOUT:   ret void, !dbg !1272
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ba268610cde9a2fd(ptr %t) #0 !dbg !1274 {
// CHECK:STDOUT:   call void @"_COp.423e9609729764a2:core.SubobjectDestroy.Core"(ptr %t), !dbg !1278
// CHECK:STDOUT:   ret void, !dbg !1279
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %t) #0 !dbg !1281 {
// CHECK:STDOUT:   call void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !1285
// CHECK:STDOUT:   ret void, !dbg !1286
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ba268610cde9a2fd, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1228}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !1227 = !DIFile(filename: "var_class_template_field_of_class_of_associated_pointer.carbon", directory: "")
// CHECK:STDOUT: !1228 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1227, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1229 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1227, line: 25, type: !212, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1237)
// CHECK:STDOUT: !1230 = !DILocalVariable(arg: 1, scope: !1229, type: !7)
// CHECK:STDOUT: !1235 = !DILocation(line: 26, column: 10, scope: !1229)
// CHECK:STDOUT: !1236 = !DILocation(line: 26, column: 3, scope: !1229)
// CHECK:STDOUT: !1237 = !{!1230}
// CHECK:STDOUT: !1238 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !1227, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1241)
// CHECK:STDOUT: !1239 = !DILocalVariable(arg: 1, scope: !1238, type: !7)
// CHECK:STDOUT: !1240 = !DILocation(line: 21, column: 3, scope: !1238)
// CHECK:STDOUT: !1241 = !{!1239}
// CHECK:STDOUT: !1242 = distinct !DISubprogram(name: "Op", linkageName: "_COp.423e9609729764a2:core.SubobjectDestroy.Core", scope: null, file: !1227, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1245)
// CHECK:STDOUT: !1243 = !DILocalVariable(arg: 1, scope: !1242, type: !7)
// CHECK:STDOUT: !1244 = !DILocation(line: 21, column: 3, scope: !1242)
// CHECK:STDOUT: !1245 = !{!1243}
// CHECK:STDOUT: !1246 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c353d39d13a3b1dc:core.SubobjectDestroy.Core", scope: null, file: !1227, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1249)
// CHECK:STDOUT: !1247 = !DILocalVariable(arg: 1, scope: !1246, type: !7)
// CHECK:STDOUT: !1248 = !DILocation(line: 21, column: 3, scope: !1246)
// CHECK:STDOUT: !1249 = !{!1247}
// CHECK:STDOUT: !1250 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core", scope: null, file: !1227, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1253)
// CHECK:STDOUT: !1251 = !DILocalVariable(arg: 1, scope: !1250, type: !7)
// CHECK:STDOUT: !1252 = !DILocation(line: 21, column: 3, scope: !1250)
// CHECK:STDOUT: !1253 = !{!1251}
// CHECK:STDOUT: !1254 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1227, line: 20, type: !212, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1266)
// CHECK:STDOUT: !1255 = !DILocalVariable(arg: 1, scope: !1254, type: !7)
// CHECK:STDOUT: !1259 = !DILocation(line: 21, column: 3, scope: !1254)
// CHECK:STDOUT: !1260 = !DILocation(line: 21, column: 17, scope: !1254)
// CHECK:STDOUT: !1261 = !DILocation(line: 21, column: 23, scope: !1254)
// CHECK:STDOUT: !1263 = !DILocation(line: 22, column: 10, scope: !1254)
// CHECK:STDOUT: !1264 = !DILocation(line: 22, column: 18, scope: !1254)
// CHECK:STDOUT: !1265 = !DILocation(line: 22, column: 3, scope: !1254)
// CHECK:STDOUT: !1266 = !{!1255}
// CHECK:STDOUT: !1267 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1273)
// CHECK:STDOUT: !1268 = !DILocalVariable(arg: 1, scope: !1267, type: !6)
// CHECK:STDOUT: !1272 = !DILocation(line: 36, column: 1, scope: !1267)
// CHECK:STDOUT: !1273 = !{!1268}
// CHECK:STDOUT: !1274 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ba268610cde9a2fd", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1280)
// CHECK:STDOUT: !1275 = !DILocalVariable(arg: 1, scope: !1274, type: !7)
// CHECK:STDOUT: !1278 = !DILocation(line: 38, column: 5, scope: !1274)
// CHECK:STDOUT: !1279 = !DILocation(line: 36, column: 1, scope: !1274)
// CHECK:STDOUT: !1280 = !{!1275}
// CHECK:STDOUT: !1281 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8c0947e82998c44a", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1228, retainedNodes: !1287)
// CHECK:STDOUT: !1282 = !DILocalVariable(arg: 1, scope: !1281, type: !7)
// CHECK:STDOUT: !1285 = !DILocation(line: 38, column: 5, scope: !1281)
// CHECK:STDOUT: !1286 = !DILocation(line: 36, column: 1, scope: !1281)
// CHECK:STDOUT: !1287 = !{!1282}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_field_of_class_of_associated_struct.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_field_of_class_of_associated_struct.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc21_3.1 = internal constant { { i32 }, i32 } { { i32 } { i32 1 }, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1290 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1296
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1297
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1299 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1301
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1301
// CHECK:STDOUT:   ret void, !dbg !1301
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.401fa91c9e5495e9:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1303 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1305
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1305
// CHECK:STDOUT:   ret void, !dbg !1305
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.70b6dcf4b154e641:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1307 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1309
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1309
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1309
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fcfdf97741f8eaf7(ptr %.loc21_3.4.c), !dbg !1309
// CHECK:STDOUT:   ret void, !dbg !1309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1313
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fcfdf97741f8eaf7(ptr %.loc21_3.4.c), !dbg !1313
// CHECK:STDOUT:   ret void, !dbg !1313
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %t) #0 !dbg !1315 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !1320
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !1320
// CHECK:STDOUT:   %.889.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1321
// CHECK:STDOUT:   %.907.x = getelementptr inbounds nuw { i32 }, ptr %.889.c, i32 0, i32 0, !dbg !1322
// CHECK:STDOUT:   %.ef0.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1321
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !1320
// CHECK:STDOUT:   %.44d.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1324
// CHECK:STDOUT:   %.bcb.x = getelementptr inbounds nuw { i32 }, ptr %.44d.c, i32 0, i32 0, !dbg !1324
// CHECK:STDOUT:   %.72b.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1325
// CHECK:STDOUT:   %.bc9 = load i32, ptr %.bcb.x, align 4, !dbg !1324
// CHECK:STDOUT:   %.624 = load i32, ptr %.72b.k, align 4, !dbg !1325
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.bc9, %.624, !dbg !1324
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %d.var), !dbg !1320
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1326
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1328 {
// CHECK:STDOUT:   ret void, !dbg !1333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fcfdf97741f8eaf7(ptr %t) #0 !dbg !1335 {
// CHECK:STDOUT:   call void @"_COp.401fa91c9e5495e9:core.SubobjectDestroy.Core"(ptr %t), !dbg !1339
// CHECK:STDOUT:   ret void, !dbg !1340
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %t) #0 !dbg !1342 {
// CHECK:STDOUT:   call void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !1346
// CHECK:STDOUT:   ret void, !dbg !1347
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.fcfdf97741f8eaf7, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1289}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !1288 = !DIFile(filename: "var_class_template_field_of_class_of_associated_struct.carbon", directory: "")
// CHECK:STDOUT: !1289 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1288, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1290 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1288, line: 25, type: !212, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1298)
// CHECK:STDOUT: !1291 = !DILocalVariable(arg: 1, scope: !1290, type: !7)
// CHECK:STDOUT: !1296 = !DILocation(line: 26, column: 10, scope: !1290)
// CHECK:STDOUT: !1297 = !DILocation(line: 26, column: 3, scope: !1290)
// CHECK:STDOUT: !1298 = !{!1291}
// CHECK:STDOUT: !1299 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !1288, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1302)
// CHECK:STDOUT: !1300 = !DILocalVariable(arg: 1, scope: !1299, type: !7)
// CHECK:STDOUT: !1301 = !DILocation(line: 21, column: 3, scope: !1299)
// CHECK:STDOUT: !1302 = !{!1300}
// CHECK:STDOUT: !1303 = distinct !DISubprogram(name: "Op", linkageName: "_COp.401fa91c9e5495e9:core.SubobjectDestroy.Core", scope: null, file: !1288, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1306)
// CHECK:STDOUT: !1304 = !DILocalVariable(arg: 1, scope: !1303, type: !7)
// CHECK:STDOUT: !1305 = !DILocation(line: 21, column: 3, scope: !1303)
// CHECK:STDOUT: !1306 = !{!1304}
// CHECK:STDOUT: !1307 = distinct !DISubprogram(name: "Op", linkageName: "_COp.70b6dcf4b154e641:core.SubobjectDestroy.Core", scope: null, file: !1288, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1310)
// CHECK:STDOUT: !1308 = !DILocalVariable(arg: 1, scope: !1307, type: !7)
// CHECK:STDOUT: !1309 = !DILocation(line: 21, column: 3, scope: !1307)
// CHECK:STDOUT: !1310 = !{!1308}
// CHECK:STDOUT: !1311 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core", scope: null, file: !1288, line: 21, type: !100, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1314)
// CHECK:STDOUT: !1312 = !DILocalVariable(arg: 1, scope: !1311, type: !7)
// CHECK:STDOUT: !1313 = !DILocation(line: 21, column: 3, scope: !1311)
// CHECK:STDOUT: !1314 = !{!1312}
// CHECK:STDOUT: !1315 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1288, line: 20, type: !212, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1327)
// CHECK:STDOUT: !1316 = !DILocalVariable(arg: 1, scope: !1315, type: !7)
// CHECK:STDOUT: !1320 = !DILocation(line: 21, column: 3, scope: !1315)
// CHECK:STDOUT: !1321 = !DILocation(line: 21, column: 17, scope: !1315)
// CHECK:STDOUT: !1322 = !DILocation(line: 21, column: 23, scope: !1315)
// CHECK:STDOUT: !1324 = !DILocation(line: 22, column: 10, scope: !1315)
// CHECK:STDOUT: !1325 = !DILocation(line: 22, column: 18, scope: !1315)
// CHECK:STDOUT: !1326 = !DILocation(line: 22, column: 3, scope: !1315)
// CHECK:STDOUT: !1327 = !{!1316}
// CHECK:STDOUT: !1328 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1334)
// CHECK:STDOUT: !1329 = !DILocalVariable(arg: 1, scope: !1328, type: !6)
// CHECK:STDOUT: !1333 = !DILocation(line: 36, column: 1, scope: !1328)
// CHECK:STDOUT: !1334 = !{!1329}
// CHECK:STDOUT: !1335 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fcfdf97741f8eaf7", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1341)
// CHECK:STDOUT: !1336 = !DILocalVariable(arg: 1, scope: !1335, type: !7)
// CHECK:STDOUT: !1339 = !DILocation(line: 38, column: 5, scope: !1335)
// CHECK:STDOUT: !1340 = !DILocation(line: 36, column: 1, scope: !1335)
// CHECK:STDOUT: !1341 = !{!1336}
// CHECK:STDOUT: !1342 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8c0947e82998c44a", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1289, retainedNodes: !1348)
// CHECK:STDOUT: !1343 = !DILocalVariable(arg: 1, scope: !1342, type: !7)
// CHECK:STDOUT: !1346 = !DILocation(line: 38, column: 5, scope: !1342)
// CHECK:STDOUT: !1347 = !DILocation(line: 36, column: 1, scope: !1342)
// CHECK:STDOUT: !1348 = !{!1343}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_literal_with_associated_field_default.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_literal_with_associated_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val.loc17_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1351 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1357
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1358
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1360 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1362
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1362
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1362
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !1362
// CHECK:STDOUT:   ret void, !dbg !1362
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1364 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1366
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1366
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1366
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !1366
// CHECK:STDOUT:   ret void, !dbg !1366
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x) #0 !dbg !1368 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !1373
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !1373
// CHECK:STDOUT:   %.011.item = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 0, !dbg !1374
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !1373
// CHECK:STDOUT:   %.2e1.n = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 1, !dbg !1376
// CHECK:STDOUT:   %.e83 = load i32, ptr %.2e1.n, align 4, !dbg !1376
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %b.var), !dbg !1373
// CHECK:STDOUT:   ret i32 %.e83, !dbg !1377
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1379 {
// CHECK:STDOUT:   ret void, !dbg !1384
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %t) #0 !dbg !1386 {
// CHECK:STDOUT:   call void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1390
// CHECK:STDOUT:   ret void, !dbg !1391
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1350}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !1349 = !DIFile(filename: "var_class_template_literal_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !1350 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1349, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1351 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1349, line: 21, type: !212, spFlags: DISPFlagDefinition, unit: !1350, retainedNodes: !1359)
// CHECK:STDOUT: !1352 = !DILocalVariable(arg: 1, scope: !1351, type: !7)
// CHECK:STDOUT: !1357 = !DILocation(line: 22, column: 10, scope: !1351)
// CHECK:STDOUT: !1358 = !DILocation(line: 22, column: 3, scope: !1351)
// CHECK:STDOUT: !1359 = !{!1352}
// CHECK:STDOUT: !1360 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core", scope: null, file: !1349, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !1350, retainedNodes: !1363)
// CHECK:STDOUT: !1361 = !DILocalVariable(arg: 1, scope: !1360, type: !7)
// CHECK:STDOUT: !1362 = !DILocation(line: 17, column: 3, scope: !1360)
// CHECK:STDOUT: !1363 = !{!1361}
// CHECK:STDOUT: !1364 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core", scope: null, file: !1349, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !1350, retainedNodes: !1367)
// CHECK:STDOUT: !1365 = !DILocalVariable(arg: 1, scope: !1364, type: !7)
// CHECK:STDOUT: !1366 = !DILocation(line: 17, column: 3, scope: !1364)
// CHECK:STDOUT: !1367 = !{!1365}
// CHECK:STDOUT: !1368 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1349, line: 16, type: !212, spFlags: DISPFlagDefinition, unit: !1350, retainedNodes: !1378)
// CHECK:STDOUT: !1369 = !DILocalVariable(arg: 1, scope: !1368, type: !7)
// CHECK:STDOUT: !1373 = !DILocation(line: 17, column: 3, scope: !1368)
// CHECK:STDOUT: !1374 = !DILocation(line: 17, column: 19, scope: !1368)
// CHECK:STDOUT: !1376 = !DILocation(line: 18, column: 10, scope: !1368)
// CHECK:STDOUT: !1377 = !DILocation(line: 18, column: 3, scope: !1368)
// CHECK:STDOUT: !1378 = !{!1369}
// CHECK:STDOUT: !1379 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1350, retainedNodes: !1385)
// CHECK:STDOUT: !1380 = !DILocalVariable(arg: 1, scope: !1379, type: !6)
// CHECK:STDOUT: !1384 = !DILocation(line: 36, column: 1, scope: !1379)
// CHECK:STDOUT: !1385 = !{!1380}
// CHECK:STDOUT: !1386 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a2ad491e30eebf2f", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1350, retainedNodes: !1392)
// CHECK:STDOUT: !1387 = !DILocalVariable(arg: 1, scope: !1386, type: !7)
// CHECK:STDOUT: !1390 = !DILocation(line: 38, column: 5, scope: !1386)
// CHECK:STDOUT: !1391 = !DILocation(line: 36, column: 1, scope: !1386)
// CHECK:STDOUT: !1392 = !{!1387}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_associated_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_associated_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @Box.val.loc17_29.2 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1395 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1401
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1402
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1404 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_29.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1406
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_29.1.n), !dbg !1406
// CHECK:STDOUT:   %.loc17_29.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1406
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_29.4.item), !dbg !1406
// CHECK:STDOUT:   ret void, !dbg !1406
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1408 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_29.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1410
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_29.1.n), !dbg !1410
// CHECK:STDOUT:   %.loc17_29.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1410
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_29.4.item), !dbg !1410
// CHECK:STDOUT:   ret void, !dbg !1410
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x) #0 !dbg !1412 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.75b.temp = alloca { i32, i32 }, align 4, !dbg !1417
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.75b.temp), !dbg !1417
// CHECK:STDOUT:   %.871.item = getelementptr inbounds nuw { i32, i32 }, ptr %.75b.temp, i32 0, i32 0, !dbg !1417
// CHECK:STDOUT:   %.203 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.loc17_29.2, i64 4), align 4, !dbg !1420
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr @Box.val), !dbg !1417
// CHECK:STDOUT:   ret i32 %.203, !dbg !1421
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1423 {
// CHECK:STDOUT:   ret void, !dbg !1428
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %t) #0 !dbg !1430 {
// CHECK:STDOUT:   call void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1434
// CHECK:STDOUT:   ret void, !dbg !1435
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1394}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!6, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !1393 = !DIFile(filename: "let_class_template_value_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !1394 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1393, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1395 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1393, line: 21, type: !212, spFlags: DISPFlagDefinition, unit: !1394, retainedNodes: !1403)
// CHECK:STDOUT: !1396 = !DILocalVariable(arg: 1, scope: !1395, type: !7)
// CHECK:STDOUT: !1401 = !DILocation(line: 22, column: 10, scope: !1395)
// CHECK:STDOUT: !1402 = !DILocation(line: 22, column: 3, scope: !1395)
// CHECK:STDOUT: !1403 = !{!1396}
// CHECK:STDOUT: !1404 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core", scope: null, file: !1393, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !1394, retainedNodes: !1407)
// CHECK:STDOUT: !1405 = !DILocalVariable(arg: 1, scope: !1404, type: !7)
// CHECK:STDOUT: !1406 = !DILocation(line: 17, column: 19, scope: !1404)
// CHECK:STDOUT: !1407 = !{!1405}
// CHECK:STDOUT: !1408 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core", scope: null, file: !1393, line: 17, type: !100, spFlags: DISPFlagDefinition, unit: !1394, retainedNodes: !1411)
// CHECK:STDOUT: !1409 = !DILocalVariable(arg: 1, scope: !1408, type: !7)
// CHECK:STDOUT: !1410 = !DILocation(line: 17, column: 19, scope: !1408)
// CHECK:STDOUT: !1411 = !{!1409}
// CHECK:STDOUT: !1412 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1393, line: 16, type: !212, spFlags: DISPFlagDefinition, unit: !1394, retainedNodes: !1422)
// CHECK:STDOUT: !1413 = !DILocalVariable(arg: 1, scope: !1412, type: !7)
// CHECK:STDOUT: !1417 = !DILocation(line: 17, column: 19, scope: !1412)
// CHECK:STDOUT: !1420 = !DILocation(line: 18, column: 10, scope: !1412)
// CHECK:STDOUT: !1421 = !DILocation(line: 18, column: 3, scope: !1412)
// CHECK:STDOUT: !1422 = !{!1413}
// CHECK:STDOUT: !1423 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1394, retainedNodes: !1429)
// CHECK:STDOUT: !1424 = !DILocalVariable(arg: 1, scope: !1423, type: !6)
// CHECK:STDOUT: !1428 = !DILocation(line: 36, column: 1, scope: !1423)
// CHECK:STDOUT: !1429 = !{!1424}
// CHECK:STDOUT: !1430 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a2ad491e30eebf2f", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1394, retainedNodes: !1436)
// CHECK:STDOUT: !1431 = !DILocalVariable(arg: 1, scope: !1430, type: !7)
// CHECK:STDOUT: !1434 = !DILocation(line: 38, column: 5, scope: !1430)
// CHECK:STDOUT: !1435 = !DILocation(line: 36, column: 1, scope: !1430)
// CHECK:STDOUT: !1436 = !{!1431}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_literal_with_produced_field_default.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_literal_with_produced_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc9_3.1 = internal constant { i32, i32 } { i32 4, i32 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1439 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !1442
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1443
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1444 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1446
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.k), !dbg !1446
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1446
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !1446
// CHECK:STDOUT:   ret void, !dbg !1446
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.148989919c5cf6af:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1448 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1450
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.k), !dbg !1450
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1450
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !1450
// CHECK:STDOUT:   ret void, !dbg !1450
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !1452 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { i32, i32 }, align 4, !dbg !1455
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !1455
// CHECK:STDOUT:   %.c0e.a = getelementptr inbounds nuw { i32, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1456
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc9_3.1, i64 8, i1 false), !dbg !1455
// CHECK:STDOUT:   %.2cd.a = getelementptr inbounds nuw { i32, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1458
// CHECK:STDOUT:   %.7ab.k = getelementptr inbounds nuw { i32, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1459
// CHECK:STDOUT:   %.1e4 = load i32, ptr %.2cd.a, align 4, !dbg !1458
// CHECK:STDOUT:   %.bc3 = load i32, ptr %.7ab.k, align 4, !dbg !1459
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.055 = add i32 %.1e4, %.bc3, !dbg !1458
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.35956cb915572b52(ptr %d.var), !dbg !1455
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.055, !dbg !1460
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1461 {
// CHECK:STDOUT:   ret void, !dbg !1466
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.35956cb915572b52(ptr %t) #0 !dbg !1468 {
// CHECK:STDOUT:   call void @"_COp.148989919c5cf6af:core.SubobjectDestroy.Core"(ptr %t), !dbg !1472
// CHECK:STDOUT:   ret void, !dbg !1473
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1438}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1437 = !DIFile(filename: "var_class_template_literal_with_produced_field_default.carbon", directory: "")
// CHECK:STDOUT: !1438 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1437, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1439 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1437, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1438)
// CHECK:STDOUT: !1442 = !DILocation(line: 14, column: 10, scope: !1439)
// CHECK:STDOUT: !1443 = !DILocation(line: 14, column: 3, scope: !1439)
// CHECK:STDOUT: !1444 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core", scope: null, file: !1437, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !1438, retainedNodes: !1447)
// CHECK:STDOUT: !1445 = !DILocalVariable(arg: 1, scope: !1444, type: !7)
// CHECK:STDOUT: !1446 = !DILocation(line: 9, column: 3, scope: !1444)
// CHECK:STDOUT: !1447 = !{!1445}
// CHECK:STDOUT: !1448 = distinct !DISubprogram(name: "Op", linkageName: "_COp.148989919c5cf6af:core.SubobjectDestroy.Core", scope: null, file: !1437, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !1438, retainedNodes: !1451)
// CHECK:STDOUT: !1449 = !DILocalVariable(arg: 1, scope: !1448, type: !7)
// CHECK:STDOUT: !1450 = !DILocation(line: 9, column: 3, scope: !1448)
// CHECK:STDOUT: !1451 = !{!1449}
// CHECK:STDOUT: !1452 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !1437, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1438)
// CHECK:STDOUT: !1455 = !DILocation(line: 9, column: 3, scope: !1452)
// CHECK:STDOUT: !1456 = !DILocation(line: 9, column: 17, scope: !1452)
// CHECK:STDOUT: !1458 = !DILocation(line: 10, column: 10, scope: !1452)
// CHECK:STDOUT: !1459 = !DILocation(line: 10, column: 16, scope: !1452)
// CHECK:STDOUT: !1460 = !DILocation(line: 10, column: 3, scope: !1452)
// CHECK:STDOUT: !1461 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1438, retainedNodes: !1467)
// CHECK:STDOUT: !1462 = !DILocalVariable(arg: 1, scope: !1461, type: !6)
// CHECK:STDOUT: !1466 = !DILocation(line: 36, column: 1, scope: !1461)
// CHECK:STDOUT: !1467 = !{!1462}
// CHECK:STDOUT: !1468 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.35956cb915572b52", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1438, retainedNodes: !1474)
// CHECK:STDOUT: !1469 = !DILocalVariable(arg: 1, scope: !1468, type: !7)
// CHECK:STDOUT: !1472 = !DILocation(line: 38, column: 5, scope: !1468)
// CHECK:STDOUT: !1473 = !DILocation(line: 36, column: 1, scope: !1468)
// CHECK:STDOUT: !1474 = !{!1469}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_type_parameter_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_type_parameter_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val = internal constant { i32, i32 } { i32 4, i32 7 }
// CHECK:STDOUT: @D.val.loc9_24.2 = internal constant { i32, i32 } { i32 4, i32 7 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1477 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.55456748a8a2eb70(), !dbg !1480
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1481
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1482 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_24.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1484
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.1.k), !dbg !1484
// CHECK:STDOUT:   %.loc9_24.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1484
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.4.a), !dbg !1484
// CHECK:STDOUT:   ret void, !dbg !1484
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6465e936d9accb71:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1486 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_24.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1488
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.1.k), !dbg !1488
// CHECK:STDOUT:   %.loc9_24.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1488
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.4.a), !dbg !1488
// CHECK:STDOUT:   ret void, !dbg !1488
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.55456748a8a2eb70() #0 !dbg !1490 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.685.temp = alloca { i32, i32 }, align 4, !dbg !1493
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.685.temp), !dbg !1493
// CHECK:STDOUT:   %.803.a = getelementptr inbounds nuw { i32, i32 }, ptr %.685.temp, i32 0, i32 0, !dbg !1493
// CHECK:STDOUT:   %.047 = load i32, ptr @D.val.loc9_24.2, align 4, !dbg !1496
// CHECK:STDOUT:   %.38b = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.loc9_24.2, i64 4), align 4, !dbg !1497
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.047, %.38b, !dbg !1496
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.411ddc01fd4d42c7(ptr @D.val), !dbg !1493
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1498
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1499 {
// CHECK:STDOUT:   ret void, !dbg !1504
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.411ddc01fd4d42c7(ptr %t) #0 !dbg !1506 {
// CHECK:STDOUT:   call void @"_COp.6465e936d9accb71:core.SubobjectDestroy.Core"(ptr %t), !dbg !1510
// CHECK:STDOUT:   ret void, !dbg !1511
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1476}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1475 = !DIFile(filename: "let_class_template_value_with_type_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !1476 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1475, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1477 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1475, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1476)
// CHECK:STDOUT: !1480 = !DILocation(line: 14, column: 10, scope: !1477)
// CHECK:STDOUT: !1481 = !DILocation(line: 14, column: 3, scope: !1477)
// CHECK:STDOUT: !1482 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core", scope: null, file: !1475, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !1476, retainedNodes: !1485)
// CHECK:STDOUT: !1483 = !DILocalVariable(arg: 1, scope: !1482, type: !7)
// CHECK:STDOUT: !1484 = !DILocation(line: 9, column: 17, scope: !1482)
// CHECK:STDOUT: !1485 = !{!1483}
// CHECK:STDOUT: !1486 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6465e936d9accb71:core.SubobjectDestroy.Core", scope: null, file: !1475, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !1476, retainedNodes: !1489)
// CHECK:STDOUT: !1487 = !DILocalVariable(arg: 1, scope: !1486, type: !7)
// CHECK:STDOUT: !1488 = !DILocation(line: 9, column: 17, scope: !1486)
// CHECK:STDOUT: !1489 = !{!1487}
// CHECK:STDOUT: !1490 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.55456748a8a2eb70", scope: null, file: !1475, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1476)
// CHECK:STDOUT: !1493 = !DILocation(line: 9, column: 17, scope: !1490)
// CHECK:STDOUT: !1496 = !DILocation(line: 10, column: 10, scope: !1490)
// CHECK:STDOUT: !1497 = !DILocation(line: 10, column: 16, scope: !1490)
// CHECK:STDOUT: !1498 = !DILocation(line: 10, column: 3, scope: !1490)
// CHECK:STDOUT: !1499 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1476, retainedNodes: !1505)
// CHECK:STDOUT: !1500 = !DILocalVariable(arg: 1, scope: !1499, type: !6)
// CHECK:STDOUT: !1504 = !DILocation(line: 36, column: 1, scope: !1499)
// CHECK:STDOUT: !1505 = !{!1500}
// CHECK:STDOUT: !1506 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.411ddc01fd4d42c7", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1476, retainedNodes: !1512)
// CHECK:STDOUT: !1507 = !DILocalVariable(arg: 1, scope: !1506, type: !7)
// CHECK:STDOUT: !1510 = !DILocation(line: 38, column: 5, scope: !1506)
// CHECK:STDOUT: !1511 = !DILocation(line: 36, column: 1, scope: !1506)
// CHECK:STDOUT: !1512 = !{!1507}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_of_nested_literal_with_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_of_nested_literal_with_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val = internal constant { { i32, i32 } } { { i32, i32 } { i32 3, i32 2 } }
// CHECK:STDOUT: @Outer.val.loc13_36.2 = internal constant { { i32, i32 } } { { i32, i32 } { i32 3, i32 2 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1515 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !1518
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1519
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1520 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_36.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1522
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_36.1.b), !dbg !1522
// CHECK:STDOUT:   %.loc13_36.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1522
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_36.4.a), !dbg !1522
// CHECK:STDOUT:   ret void, !dbg !1522
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.376a630dad2218a1:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1524 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_36.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1526
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_36.1.b), !dbg !1526
// CHECK:STDOUT:   %.loc13_36.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1526
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_36.4.a), !dbg !1526
// CHECK:STDOUT:   ret void, !dbg !1526
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5f17d84b2cf6a894:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1528 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_36.1.inner = getelementptr inbounds nuw { { i32, i32 } }, ptr %self, i32 0, i32 0, !dbg !1530
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0c60e988aac39af0(ptr %.loc13_36.1.inner), !dbg !1530
// CHECK:STDOUT:   ret void, !dbg !1530
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e396a6d79af5a9e1:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1532 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_36.1.inner = getelementptr inbounds nuw { { i32, i32 } }, ptr %self, i32 0, i32 0, !dbg !1534
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0c60e988aac39af0(ptr %.loc13_36.1.inner), !dbg !1534
// CHECK:STDOUT:   ret void, !dbg !1534
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !1536 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.e60.temp = alloca { { i32, i32 } }, align 4, !dbg !1539
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.e60.temp), !dbg !1539
// CHECK:STDOUT:   %.694.inner = getelementptr inbounds nuw { { i32, i32 } }, ptr %.e60.temp, i32 0, i32 0, !dbg !1539
// CHECK:STDOUT:   %.ff0.a = getelementptr inbounds nuw { i32, i32 }, ptr %.694.inner, i32 0, i32 0, !dbg !1540
// CHECK:STDOUT:   %.loc14_17.2 = load i32, ptr @Outer.val.loc13_36.2, align 4, !dbg !1543
// CHECK:STDOUT:   %.loc14_29.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Outer.val.loc13_36.2, i64 4), align 4, !dbg !1544
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc14_17.2, %.loc14_29.2, !dbg !1543
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d65f4fd31ab6d77e(ptr @Outer.val), !dbg !1539
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1545
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1546 {
// CHECK:STDOUT:   ret void, !dbg !1551
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0c60e988aac39af0(ptr %t) #0 !dbg !1553 {
// CHECK:STDOUT:   call void @"_COp.376a630dad2218a1:core.SubobjectDestroy.Core"(ptr %t), !dbg !1557
// CHECK:STDOUT:   ret void, !dbg !1558
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d65f4fd31ab6d77e(ptr %t) #0 !dbg !1560 {
// CHECK:STDOUT:   call void @"_COp.e396a6d79af5a9e1:core.SubobjectDestroy.Core"(ptr %t), !dbg !1564
// CHECK:STDOUT:   ret void, !dbg !1565
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.0c60e988aac39af0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1514}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1513 = !DIFile(filename: "let_class_value_of_nested_literal_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !1514 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1513, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1515 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1513, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !1514)
// CHECK:STDOUT: !1518 = !DILocation(line: 18, column: 10, scope: !1515)
// CHECK:STDOUT: !1519 = !DILocation(line: 18, column: 3, scope: !1515)
// CHECK:STDOUT: !1520 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !1513, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1523)
// CHECK:STDOUT: !1521 = !DILocalVariable(arg: 1, scope: !1520, type: !7)
// CHECK:STDOUT: !1522 = !DILocation(line: 13, column: 18, scope: !1520)
// CHECK:STDOUT: !1523 = !{!1521}
// CHECK:STDOUT: !1524 = distinct !DISubprogram(name: "Op", linkageName: "_COp.376a630dad2218a1:core.SubobjectDestroy.Core", scope: null, file: !1513, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1527)
// CHECK:STDOUT: !1525 = !DILocalVariable(arg: 1, scope: !1524, type: !7)
// CHECK:STDOUT: !1526 = !DILocation(line: 13, column: 18, scope: !1524)
// CHECK:STDOUT: !1527 = !{!1525}
// CHECK:STDOUT: !1528 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5f17d84b2cf6a894:core.SubobjectDestroy.Core", scope: null, file: !1513, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1531)
// CHECK:STDOUT: !1529 = !DILocalVariable(arg: 1, scope: !1528, type: !7)
// CHECK:STDOUT: !1530 = !DILocation(line: 13, column: 18, scope: !1528)
// CHECK:STDOUT: !1531 = !{!1529}
// CHECK:STDOUT: !1532 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e396a6d79af5a9e1:core.SubobjectDestroy.Core", scope: null, file: !1513, line: 13, type: !100, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1535)
// CHECK:STDOUT: !1533 = !DILocalVariable(arg: 1, scope: !1532, type: !7)
// CHECK:STDOUT: !1534 = !DILocation(line: 13, column: 18, scope: !1532)
// CHECK:STDOUT: !1535 = !{!1533}
// CHECK:STDOUT: !1536 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !1513, line: 12, type: !98, spFlags: DISPFlagDefinition, unit: !1514)
// CHECK:STDOUT: !1539 = !DILocation(line: 13, column: 18, scope: !1536)
// CHECK:STDOUT: !1540 = !DILocation(line: 13, column: 28, scope: !1536)
// CHECK:STDOUT: !1543 = !DILocation(line: 14, column: 10, scope: !1536)
// CHECK:STDOUT: !1544 = !DILocation(line: 14, column: 22, scope: !1536)
// CHECK:STDOUT: !1545 = !DILocation(line: 14, column: 3, scope: !1536)
// CHECK:STDOUT: !1546 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1552)
// CHECK:STDOUT: !1547 = !DILocalVariable(arg: 1, scope: !1546, type: !6)
// CHECK:STDOUT: !1551 = !DILocation(line: 36, column: 1, scope: !1546)
// CHECK:STDOUT: !1552 = !{!1547}
// CHECK:STDOUT: !1553 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0c60e988aac39af0", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1559)
// CHECK:STDOUT: !1554 = !DILocalVariable(arg: 1, scope: !1553, type: !7)
// CHECK:STDOUT: !1557 = !DILocation(line: 38, column: 5, scope: !1553)
// CHECK:STDOUT: !1558 = !DILocation(line: 36, column: 1, scope: !1553)
// CHECK:STDOUT: !1559 = !{!1554}
// CHECK:STDOUT: !1560 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d65f4fd31ab6d77e", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1514, retainedNodes: !1566)
// CHECK:STDOUT: !1561 = !DILocalVariable(arg: 1, scope: !1560, type: !7)
// CHECK:STDOUT: !1564 = !DILocation(line: 38, column: 5, scope: !1560)
// CHECK:STDOUT: !1565 = !DILocation(line: 36, column: 1, scope: !1560)
// CHECK:STDOUT: !1566 = !{!1561}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_parameter_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_parameter_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val = internal constant { i32, i32 } { i32 4, i32 3 }
// CHECK:STDOUT: @D.val.loc9_24.2 = internal constant { i32, i32 } { i32 4, i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1569 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !1572
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1573
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1574 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_24.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1576
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.1.k), !dbg !1576
// CHECK:STDOUT:   %.loc9_24.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1576
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.4.a), !dbg !1576
// CHECK:STDOUT:   ret void, !dbg !1576
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.148989919c5cf6af:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1578 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_24.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1580
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.1.k), !dbg !1580
// CHECK:STDOUT:   %.loc9_24.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1580
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_24.4.a), !dbg !1580
// CHECK:STDOUT:   ret void, !dbg !1580
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !1582 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7d3.temp = alloca { i32, i32 }, align 4, !dbg !1585
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7d3.temp), !dbg !1585
// CHECK:STDOUT:   %.e11.a = getelementptr inbounds nuw { i32, i32 }, ptr %.7d3.temp, i32 0, i32 0, !dbg !1585
// CHECK:STDOUT:   %.e5d = load i32, ptr @D.val.loc9_24.2, align 4, !dbg !1588
// CHECK:STDOUT:   %.838 = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.loc9_24.2, i64 4), align 4, !dbg !1589
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.e5d, %.838, !dbg !1588
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.35956cb915572b52(ptr @D.val), !dbg !1585
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1590
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1591 {
// CHECK:STDOUT:   ret void, !dbg !1596
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.35956cb915572b52(ptr %t) #0 !dbg !1598 {
// CHECK:STDOUT:   call void @"_COp.148989919c5cf6af:core.SubobjectDestroy.Core"(ptr %t), !dbg !1602
// CHECK:STDOUT:   ret void, !dbg !1603
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1568}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null, !7}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !111 = !{null, !6}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1567 = !DIFile(filename: "let_class_template_value_with_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !1568 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1567, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1569 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1567, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1568)
// CHECK:STDOUT: !1572 = !DILocation(line: 14, column: 10, scope: !1569)
// CHECK:STDOUT: !1573 = !DILocation(line: 14, column: 3, scope: !1569)
// CHECK:STDOUT: !1574 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core", scope: null, file: !1567, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !1568, retainedNodes: !1577)
// CHECK:STDOUT: !1575 = !DILocalVariable(arg: 1, scope: !1574, type: !7)
// CHECK:STDOUT: !1576 = !DILocation(line: 9, column: 17, scope: !1574)
// CHECK:STDOUT: !1577 = !{!1575}
// CHECK:STDOUT: !1578 = distinct !DISubprogram(name: "Op", linkageName: "_COp.148989919c5cf6af:core.SubobjectDestroy.Core", scope: null, file: !1567, line: 9, type: !100, spFlags: DISPFlagDefinition, unit: !1568, retainedNodes: !1581)
// CHECK:STDOUT: !1579 = !DILocalVariable(arg: 1, scope: !1578, type: !7)
// CHECK:STDOUT: !1580 = !DILocation(line: 9, column: 17, scope: !1578)
// CHECK:STDOUT: !1581 = !{!1579}
// CHECK:STDOUT: !1582 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !1567, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1568)
// CHECK:STDOUT: !1585 = !DILocation(line: 9, column: 17, scope: !1582)
// CHECK:STDOUT: !1588 = !DILocation(line: 10, column: 10, scope: !1582)
// CHECK:STDOUT: !1589 = !DILocation(line: 10, column: 16, scope: !1582)
// CHECK:STDOUT: !1590 = !DILocation(line: 10, column: 3, scope: !1582)
// CHECK:STDOUT: !1591 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !137, line: 36, type: !112, spFlags: DISPFlagDefinition, unit: !1568, retainedNodes: !1597)
// CHECK:STDOUT: !1592 = !DILocalVariable(arg: 1, scope: !1591, type: !6)
// CHECK:STDOUT: !1596 = !DILocation(line: 36, column: 1, scope: !1591)
// CHECK:STDOUT: !1597 = !{!1592}
// CHECK:STDOUT: !1598 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.35956cb915572b52", scope: null, file: !137, line: 36, type: !100, spFlags: DISPFlagDefinition, unit: !1568, retainedNodes: !1604)
// CHECK:STDOUT: !1599 = !DILocalVariable(arg: 1, scope: !1598, type: !7)
// CHECK:STDOUT: !1602 = !DILocation(line: 38, column: 5, scope: !1598)
// CHECK:STDOUT: !1603 = !DILocation(line: 36, column: 1, scope: !1598)
// CHECK:STDOUT: !1604 = !{!1599}
// CHECK:STDOUT:
