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
// CHECK:STDOUT:   %.e62.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 0, !dbg !113
// CHECK:STDOUT:   call void @_CPair.Main.55456748a8a2eb70(ptr %.e62.a, i32 %x), !dbg !112
// CHECK:STDOUT:   %.195.b = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 1, !dbg !113
// CHECK:STDOUT:   store i32 1, ptr %.195.b, align 4, !dbg !113
// CHECK:STDOUT:   %.loc14_11.1.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   %tuple.elem0.loc14_11.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_11.1.a, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   %.loc14_11.2 = load i32, ptr %tuple.elem0.loc14_11.tuple.elem, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.elem1.loc14_11.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_11.1.a, i32 0, i32 1, !dbg !116
// CHECK:STDOUT:   %.loc14_11.3 = load i32, ptr %tuple.elem1.loc14_11.tuple.elem, align 4, !dbg !116
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc14_11), !dbg !116
// CHECK:STDOUT:   %tuple.loc14_111 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_11, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   store i32 %.loc14_11.2, ptr %tuple.loc14_111, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.loc14_112 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_11, i32 0, i32 1, !dbg !116
// CHECK:STDOUT:   store i32 %.loc14_11.3, ptr %tuple.loc14_112, align 4, !dbg !116
// CHECK:STDOUT:   %tuple.elem0.loc14_13.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_11, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   %tuple.elem0.loc14_13.tuple.elem.load = load i32, ptr %tuple.elem0.loc14_13.tuple.elem, align 4, !dbg !116
// CHECK:STDOUT:   %.loc14_19.1.a = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 0, !dbg !117
// CHECK:STDOUT:   %tuple.elem0.loc14_19.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_19.1.a, i32 0, i32 0, !dbg !117
// CHECK:STDOUT:   %.loc14_19.2 = load i32, ptr %tuple.elem0.loc14_19.tuple.elem, align 4, !dbg !117
// CHECK:STDOUT:   %tuple.elem1.loc14_19.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc14_19.1.a, i32 0, i32 1, !dbg !117
// CHECK:STDOUT:   %.loc14_19.3 = load i32, ptr %tuple.elem1.loc14_19.tuple.elem, align 4, !dbg !117
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc14_19), !dbg !117
// CHECK:STDOUT:   %tuple.loc14_193 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_19, i32 0, i32 0, !dbg !117
// CHECK:STDOUT:   store i32 %.loc14_19.2, ptr %tuple.loc14_193, align 4, !dbg !117
// CHECK:STDOUT:   %tuple.loc14_194 = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_19, i32 0, i32 1, !dbg !117
// CHECK:STDOUT:   store i32 %.loc14_19.3, ptr %tuple.loc14_194, align 4, !dbg !117
// CHECK:STDOUT:   %tuple.elem1.loc14_21.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.loc14_19, i32 0, i32 1, !dbg !117
// CHECK:STDOUT:   %tuple.elem1.loc14_21.tuple.elem.load = load i32, ptr %tuple.elem1.loc14_21.tuple.elem, align 4, !dbg !117
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc14_16 = add i32 %tuple.elem0.loc14_13.tuple.elem.load, %tuple.elem1.loc14_21.tuple.elem.load, !dbg !116
// CHECK:STDOUT:   %.loc14_27.1.b = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %.29d.temp, i32 0, i32 1, !dbg !118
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
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !128
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !128
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !128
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
// CHECK:STDOUT:   %.d75.a = extractvalue { i32 } %x, 0, !dbg !148
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b"(i32 %.d75.a), !dbg !148
// CHECK:STDOUT:   %.fb7.struct.init = insertvalue { i64 } poison, i64 %From.as_type.as.ImplicitAs.impl.Convert.call, 0, !dbg !148
// CHECK:STDOUT:   ret { i64 } %.fb7.struct.init, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b"(i32 %self) #0 !dbg !154 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self), !dbg !159
// CHECK:STDOUT:   %2 = sext i32 %1 to i64, !dbg !160
// CHECK:STDOUT:   ret i64 %2, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !163 {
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
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b", scope: null, file: !153, line: 64, type: !151, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !162)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !6)
// CHECK:STDOUT: !159 = !DILocation(line: 66, column: 17, scope: !154)
// CHECK:STDOUT: !160 = !DILocation(line: 66, column: 12, scope: !154)
// CHECK:STDOUT: !161 = !DILocation(line: 66, column: 5, scope: !154)
// CHECK:STDOUT: !162 = !{!155}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8", scope: null, file: !153, line: 59, type: !104, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !170)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !6)
// CHECK:STDOUT: !169 = !DILocation(line: 59, column: 28, scope: !163)
// CHECK:STDOUT: !170 = !{!164}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_with_destructor.carbon'
// CHECK:STDOUT: source_filename = "var_with_destructor.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_44.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !182
// CHECK:STDOUT:   %.loc6_44.2 = load i32, ptr %.loc6_44.1.n, align 4, !dbg !182
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_44.2, 10, !dbg !182
// CHECK:STDOUT:   %.loc6_51.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !183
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
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !202
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_3.1.n), !dbg !202
// CHECK:STDOUT:   ret void, !dbg !202
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !206 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_3.1.n), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.931317eeae6ffe17(ptr %x) #0 !dbg !210 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %y.var = alloca { i32 }, align 4, !dbg !215
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !215
// CHECK:STDOUT:   call void @"_COp.D.Main:Copy.Core"(ptr %y.var, ptr %x), !dbg !216
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5cb302b7e1c19481(ptr %y.var), !dbg !215
// CHECK:STDOUT:   ret i32 0, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !221 {
// CHECK:STDOUT:   ret void, !dbg !226
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5cb302b7e1c19481(ptr %t) #0 !dbg !228 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !231
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !232
// CHECK:STDOUT:   ret void, !dbg !233
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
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
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !171, line: 14, type: !174, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !205)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !7)
// CHECK:STDOUT: !202 = !DILocation(line: 14, column: 3, scope: !200)
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !205 = !{!201}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !171, line: 14, type: !174, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !209)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !7)
// CHECK:STDOUT: !208 = !DILocation(line: 14, column: 3, scope: !206)
// CHECK:STDOUT: !209 = !{!207}
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.931317eeae6ffe17", scope: null, file: !171, line: 13, type: !176, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !219)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !7)
// CHECK:STDOUT: !215 = !DILocation(line: 14, column: 3, scope: !210)
// CHECK:STDOUT: !216 = !DILocation(line: 14, column: 21, scope: !210)
// CHECK:STDOUT: !218 = !DILocation(line: 15, column: 3, scope: !210)
// CHECK:STDOUT: !219 = !{!211}
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !221 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !227)
// CHECK:STDOUT: !222 = !DILocalVariable(arg: 1, scope: !221, type: !6)
// CHECK:STDOUT: !226 = !DILocation(line: 36, column: 1, scope: !221)
// CHECK:STDOUT: !227 = !{!222}
// CHECK:STDOUT: !228 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5cb302b7e1c19481", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !172, retainedNodes: !234)
// CHECK:STDOUT: !229 = !DILocalVariable(arg: 1, scope: !228, type: !7)
// CHECK:STDOUT: !231 = !DILocation(line: 37, column: 5, scope: !228)
// CHECK:STDOUT: !232 = !DILocation(line: 38, column: 5, scope: !228)
// CHECK:STDOUT: !233 = !DILocation(line: 36, column: 1, scope: !228)
// CHECK:STDOUT: !234 = !{!229}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destructure_param.carbon'
// CHECK:STDOUT: source_filename = "destructure_param.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %t) #0 !dbg !237 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i32 @_CSum.Main.21463f880400c67f(ptr %t), !dbg !243
// CHECK:STDOUT:   ret i32 %Sum.call, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSum.Main.21463f880400c67f(ptr %p) #0 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 0, !dbg !251
// CHECK:STDOUT:   %tuple.elem0.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem0.loc4_26.1.tuple.elem, align 4, !dbg !251
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p, i32 0, i32 1, !dbg !251
// CHECK:STDOUT:   %tuple.elem1.loc4_26.1.tuple.elem.load = load i32, ptr %tuple.elem1.loc4_26.1.tuple.elem, align 4, !dbg !251
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %tuple.elem0.loc4_26.1.tuple.elem.load, %tuple.elem1.loc4_26.1.tuple.elem.load, !dbg !256
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!236}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !235 = !DIFile(filename: "destructure_param.carbon", directory: "")
// CHECK:STDOUT: !236 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !235, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !237 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !235, line: 8, type: !176, spFlags: DISPFlagDefinition, unit: !236, retainedNodes: !245)
// CHECK:STDOUT: !238 = !DILocalVariable(arg: 1, scope: !237, type: !7)
// CHECK:STDOUT: !243 = !DILocation(line: 9, column: 10, scope: !237)
// CHECK:STDOUT: !244 = !DILocation(line: 9, column: 3, scope: !237)
// CHECK:STDOUT: !245 = !{!238}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.21463f880400c67f", scope: null, file: !235, line: 3, type: !176, spFlags: DISPFlagDefinition, unit: !236, retainedNodes: !259)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !7)
// CHECK:STDOUT: !251 = !DILocation(line: 4, column: 26, scope: !246)
// CHECK:STDOUT: !256 = !DILocation(line: 5, column: 10, scope: !246)
// CHECK:STDOUT: !258 = !DILocation(line: 5, column: 3, scope: !246)
// CHECK:STDOUT: !259 = !{!247}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !262 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !265
// CHECK:STDOUT:   ret void, !dbg !266
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !267 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !273
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.tuple.elem, align 4, !dbg !273
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !273
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !273
// CHECK:STDOUT:   ret void, !dbg !274
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!261}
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
// CHECK:STDOUT: !260 = !DIFile(filename: "return_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !261 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !260, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !262 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !260, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !261)
// CHECK:STDOUT: !265 = !DILocation(line: 8, column: 10, scope: !262)
// CHECK:STDOUT: !266 = !DILocation(line: 8, column: 3, scope: !262)
// CHECK:STDOUT: !267 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !260, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !261, retainedNodes: !275)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 1, scope: !267, type: !6)
// CHECK:STDOUT: !273 = !DILocation(line: 4, column: 10, scope: !267)
// CHECK:STDOUT: !274 = !DILocation(line: 4, column: 3, scope: !267)
// CHECK:STDOUT: !275 = !{!268}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_struct_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_struct_constant_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !278 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !281
// CHECK:STDOUT:   ret void, !dbg !282
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !283 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.c27.a = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !289
// CHECK:STDOUT:   store i32 %x, ptr %.c27.a, align 4, !dbg !289
// CHECK:STDOUT:   %.ed7.b = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !289
// CHECK:STDOUT:   store i32 2, ptr %.ed7.b, align 4, !dbg !289
// CHECK:STDOUT:   ret void, !dbg !290
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!277}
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
// CHECK:STDOUT: !276 = !DIFile(filename: "return_struct_constant_field.carbon", directory: "")
// CHECK:STDOUT: !277 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !276, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !278 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !276, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !277)
// CHECK:STDOUT: !281 = !DILocation(line: 8, column: 10, scope: !278)
// CHECK:STDOUT: !282 = !DILocation(line: 8, column: 3, scope: !278)
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !276, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !277, retainedNodes: !291)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !6)
// CHECK:STDOUT: !289 = !DILocation(line: 4, column: 10, scope: !283)
// CHECK:STDOUT: !290 = !DILocation(line: 4, column: 3, scope: !283)
// CHECK:STDOUT: !291 = !{!284}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_array_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_array_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret([2 x i32]) %return) #0 !dbg !294 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !297
// CHECK:STDOUT:   ret void, !dbg !298
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret([2 x i32]) %return, i32 %x) #0 !dbg !299 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.66f.array.index = getelementptr inbounds [2 x i32], ptr %return, i32 0, i64 0, !dbg !305
// CHECK:STDOUT:   store i32 %x, ptr %.66f.array.index, align 4, !dbg !305
// CHECK:STDOUT:   %.58d.array.index = getelementptr inbounds [2 x i32], ptr %return, i32 0, i64 1, !dbg !305
// CHECK:STDOUT:   store i32 3, ptr %.58d.array.index, align 4, !dbg !305
// CHECK:STDOUT:   ret void, !dbg !306
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!293}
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
// CHECK:STDOUT: !292 = !DIFile(filename: "return_array_constant_element.carbon", directory: "")
// CHECK:STDOUT: !293 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !292, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !292, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !293)
// CHECK:STDOUT: !297 = !DILocation(line: 8, column: 10, scope: !294)
// CHECK:STDOUT: !298 = !DILocation(line: 8, column: 3, scope: !294)
// CHECK:STDOUT: !299 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !292, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !293, retainedNodes: !307)
// CHECK:STDOUT: !300 = !DILocalVariable(arg: 1, scope: !299, type: !6)
// CHECK:STDOUT: !305 = !DILocation(line: 4, column: 10, scope: !299)
// CHECK:STDOUT: !306 = !DILocation(line: 4, column: 3, scope: !299)
// CHECK:STDOUT: !307 = !{!300}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !310 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !313
// CHECK:STDOUT:   ret void, !dbg !314
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !315 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !317
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !317
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !317
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !317
// CHECK:STDOUT:   ret void, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !319 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !324
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !324
// CHECK:STDOUT:   %tuple.elem0.ca6.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 0, !dbg !326
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.ca6.tuple.elem, align 4, !dbg !326
// CHECK:STDOUT:   %tuple.elem1.4b9.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !326
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.4b9.tuple.elem, align 4, !dbg !326
// CHECK:STDOUT:   %tuple.elem0.loc5_10.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 0, !dbg !328
// CHECK:STDOUT:   %.e31 = load i32, ptr %tuple.elem0.loc5_10.1.tuple.elem, align 4, !dbg !328
// CHECK:STDOUT:   %tuple.elem0.a32.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !328
// CHECK:STDOUT:   store i32 %.e31, ptr %tuple.elem0.a32.tuple.elem, align 4, !dbg !328
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !328
// CHECK:STDOUT:   %.83a = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !328
// CHECK:STDOUT:   %tuple.elem1.0ab.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !328
// CHECK:STDOUT:   store i32 %.83a, ptr %tuple.elem1.0ab.tuple.elem, align 4, !dbg !328
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %p.var), !dbg !324
// CHECK:STDOUT:   ret void, !dbg !329
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !331 {
// CHECK:STDOUT:   ret void, !dbg !336
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !338 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !342
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!309}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !308 = !DIFile(filename: "var_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !309 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !308, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !310 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !308, line: 8, type: !30, spFlags: DISPFlagDefinition, unit: !309)
// CHECK:STDOUT: !313 = !DILocation(line: 9, column: 10, scope: !310)
// CHECK:STDOUT: !314 = !DILocation(line: 9, column: 3, scope: !310)
// CHECK:STDOUT: !315 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !308, line: 4, type: !174, spFlags: DISPFlagDefinition, unit: !309, retainedNodes: !318)
// CHECK:STDOUT: !316 = !DILocalVariable(arg: 1, scope: !315, type: !7)
// CHECK:STDOUT: !317 = !DILocation(line: 4, column: 3, scope: !315)
// CHECK:STDOUT: !318 = !{!316}
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !308, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !309, retainedNodes: !330)
// CHECK:STDOUT: !320 = !DILocalVariable(arg: 1, scope: !319, type: !6)
// CHECK:STDOUT: !324 = !DILocation(line: 4, column: 3, scope: !319)
// CHECK:STDOUT: !326 = !DILocation(line: 4, column: 19, scope: !319)
// CHECK:STDOUT: !328 = !DILocation(line: 5, column: 10, scope: !319)
// CHECK:STDOUT: !329 = !DILocation(line: 5, column: 3, scope: !319)
// CHECK:STDOUT: !330 = !{!320}
// CHECK:STDOUT: !331 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !309, retainedNodes: !337)
// CHECK:STDOUT: !332 = !DILocalVariable(arg: 1, scope: !331, type: !6)
// CHECK:STDOUT: !336 = !DILocation(line: 36, column: 1, scope: !331)
// CHECK:STDOUT: !337 = !{!332}
// CHECK:STDOUT: !338 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !309, retainedNodes: !344)
// CHECK:STDOUT: !339 = !DILocalVariable(arg: 1, scope: !338, type: !7)
// CHECK:STDOUT: !342 = !DILocation(line: 38, column: 5, scope: !338)
// CHECK:STDOUT: !343 = !DILocation(line: 36, column: 1, scope: !338)
// CHECK:STDOUT: !344 = !{!339}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_tuple_constant_element.carbon'
// CHECK:STDOUT: source_filename = "assign_tuple_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !347 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4, i32 9), !dbg !350
// CHECK:STDOUT:   ret void, !dbg !353
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !354 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !356
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !356
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !356
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !356
// CHECK:STDOUT:   ret void, !dbg !356
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x, i32 %y) #0 !dbg !358 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !365
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !365
// CHECK:STDOUT:   %tuple.elem0.cc5.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !368
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.cc5.tuple.elem, align 4, !dbg !368
// CHECK:STDOUT:   %tuple.elem1.8ed.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !368
// CHECK:STDOUT:   store i32 %y, ptr %tuple.elem1.8ed.tuple.elem, align 4, !dbg !368
// CHECK:STDOUT:   %tuple.elem0.8ca.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !372
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.8ca.tuple.elem, align 4, !dbg !372
// CHECK:STDOUT:   %tuple.elem1.a10.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !372
// CHECK:STDOUT:   store i32 1, ptr %tuple.elem1.a10.tuple.elem, align 4, !dbg !372
// CHECK:STDOUT:   %tuple.elem0.loc6_10.1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !373
// CHECK:STDOUT:   %.995 = load i32, ptr %tuple.elem0.loc6_10.1.tuple.elem, align 4, !dbg !373
// CHECK:STDOUT:   %tuple.elem0.e45.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !373
// CHECK:STDOUT:   store i32 %.995, ptr %tuple.elem0.e45.tuple.elem, align 4, !dbg !373
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !373
// CHECK:STDOUT:   %.c06 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !373
// CHECK:STDOUT:   %tuple.elem1.537.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !373
// CHECK:STDOUT:   store i32 %.c06, ptr %tuple.elem1.537.tuple.elem, align 4, !dbg !373
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t.var), !dbg !365
// CHECK:STDOUT:   ret void, !dbg !374
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !376 {
// CHECK:STDOUT:   ret void, !dbg !381
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !383 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !387
// CHECK:STDOUT:   ret void, !dbg !388
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!346}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !345 = !DIFile(filename: "assign_tuple_constant_element.carbon", directory: "")
// CHECK:STDOUT: !346 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !345, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !347 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !345, line: 9, type: !30, spFlags: DISPFlagDefinition, unit: !346)
// CHECK:STDOUT: !350 = !DILocation(line: 10, column: 10, scope: !347)
// CHECK:STDOUT: !351 = !{!7, !6, !6}
// CHECK:STDOUT: !352 = !DISubroutineType(types: !351)
// CHECK:STDOUT: !353 = !DILocation(line: 10, column: 3, scope: !347)
// CHECK:STDOUT: !354 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !345, line: 4, type: !174, spFlags: DISPFlagDefinition, unit: !346, retainedNodes: !357)
// CHECK:STDOUT: !355 = !DILocalVariable(arg: 1, scope: !354, type: !7)
// CHECK:STDOUT: !356 = !DILocation(line: 4, column: 3, scope: !354)
// CHECK:STDOUT: !357 = !{!355}
// CHECK:STDOUT: !358 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !345, line: 3, type: !352, spFlags: DISPFlagDefinition, unit: !346, retainedNodes: !375)
// CHECK:STDOUT: !359 = !DILocalVariable(arg: 1, scope: !358, type: !6)
// CHECK:STDOUT: !360 = !DILocalVariable(arg: 2, scope: !358, type: !6)
// CHECK:STDOUT: !365 = !DILocation(line: 4, column: 3, scope: !358)
// CHECK:STDOUT: !368 = !DILocation(line: 4, column: 19, scope: !358)
// CHECK:STDOUT: !372 = !DILocation(line: 5, column: 7, scope: !358)
// CHECK:STDOUT: !373 = !DILocation(line: 6, column: 10, scope: !358)
// CHECK:STDOUT: !374 = !DILocation(line: 6, column: 3, scope: !358)
// CHECK:STDOUT: !375 = !{!359, !360}
// CHECK:STDOUT: !376 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !346, retainedNodes: !382)
// CHECK:STDOUT: !377 = !DILocalVariable(arg: 1, scope: !376, type: !6)
// CHECK:STDOUT: !381 = !DILocation(line: 36, column: 1, scope: !376)
// CHECK:STDOUT: !382 = !{!377}
// CHECK:STDOUT: !383 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !346, retainedNodes: !389)
// CHECK:STDOUT: !384 = !DILocalVariable(arg: 1, scope: !383, type: !7)
// CHECK:STDOUT: !387 = !DILocation(line: 38, column: 5, scope: !383)
// CHECK:STDOUT: !388 = !DILocation(line: 36, column: 1, scope: !383)
// CHECK:STDOUT: !389 = !{!384}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_nested_constant_element.carbon'
// CHECK:STDOUT: source_filename = "return_nested_constant_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !392 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !395
// CHECK:STDOUT:   ret void, !dbg !396
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ { i32, i32 }, i32 }) %return, i32 %x) #0 !dbg !397 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.9660ab.2.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !404
// CHECK:STDOUT:   %tuple.elem0.18b.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.9660ab.2.tuple.elem, i32 0, i32 0, !dbg !403
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem0.18b.tuple.elem, align 4, !dbg !403
// CHECK:STDOUT:   %tuple.elem0.9660ab.1.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !404
// CHECK:STDOUT:   %tuple.elem1.f67.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.9660ab.1.tuple.elem, i32 0, i32 1, !dbg !403
// CHECK:STDOUT:   %tuple.elem0.loc4_20.1.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !404
// CHECK:STDOUT:   store i32 2, ptr %tuple.elem1.f67.tuple.elem, align 4, !dbg !403
// CHECK:STDOUT:   %tuple.elem1.5d7.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !404
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem1.5d7.tuple.elem, align 4, !dbg !404
// CHECK:STDOUT:   ret void, !dbg !405
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!391}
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
// CHECK:STDOUT: !390 = !DIFile(filename: "return_nested_constant_element.carbon", directory: "")
// CHECK:STDOUT: !391 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !390, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !392 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !390, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !391)
// CHECK:STDOUT: !395 = !DILocation(line: 8, column: 10, scope: !392)
// CHECK:STDOUT: !396 = !DILocation(line: 8, column: 3, scope: !392)
// CHECK:STDOUT: !397 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !390, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !391, retainedNodes: !406)
// CHECK:STDOUT: !398 = !DILocalVariable(arg: 1, scope: !397, type: !6)
// CHECK:STDOUT: !403 = !DILocation(line: 4, column: 11, scope: !397)
// CHECK:STDOUT: !404 = !DILocation(line: 4, column: 10, scope: !397)
// CHECK:STDOUT: !405 = !DILocation(line: 4, column: 3, scope: !397)
// CHECK:STDOUT: !406 = !{!398}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_value_element.carbon'
// CHECK:STDOUT: source_filename = "template_value_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !409 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 4), !dbg !412
// CHECK:STDOUT:   ret void, !dbg !413
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !414 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !420
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !420
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.tuple.elem, align 4, !dbg !420
// CHECK:STDOUT:   store i32 3, ptr %tuple.elem0.tuple.elem, align 4, !dbg !420
// CHECK:STDOUT:   ret void, !dbg !421
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!408}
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
// CHECK:STDOUT: !407 = !DIFile(filename: "template_value_element.carbon", directory: "")
// CHECK:STDOUT: !408 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !407, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !409 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !407, line: 7, type: !30, spFlags: DISPFlagDefinition, unit: !408)
// CHECK:STDOUT: !412 = !DILocation(line: 8, column: 10, scope: !409)
// CHECK:STDOUT: !413 = !DILocation(line: 8, column: 3, scope: !409)
// CHECK:STDOUT: !414 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !407, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !408, retainedNodes: !422)
// CHECK:STDOUT: !415 = !DILocalVariable(arg: 1, scope: !414, type: !6)
// CHECK:STDOUT: !420 = !DILocation(line: 4, column: 10, scope: !414)
// CHECK:STDOUT: !421 = !DILocation(line: 4, column: 3, scope: !414)
// CHECK:STDOUT: !422 = !{!415}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_constant_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !425 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.55456748a8a2eb70(ptr %return, i32 4), !dbg !428
// CHECK:STDOUT:   ret void, !dbg !429
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.55456748a8a2eb70(ptr sret({ i32, i32 }) %return, i32 %x) #0 !dbg !430 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.70e.a = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !436
// CHECK:STDOUT:   store i32 %x, ptr %.70e.a, align 4, !dbg !436
// CHECK:STDOUT:   %.509.b = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !436
// CHECK:STDOUT:   store i32 1, ptr %.509.b, align 4, !dbg !436
// CHECK:STDOUT:   ret void, !dbg !437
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
// CHECK:STDOUT: !423 = !DIFile(filename: "return_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !424 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !423, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !425 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !423, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !424)
// CHECK:STDOUT: !428 = !DILocation(line: 13, column: 10, scope: !425)
// CHECK:STDOUT: !429 = !DILocation(line: 13, column: 3, scope: !425)
// CHECK:STDOUT: !430 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !423, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !424, retainedNodes: !438)
// CHECK:STDOUT: !431 = !DILocalVariable(arg: 1, scope: !430, type: !6)
// CHECK:STDOUT: !436 = !DILocation(line: 9, column: 10, scope: !430)
// CHECK:STDOUT: !437 = !DILocation(line: 9, column: 3, scope: !430)
// CHECK:STDOUT: !438 = !{!431}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_constant_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_constant_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !441 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.55456748a8a2eb70(i32 4), !dbg !444
// CHECK:STDOUT:   ret i32 %M.call, !dbg !445
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !446 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !448
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.b), !dbg !448
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !448
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !448
// CHECK:STDOUT:   ret void, !dbg !448
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6d4ee9d61fafb4d0:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !450 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !452
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.b), !dbg !452
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !452
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !452
// CHECK:STDOUT:   ret void, !dbg !452
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.55456748a8a2eb70(i32 %x) #0 !dbg !454 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !459
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !459
// CHECK:STDOUT:   %.ffb.a = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 0, !dbg !461
// CHECK:STDOUT:   store i32 %x, ptr %.ffb.a, align 4, !dbg !461
// CHECK:STDOUT:   %.174.b = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !461
// CHECK:STDOUT:   store i32 2, ptr %.174.b, align 4, !dbg !461
// CHECK:STDOUT:   %.8ce.b = getelementptr inbounds nuw { i32, i32 }, ptr %p.var, i32 0, i32 1, !dbg !463
// CHECK:STDOUT:   %.751 = load i32, ptr %.8ce.b, align 4, !dbg !463
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2f37eca455dae738(ptr %p.var), !dbg !459
// CHECK:STDOUT:   ret i32 %.751, !dbg !464
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !466 {
// CHECK:STDOUT:   ret void, !dbg !471
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2f37eca455dae738(ptr %t) #0 !dbg !473 {
// CHECK:STDOUT:   call void @"_COp.6d4ee9d61fafb4d0:core.SubobjectDestroy.Core"(ptr %t), !dbg !477
// CHECK:STDOUT:   ret void, !dbg !478
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!440}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !439 = !DIFile(filename: "var_class_constant_field.carbon", directory: "")
// CHECK:STDOUT: !440 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !439, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !441 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !439, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !440)
// CHECK:STDOUT: !444 = !DILocation(line: 14, column: 10, scope: !441)
// CHECK:STDOUT: !445 = !DILocation(line: 14, column: 3, scope: !441)
// CHECK:STDOUT: !446 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !439, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !440, retainedNodes: !449)
// CHECK:STDOUT: !447 = !DILocalVariable(arg: 1, scope: !446, type: !7)
// CHECK:STDOUT: !448 = !DILocation(line: 9, column: 3, scope: !446)
// CHECK:STDOUT: !449 = !{!447}
// CHECK:STDOUT: !450 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6d4ee9d61fafb4d0:core.SubobjectDestroy.Core", scope: null, file: !439, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !440, retainedNodes: !453)
// CHECK:STDOUT: !451 = !DILocalVariable(arg: 1, scope: !450, type: !7)
// CHECK:STDOUT: !452 = !DILocation(line: 9, column: 3, scope: !450)
// CHECK:STDOUT: !453 = !{!451}
// CHECK:STDOUT: !454 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.55456748a8a2eb70", scope: null, file: !439, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !440, retainedNodes: !465)
// CHECK:STDOUT: !455 = !DILocalVariable(arg: 1, scope: !454, type: !6)
// CHECK:STDOUT: !459 = !DILocation(line: 9, column: 3, scope: !454)
// CHECK:STDOUT: !461 = !DILocation(line: 9, column: 17, scope: !454)
// CHECK:STDOUT: !463 = !DILocation(line: 10, column: 10, scope: !454)
// CHECK:STDOUT: !464 = !DILocation(line: 10, column: 3, scope: !454)
// CHECK:STDOUT: !465 = !{!455}
// CHECK:STDOUT: !466 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !440, retainedNodes: !472)
// CHECK:STDOUT: !467 = !DILocalVariable(arg: 1, scope: !466, type: !6)
// CHECK:STDOUT: !471 = !DILocation(line: 36, column: 1, scope: !466)
// CHECK:STDOUT: !472 = !{!467}
// CHECK:STDOUT: !473 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2f37eca455dae738", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !440, retainedNodes: !479)
// CHECK:STDOUT: !474 = !DILocalVariable(arg: 1, scope: !473, type: !7)
// CHECK:STDOUT: !477 = !DILocation(line: 38, column: 5, scope: !473)
// CHECK:STDOUT: !478 = !DILocation(line: 36, column: 1, scope: !473)
// CHECK:STDOUT: !479 = !{!474}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "return_tuple_of_associated_type.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Ints.Main:Container.Main"(ptr %self) #0 !dbg !482 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_38.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !487
// CHECK:STDOUT:   %.loc11_38.2 = load i32, ptr %.loc11_38.1.n, align 4, !dbg !487
// CHECK:STDOUT:   ret i32 %.loc11_38.2, !dbg !488
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %n) #0 !dbg !490 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.bd99b4c472800820(ptr %return, ptr %n), !dbg !496
// CHECK:STDOUT:   ret void, !dbg !497
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.bd99b4c472800820(ptr sret({ i32, i32 }) %return, ptr %x) #0 !dbg !499 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Ints.as.Container.impl.Get.call = call i32 @"_CGet.Ints.Main:Container.Main"(ptr %x), !dbg !504
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !505
// CHECK:STDOUT:   store i32 %Ints.as.Container.impl.Get.call, ptr %tuple.elem0.tuple.elem, align 4, !dbg !505
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !505
// CHECK:STDOUT:   store i32 5, ptr %tuple.elem1.tuple.elem, align 4, !dbg !505
// CHECK:STDOUT:   ret void, !dbg !506
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!481}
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
// CHECK:STDOUT: !480 = !DIFile(filename: "return_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !481 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !480, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !482 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Ints.Main:Container.Main", scope: null, file: !480, line: 11, type: !176, spFlags: DISPFlagDefinition, unit: !481, retainedNodes: !489)
// CHECK:STDOUT: !483 = !DILocalVariable(arg: 1, scope: !482, type: !7)
// CHECK:STDOUT: !487 = !DILocation(line: 11, column: 34, scope: !482)
// CHECK:STDOUT: !488 = !DILocation(line: 11, column: 27, scope: !482)
// CHECK:STDOUT: !489 = !{!483}
// CHECK:STDOUT: !490 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !480, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !481, retainedNodes: !498)
// CHECK:STDOUT: !491 = !DILocalVariable(arg: 1, scope: !490, type: !7)
// CHECK:STDOUT: !496 = !DILocation(line: 20, column: 10, scope: !490)
// CHECK:STDOUT: !497 = !DILocation(line: 20, column: 3, scope: !490)
// CHECK:STDOUT: !498 = !{!491}
// CHECK:STDOUT: !499 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.bd99b4c472800820", scope: null, file: !480, line: 15, type: !9, spFlags: DISPFlagDefinition, unit: !481, retainedNodes: !507)
// CHECK:STDOUT: !500 = !DILocalVariable(arg: 1, scope: !499, type: !7)
// CHECK:STDOUT: !504 = !DILocation(line: 16, column: 11, scope: !499)
// CHECK:STDOUT: !505 = !DILocation(line: 16, column: 10, scope: !499)
// CHECK:STDOUT: !506 = !DILocation(line: 16, column: 3, scope: !499)
// CHECK:STDOUT: !507 = !{!500}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_associated_type.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_associated_type.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc12_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %n) #0 !dbg !510 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.bd99b4c472800820(ptr %n), !dbg !516
// CHECK:STDOUT:   ret i32 %G.call, !dbg !517
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !519 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !521
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !521
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !521
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !521
// CHECK:STDOUT:   ret void, !dbg !521
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.bd99b4c472800820(ptr %x) #0 !dbg !523 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { i32, i32 }, align 4, !dbg !528
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !528
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 0, !dbg !529
// CHECK:STDOUT:   %tuple.elem1.loc12.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !529
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %t.var, ptr align 4 @tuple.a84.loc12_3.1, i64 8, i1 false), !dbg !528
// CHECK:STDOUT:   %tuple.elem1.loc13.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %t.var, i32 0, i32 1, !dbg !531
// CHECK:STDOUT:   %.loc13 = load i32, ptr %tuple.elem1.loc13.tuple.elem, align 4, !dbg !531
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t.var), !dbg !528
// CHECK:STDOUT:   ret i32 %.loc13, !dbg !532
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !534 {
// CHECK:STDOUT:   ret void, !dbg !539
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !541 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !545
// CHECK:STDOUT:   ret void, !dbg !546
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!509}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !508 = !DIFile(filename: "var_tuple_of_associated_type.carbon", directory: "")
// CHECK:STDOUT: !509 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !508, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !510 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !508, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !509, retainedNodes: !518)
// CHECK:STDOUT: !511 = !DILocalVariable(arg: 1, scope: !510, type: !7)
// CHECK:STDOUT: !516 = !DILocation(line: 17, column: 10, scope: !510)
// CHECK:STDOUT: !517 = !DILocation(line: 17, column: 3, scope: !510)
// CHECK:STDOUT: !518 = !{!511}
// CHECK:STDOUT: !519 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !508, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !509, retainedNodes: !522)
// CHECK:STDOUT: !520 = !DILocalVariable(arg: 1, scope: !519, type: !7)
// CHECK:STDOUT: !521 = !DILocation(line: 12, column: 3, scope: !519)
// CHECK:STDOUT: !522 = !{!520}
// CHECK:STDOUT: !523 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.bd99b4c472800820", scope: null, file: !508, line: 11, type: !176, spFlags: DISPFlagDefinition, unit: !509, retainedNodes: !533)
// CHECK:STDOUT: !524 = !DILocalVariable(arg: 1, scope: !523, type: !7)
// CHECK:STDOUT: !528 = !DILocation(line: 12, column: 3, scope: !523)
// CHECK:STDOUT: !529 = !DILocation(line: 12, column: 26, scope: !523)
// CHECK:STDOUT: !531 = !DILocation(line: 13, column: 10, scope: !523)
// CHECK:STDOUT: !532 = !DILocation(line: 13, column: 3, scope: !523)
// CHECK:STDOUT: !533 = !{!524}
// CHECK:STDOUT: !534 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !509, retainedNodes: !540)
// CHECK:STDOUT: !535 = !DILocalVariable(arg: 1, scope: !534, type: !6)
// CHECK:STDOUT: !539 = !DILocation(line: 36, column: 1, scope: !534)
// CHECK:STDOUT: !540 = !{!535}
// CHECK:STDOUT: !541 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !509, retainedNodes: !547)
// CHECK:STDOUT: !542 = !DILocalVariable(arg: 1, scope: !541, type: !7)
// CHECK:STDOUT: !545 = !DILocation(line: 38, column: 5, scope: !541)
// CHECK:STDOUT: !546 = !DILocation(line: 36, column: 1, scope: !541)
// CHECK:STDOUT: !547 = !{!542}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !550 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !553
// CHECK:STDOUT:   ret i32 %M.call, !dbg !554
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !555 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !557
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !557
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !557
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !557
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !557
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !557
// CHECK:STDOUT:   ret void, !dbg !557
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !559 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !561
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !561
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !561
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !561
// CHECK:STDOUT:   ret void, !dbg !561
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !563 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !565
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !565
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !565
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !565
// CHECK:STDOUT:   ret void, !dbg !565
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !567 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { [3 x i32], i32 }, align 4, !dbg !572
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !572
// CHECK:STDOUT:   %.ecd.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %c.var, i32 0, i32 0, !dbg !575
// CHECK:STDOUT:   %.69a.array.index = getelementptr inbounds [3 x i32], ptr %.ecd.a, i32 0, i64 0, !dbg !574
// CHECK:STDOUT:   store i32 %x, ptr %.69a.array.index, align 4, !dbg !574
// CHECK:STDOUT:   %.47e.array.index = getelementptr inbounds [3 x i32], ptr %.ecd.a, i32 0, i64 1, !dbg !574
// CHECK:STDOUT:   %.c0e.array.index = getelementptr inbounds [3 x i32], ptr %.ecd.a, i32 0, i64 2, !dbg !574
// CHECK:STDOUT:   store i32 2, ptr %.47e.array.index, align 4, !dbg !574
// CHECK:STDOUT:   store i32 3, ptr %.c0e.array.index, align 4, !dbg !574
// CHECK:STDOUT:   %.ae2.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %c.var, i32 0, i32 1, !dbg !575
// CHECK:STDOUT:   store i32 3, ptr %.ae2.n, align 4, !dbg !575
// CHECK:STDOUT:   %.dcb.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %c.var, i32 0, i32 1, !dbg !577
// CHECK:STDOUT:   %.f19 = load i32, ptr %.dcb.n, align 4, !dbg !577
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %c.var), !dbg !572
// CHECK:STDOUT:   ret i32 %.f19, !dbg !578
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !580 {
// CHECK:STDOUT:   ret void, !dbg !585
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !587 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !591
// CHECK:STDOUT:   ret void, !dbg !592
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !594 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !598
// CHECK:STDOUT:   ret void, !dbg !599
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!549}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !548 = !DIFile(filename: "var_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !549 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !548, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !550 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !548, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !549)
// CHECK:STDOUT: !553 = !DILocation(line: 14, column: 10, scope: !550)
// CHECK:STDOUT: !554 = !DILocation(line: 14, column: 3, scope: !550)
// CHECK:STDOUT: !555 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !548, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !558)
// CHECK:STDOUT: !556 = !DILocalVariable(arg: 1, scope: !555, type: !7)
// CHECK:STDOUT: !557 = !DILocation(line: 9, column: 3, scope: !555)
// CHECK:STDOUT: !558 = !{!556}
// CHECK:STDOUT: !559 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !548, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !562)
// CHECK:STDOUT: !560 = !DILocalVariable(arg: 1, scope: !559, type: !7)
// CHECK:STDOUT: !561 = !DILocation(line: 9, column: 3, scope: !559)
// CHECK:STDOUT: !562 = !{!560}
// CHECK:STDOUT: !563 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !548, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !566)
// CHECK:STDOUT: !564 = !DILocalVariable(arg: 1, scope: !563, type: !7)
// CHECK:STDOUT: !565 = !DILocation(line: 9, column: 3, scope: !563)
// CHECK:STDOUT: !566 = !{!564}
// CHECK:STDOUT: !567 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !548, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !579)
// CHECK:STDOUT: !568 = !DILocalVariable(arg: 1, scope: !567, type: !6)
// CHECK:STDOUT: !572 = !DILocation(line: 9, column: 3, scope: !567)
// CHECK:STDOUT: !574 = !DILocation(line: 9, column: 25, scope: !567)
// CHECK:STDOUT: !575 = !DILocation(line: 9, column: 19, scope: !567)
// CHECK:STDOUT: !577 = !DILocation(line: 10, column: 10, scope: !567)
// CHECK:STDOUT: !578 = !DILocation(line: 10, column: 3, scope: !567)
// CHECK:STDOUT: !579 = !{!568}
// CHECK:STDOUT: !580 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !586)
// CHECK:STDOUT: !581 = !DILocalVariable(arg: 1, scope: !580, type: !6)
// CHECK:STDOUT: !585 = !DILocation(line: 36, column: 1, scope: !580)
// CHECK:STDOUT: !586 = !{!581}
// CHECK:STDOUT: !587 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !593)
// CHECK:STDOUT: !588 = !DILocalVariable(arg: 1, scope: !587, type: !7)
// CHECK:STDOUT: !591 = !DILocation(line: 38, column: 5, scope: !587)
// CHECK:STDOUT: !592 = !DILocation(line: 36, column: 1, scope: !587)
// CHECK:STDOUT: !593 = !{!588}
// CHECK:STDOUT: !594 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !549, retainedNodes: !600)
// CHECK:STDOUT: !595 = !DILocalVariable(arg: 1, scope: !594, type: !7)
// CHECK:STDOUT: !598 = !DILocation(line: 38, column: 5, scope: !594)
// CHECK:STDOUT: !599 = !DILocation(line: 36, column: 1, scope: !594)
// CHECK:STDOUT: !600 = !{!595}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "return_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ [3 x i32], i32 }) %return) #0 !dbg !603 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CM.Main.e5213e63d0e37a17(ptr %return, i32 5), !dbg !606
// CHECK:STDOUT:   ret void, !dbg !607
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CM.Main.e5213e63d0e37a17(ptr sret({ [3 x i32], i32 }) %return, i32 %x) #0 !dbg !608 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.582.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %return, i32 0, i32 0, !dbg !615
// CHECK:STDOUT:   %.87b7.array.index = getelementptr inbounds [3 x i32], ptr %.582.a, i32 0, i64 0, !dbg !614
// CHECK:STDOUT:   %.a8e.array.index = getelementptr inbounds [3 x i32], ptr %.582.a, i32 0, i64 1, !dbg !614
// CHECK:STDOUT:   store i32 %x, ptr %.a8e.array.index, align 4, !dbg !614
// CHECK:STDOUT:   %.3d9.array.index = getelementptr inbounds [3 x i32], ptr %.582.a, i32 0, i64 2, !dbg !614
// CHECK:STDOUT:   store i32 4, ptr %.87b7.array.index, align 4, !dbg !614
// CHECK:STDOUT:   store i32 6, ptr %.3d9.array.index, align 4, !dbg !614
// CHECK:STDOUT:   %.19a.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %return, i32 0, i32 1, !dbg !615
// CHECK:STDOUT:   store i32 3, ptr %.19a.n, align 4, !dbg !615
// CHECK:STDOUT:   ret void, !dbg !616
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!602}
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
// CHECK:STDOUT: !601 = !DIFile(filename: "return_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !602 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !601, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !603 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !601, line: 12, type: !30, spFlags: DISPFlagDefinition, unit: !602)
// CHECK:STDOUT: !606 = !DILocation(line: 13, column: 10, scope: !603)
// CHECK:STDOUT: !607 = !DILocation(line: 13, column: 3, scope: !603)
// CHECK:STDOUT: !608 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !601, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !602, retainedNodes: !617)
// CHECK:STDOUT: !609 = !DILocalVariable(arg: 1, scope: !608, type: !6)
// CHECK:STDOUT: !614 = !DILocation(line: 9, column: 16, scope: !608)
// CHECK:STDOUT: !615 = !DILocation(line: 9, column: 10, scope: !608)
// CHECK:STDOUT: !616 = !DILocation(line: 9, column: 3, scope: !608)
// CHECK:STDOUT: !617 = !{!609}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_struct_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_struct_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !620 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !623
// CHECK:STDOUT:   ret i32 %M.call, !dbg !624
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !625 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !627
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !627
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !627
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !627
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !627
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !627
// CHECK:STDOUT:   ret void, !dbg !627
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !629 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !631
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !631
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !631
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !631
// CHECK:STDOUT:   ret void, !dbg !631
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !633 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !635
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !635
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !635
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !635
// CHECK:STDOUT:   ret void, !dbg !635
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.717124795a559f7c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !637 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.d = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !639
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.d), !dbg !639
// CHECK:STDOUT:   %.loc9_3.4.c = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !639
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %.loc9_3.4.c), !dbg !639
// CHECK:STDOUT:   ret void, !dbg !639
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !641 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !646
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !646
// CHECK:STDOUT:   %.e6a.c = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %s.var, i32 0, i32 0, !dbg !651
// CHECK:STDOUT:   %.87c.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.e6a.c, i32 0, i32 0, !dbg !649
// CHECK:STDOUT:   %.360.array.index = getelementptr inbounds [3 x i32], ptr %.87c.a, i32 0, i64 0, !dbg !648
// CHECK:STDOUT:   store i32 %x, ptr %.360.array.index, align 4, !dbg !648
// CHECK:STDOUT:   %.75e.array.index = getelementptr inbounds [3 x i32], ptr %.87c.a, i32 0, i64 1, !dbg !648
// CHECK:STDOUT:   %.76f.array.index = getelementptr inbounds [3 x i32], ptr %.87c.a, i32 0, i64 2, !dbg !648
// CHECK:STDOUT:   store i32 2, ptr %.75e.array.index, align 4, !dbg !648
// CHECK:STDOUT:   store i32 3, ptr %.76f.array.index, align 4, !dbg !648
// CHECK:STDOUT:   %.5ad.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.e6a.c, i32 0, i32 1, !dbg !649
// CHECK:STDOUT:   store i32 3, ptr %.5ad.n, align 4, !dbg !649
// CHECK:STDOUT:   %.loc9_72.3.d = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %s.var, i32 0, i32 1, !dbg !651
// CHECK:STDOUT:   store i32 %x, ptr %.loc9_72.3.d, align 4, !dbg !651
// CHECK:STDOUT:   %.713.d = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %s.var, i32 0, i32 1, !dbg !653
// CHECK:STDOUT:   %.9c3 = load i32, ptr %.713.d, align 4, !dbg !653
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.cf466dc31bb5a099(ptr %s.var), !dbg !646
// CHECK:STDOUT:   ret i32 %.9c3, !dbg !654
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !656 {
// CHECK:STDOUT:   ret void, !dbg !661
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !663 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !667
// CHECK:STDOUT:   ret void, !dbg !668
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !670 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !674
// CHECK:STDOUT:   ret void, !dbg !675
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.cf466dc31bb5a099(ptr %t) #0 !dbg !677 {
// CHECK:STDOUT:   call void @"_COp.717124795a559f7c:core.SubobjectDestroy.Core"(ptr %t), !dbg !681
// CHECK:STDOUT:   ret void, !dbg !682
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!619}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !618 = !DIFile(filename: "var_struct_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !619 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !618, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !620 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !618, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !619)
// CHECK:STDOUT: !623 = !DILocation(line: 14, column: 10, scope: !620)
// CHECK:STDOUT: !624 = !DILocation(line: 14, column: 3, scope: !620)
// CHECK:STDOUT: !625 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !618, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !628)
// CHECK:STDOUT: !626 = !DILocalVariable(arg: 1, scope: !625, type: !7)
// CHECK:STDOUT: !627 = !DILocation(line: 9, column: 3, scope: !625)
// CHECK:STDOUT: !628 = !{!626}
// CHECK:STDOUT: !629 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !618, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !632)
// CHECK:STDOUT: !630 = !DILocalVariable(arg: 1, scope: !629, type: !7)
// CHECK:STDOUT: !631 = !DILocation(line: 9, column: 3, scope: !629)
// CHECK:STDOUT: !632 = !{!630}
// CHECK:STDOUT: !633 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !618, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !636)
// CHECK:STDOUT: !634 = !DILocalVariable(arg: 1, scope: !633, type: !7)
// CHECK:STDOUT: !635 = !DILocation(line: 9, column: 3, scope: !633)
// CHECK:STDOUT: !636 = !{!634}
// CHECK:STDOUT: !637 = distinct !DISubprogram(name: "Op", linkageName: "_COp.717124795a559f7c:core.SubobjectDestroy.Core", scope: null, file: !618, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !640)
// CHECK:STDOUT: !638 = !DILocalVariable(arg: 1, scope: !637, type: !7)
// CHECK:STDOUT: !639 = !DILocation(line: 9, column: 3, scope: !637)
// CHECK:STDOUT: !640 = !{!638}
// CHECK:STDOUT: !641 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !618, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !655)
// CHECK:STDOUT: !642 = !DILocalVariable(arg: 1, scope: !641, type: !6)
// CHECK:STDOUT: !646 = !DILocation(line: 9, column: 3, scope: !641)
// CHECK:STDOUT: !648 = !DILocation(line: 9, column: 46, scope: !641)
// CHECK:STDOUT: !649 = !DILocation(line: 9, column: 40, scope: !641)
// CHECK:STDOUT: !651 = !DILocation(line: 9, column: 34, scope: !641)
// CHECK:STDOUT: !653 = !DILocation(line: 10, column: 10, scope: !641)
// CHECK:STDOUT: !654 = !DILocation(line: 10, column: 3, scope: !641)
// CHECK:STDOUT: !655 = !{!642}
// CHECK:STDOUT: !656 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !662)
// CHECK:STDOUT: !657 = !DILocalVariable(arg: 1, scope: !656, type: !6)
// CHECK:STDOUT: !661 = !DILocation(line: 36, column: 1, scope: !656)
// CHECK:STDOUT: !662 = !{!657}
// CHECK:STDOUT: !663 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !669)
// CHECK:STDOUT: !664 = !DILocalVariable(arg: 1, scope: !663, type: !7)
// CHECK:STDOUT: !667 = !DILocation(line: 38, column: 5, scope: !663)
// CHECK:STDOUT: !668 = !DILocation(line: 36, column: 1, scope: !663)
// CHECK:STDOUT: !669 = !{!664}
// CHECK:STDOUT: !670 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !676)
// CHECK:STDOUT: !671 = !DILocalVariable(arg: 1, scope: !670, type: !7)
// CHECK:STDOUT: !674 = !DILocation(line: 38, column: 5, scope: !670)
// CHECK:STDOUT: !675 = !DILocation(line: 36, column: 1, scope: !670)
// CHECK:STDOUT: !676 = !{!671}
// CHECK:STDOUT: !677 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.cf466dc31bb5a099", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !619, retainedNodes: !683)
// CHECK:STDOUT: !678 = !DILocalVariable(arg: 1, scope: !677, type: !7)
// CHECK:STDOUT: !681 = !DILocation(line: 38, column: 5, scope: !677)
// CHECK:STDOUT: !682 = !DILocation(line: 36, column: 1, scope: !677)
// CHECK:STDOUT: !683 = !{!678}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_tuple_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_tuple_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !686 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !689
// CHECK:STDOUT:   ret i32 %M.call, !dbg !690
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !691 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !693
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !693
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !693
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !693
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !693
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !693
// CHECK:STDOUT:   ret void, !dbg !693
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !695 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !697
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !697
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !697
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !697
// CHECK:STDOUT:   ret void, !dbg !697
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !699 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !701
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !701
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !701
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !701
// CHECK:STDOUT:   ret void, !dbg !701
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f52c9a9981890fb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !703 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !705
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !705
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !705
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %tuple.elem0.tuple.elem), !dbg !705
// CHECK:STDOUT:   ret void, !dbg !705
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !707 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { { [3 x i32], i32 }, i32 }, align 4, !dbg !712
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !712
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %t.var, i32 0, i32 0, !dbg !717
// CHECK:STDOUT:   %.c8a.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %tuple.elem0.tuple.elem, i32 0, i32 0, !dbg !715
// CHECK:STDOUT:   %.855.array.index = getelementptr inbounds [3 x i32], ptr %.c8a.a, i32 0, i64 0, !dbg !714
// CHECK:STDOUT:   %.441.array.index = getelementptr inbounds [3 x i32], ptr %.c8a.a, i32 0, i64 1, !dbg !714
// CHECK:STDOUT:   %.95e.array.index = getelementptr inbounds [3 x i32], ptr %.c8a.a, i32 0, i64 2, !dbg !714
// CHECK:STDOUT:   store i32 %x, ptr %.95e.array.index, align 4, !dbg !714
// CHECK:STDOUT:   store i32 1, ptr %.855.array.index, align 4, !dbg !714
// CHECK:STDOUT:   store i32 2, ptr %.441.array.index, align 4, !dbg !714
// CHECK:STDOUT:   %.d30.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %tuple.elem0.tuple.elem, i32 0, i32 1, !dbg !715
// CHECK:STDOUT:   store i32 3, ptr %.d30.n, align 4, !dbg !715
// CHECK:STDOUT:   %tuple.elem1.loc9.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %t.var, i32 0, i32 1, !dbg !717
// CHECK:STDOUT:   store i32 %x, ptr %tuple.elem1.loc9.tuple.elem, align 4, !dbg !717
// CHECK:STDOUT:   %tuple.elem1.loc10.tuple.elem = getelementptr inbounds nuw { { [3 x i32], i32 }, i32 }, ptr %t.var, i32 0, i32 1, !dbg !719
// CHECK:STDOUT:   %.loc10 = load i32, ptr %tuple.elem1.loc10.tuple.elem, align 4, !dbg !719
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f73c89ac6c4f0b60(ptr %t.var), !dbg !712
// CHECK:STDOUT:   ret i32 %.loc10, !dbg !720
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !722 {
// CHECK:STDOUT:   ret void, !dbg !727
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !729 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !733
// CHECK:STDOUT:   ret void, !dbg !734
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !736 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !740
// CHECK:STDOUT:   ret void, !dbg !741
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f73c89ac6c4f0b60(ptr %t) #0 !dbg !743 {
// CHECK:STDOUT:   call void @"_COp.6f52c9a9981890fb:core.SubobjectDestroy.Core"(ptr %t), !dbg !747
// CHECK:STDOUT:   ret void, !dbg !748
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3c9880f178514995, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!685}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !684 = !DIFile(filename: "var_tuple_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !685 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !684, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !686 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !684, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !685)
// CHECK:STDOUT: !689 = !DILocation(line: 14, column: 10, scope: !686)
// CHECK:STDOUT: !690 = !DILocation(line: 14, column: 3, scope: !686)
// CHECK:STDOUT: !691 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !684, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !694)
// CHECK:STDOUT: !692 = !DILocalVariable(arg: 1, scope: !691, type: !7)
// CHECK:STDOUT: !693 = !DILocation(line: 9, column: 3, scope: !691)
// CHECK:STDOUT: !694 = !{!692}
// CHECK:STDOUT: !695 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !684, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !698)
// CHECK:STDOUT: !696 = !DILocalVariable(arg: 1, scope: !695, type: !7)
// CHECK:STDOUT: !697 = !DILocation(line: 9, column: 3, scope: !695)
// CHECK:STDOUT: !698 = !{!696}
// CHECK:STDOUT: !699 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !684, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !702)
// CHECK:STDOUT: !700 = !DILocalVariable(arg: 1, scope: !699, type: !7)
// CHECK:STDOUT: !701 = !DILocation(line: 9, column: 3, scope: !699)
// CHECK:STDOUT: !702 = !{!700}
// CHECK:STDOUT: !703 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f52c9a9981890fb:core.SubobjectDestroy.Core", scope: null, file: !684, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !706)
// CHECK:STDOUT: !704 = !DILocalVariable(arg: 1, scope: !703, type: !7)
// CHECK:STDOUT: !705 = !DILocation(line: 9, column: 3, scope: !703)
// CHECK:STDOUT: !706 = !{!704}
// CHECK:STDOUT: !707 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !684, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !721)
// CHECK:STDOUT: !708 = !DILocalVariable(arg: 1, scope: !707, type: !6)
// CHECK:STDOUT: !712 = !DILocation(line: 9, column: 3, scope: !707)
// CHECK:STDOUT: !714 = !DILocation(line: 9, column: 33, scope: !707)
// CHECK:STDOUT: !715 = !DILocation(line: 9, column: 27, scope: !707)
// CHECK:STDOUT: !717 = !DILocation(line: 9, column: 26, scope: !707)
// CHECK:STDOUT: !719 = !DILocation(line: 10, column: 10, scope: !707)
// CHECK:STDOUT: !720 = !DILocation(line: 10, column: 3, scope: !707)
// CHECK:STDOUT: !721 = !{!708}
// CHECK:STDOUT: !722 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !728)
// CHECK:STDOUT: !723 = !DILocalVariable(arg: 1, scope: !722, type: !6)
// CHECK:STDOUT: !727 = !DILocation(line: 36, column: 1, scope: !722)
// CHECK:STDOUT: !728 = !{!723}
// CHECK:STDOUT: !729 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !735)
// CHECK:STDOUT: !730 = !DILocalVariable(arg: 1, scope: !729, type: !7)
// CHECK:STDOUT: !733 = !DILocation(line: 38, column: 5, scope: !729)
// CHECK:STDOUT: !734 = !DILocation(line: 36, column: 1, scope: !729)
// CHECK:STDOUT: !735 = !{!730}
// CHECK:STDOUT: !736 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !742)
// CHECK:STDOUT: !737 = !DILocalVariable(arg: 1, scope: !736, type: !7)
// CHECK:STDOUT: !740 = !DILocation(line: 38, column: 5, scope: !736)
// CHECK:STDOUT: !741 = !DILocation(line: 36, column: 1, scope: !736)
// CHECK:STDOUT: !742 = !{!737}
// CHECK:STDOUT: !743 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f73c89ac6c4f0b60", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !685, retainedNodes: !749)
// CHECK:STDOUT: !744 = !DILocalVariable(arg: 1, scope: !743, type: !7)
// CHECK:STDOUT: !747 = !DILocation(line: 38, column: 5, scope: !743)
// CHECK:STDOUT: !748 = !DILocation(line: 36, column: 1, scope: !743)
// CHECK:STDOUT: !749 = !{!744}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_array_of_class_with_dependent_array_bound.carbon'
// CHECK:STDOUT: source_filename = "var_array_of_class_with_dependent_array_bound.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.dd8 = internal constant [3 x i32] [i32 4, i32 5, i32 6]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !752 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !755
// CHECK:STDOUT:   ret i32 %M.call, !dbg !756
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !757 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 2, !dbg !759
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.array.index), !dbg !759
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 1, !dbg !759
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.array.index), !dbg !759
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [3 x i32], ptr %self, i32 0, i64 0, !dbg !759
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.7.array.index), !dbg !759
// CHECK:STDOUT:   ret void, !dbg !759
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !761 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !763
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !763
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !763
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !763
// CHECK:STDOUT:   ret void, !dbg !763
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !765 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 1, !dbg !767
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.n), !dbg !767
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %self, i32 0, i32 0, !dbg !767
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c9880f178514995(ptr %.loc9_3.4.a), !dbg !767
// CHECK:STDOUT:   ret void, !dbg !767
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f0598c3f7182fb18:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !769 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %self, i32 0, i64 1, !dbg !771
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %.loc9_3.1.array.index), !dbg !771
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %self, i32 0, i64 0, !dbg !771
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %.loc9_3.4.array.index), !dbg !771
// CHECK:STDOUT:   ret void, !dbg !771
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !773 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [2 x { [3 x i32], i32 }], align 4, !dbg !778
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !778
// CHECK:STDOUT:   %.607.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %v.var, i32 0, i64 0, !dbg !784
// CHECK:STDOUT:   %.ee0.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.607.array.index, i32 0, i32 0, !dbg !781
// CHECK:STDOUT:   %.f3c.array.index = getelementptr inbounds [3 x i32], ptr %.ee0.a, i32 0, i64 0, !dbg !780
// CHECK:STDOUT:   store i32 %x, ptr %.f3c.array.index, align 4, !dbg !780
// CHECK:STDOUT:   %.1b4.array.index = getelementptr inbounds [3 x i32], ptr %.ee0.a, i32 0, i64 1, !dbg !780
// CHECK:STDOUT:   %.bfb.array.index = getelementptr inbounds [3 x i32], ptr %.ee0.a, i32 0, i64 2, !dbg !780
// CHECK:STDOUT:   store i32 2, ptr %.1b4.array.index, align 4, !dbg !780
// CHECK:STDOUT:   store i32 3, ptr %.bfb.array.index, align 4, !dbg !780
// CHECK:STDOUT:   %.dcf.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.607.array.index, i32 0, i32 1, !dbg !781
// CHECK:STDOUT:   store i32 3, ptr %.dcf.n, align 4, !dbg !781
// CHECK:STDOUT:   %.fa4.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %v.var, i32 0, i64 1, !dbg !784
// CHECK:STDOUT:   %.34f.a = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.fa4.array.index, i32 0, i32 0, !dbg !783
// CHECK:STDOUT:   %.58b.array.index = getelementptr inbounds [3 x i32], ptr %.34f.a, i32 0, i64 0, !dbg !785
// CHECK:STDOUT:   %.a8f.array.index = getelementptr inbounds [3 x i32], ptr %.34f.a, i32 0, i64 1, !dbg !785
// CHECK:STDOUT:   %.7fa.array.index = getelementptr inbounds [3 x i32], ptr %.34f.a, i32 0, i64 2, !dbg !785
// CHECK:STDOUT:   %.ca5.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.fa4.array.index, i32 0, i32 1, !dbg !783
// CHECK:STDOUT:   store i32 %x, ptr %.ca5.n, align 4, !dbg !783
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.34f.a, ptr align 4 @array.dd8, i64 12, i1 false), !dbg !783
// CHECK:STDOUT:   %.b34.array.index = getelementptr inbounds [2 x { [3 x i32], i32 }], ptr %v.var, i32 0, i32 1, !dbg !787
// CHECK:STDOUT:   %.dd1.n = getelementptr inbounds nuw { [3 x i32], i32 }, ptr %.b34.array.index, i32 0, i32 1, !dbg !787
// CHECK:STDOUT:   %.2a6 = load i32, ptr %.dd1.n, align 4, !dbg !787
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8b96a92e58aca424(ptr %v.var), !dbg !778
// CHECK:STDOUT:   ret i32 %.2a6, !dbg !788
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !790 {
// CHECK:STDOUT:   ret void, !dbg !795
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c9880f178514995(ptr %t) #0 !dbg !797 {
// CHECK:STDOUT:   call void @"_COp.95c1f38708147abd:core.SubobjectDestroy.Core"(ptr %t), !dbg !801
// CHECK:STDOUT:   ret void, !dbg !802
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bce4c96155993aa(ptr %t) #0 !dbg !804 {
// CHECK:STDOUT:   call void @"_COp.f60796d9487b7673:core.SubobjectDestroy.Core"(ptr %t), !dbg !808
// CHECK:STDOUT:   ret void, !dbg !809
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8b96a92e58aca424(ptr %t) #0 !dbg !811 {
// CHECK:STDOUT:   call void @"_COp.f0598c3f7182fb18:core.SubobjectDestroy.Core"(ptr %t), !dbg !815
// CHECK:STDOUT:   ret void, !dbg !816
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!751}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !750 = !DIFile(filename: "var_array_of_class_with_dependent_array_bound.carbon", directory: "")
// CHECK:STDOUT: !751 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !750, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !752 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !750, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !751)
// CHECK:STDOUT: !755 = !DILocation(line: 14, column: 10, scope: !752)
// CHECK:STDOUT: !756 = !DILocation(line: 14, column: 3, scope: !752)
// CHECK:STDOUT: !757 = distinct !DISubprogram(name: "Op", linkageName: "_COp.95c1f38708147abd:core.SubobjectDestroy.Core", scope: null, file: !750, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !760)
// CHECK:STDOUT: !758 = !DILocalVariable(arg: 1, scope: !757, type: !7)
// CHECK:STDOUT: !759 = !DILocation(line: 9, column: 3, scope: !757)
// CHECK:STDOUT: !760 = !{!758}
// CHECK:STDOUT: !761 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a76cd53598ac3bca:core.SubobjectDestroy.Core", scope: null, file: !750, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !764)
// CHECK:STDOUT: !762 = !DILocalVariable(arg: 1, scope: !761, type: !7)
// CHECK:STDOUT: !763 = !DILocation(line: 9, column: 3, scope: !761)
// CHECK:STDOUT: !764 = !{!762}
// CHECK:STDOUT: !765 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f60796d9487b7673:core.SubobjectDestroy.Core", scope: null, file: !750, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !768)
// CHECK:STDOUT: !766 = !DILocalVariable(arg: 1, scope: !765, type: !7)
// CHECK:STDOUT: !767 = !DILocation(line: 9, column: 3, scope: !765)
// CHECK:STDOUT: !768 = !{!766}
// CHECK:STDOUT: !769 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f0598c3f7182fb18:core.SubobjectDestroy.Core", scope: null, file: !750, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !772)
// CHECK:STDOUT: !770 = !DILocalVariable(arg: 1, scope: !769, type: !7)
// CHECK:STDOUT: !771 = !DILocation(line: 9, column: 3, scope: !769)
// CHECK:STDOUT: !772 = !{!770}
// CHECK:STDOUT: !773 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !750, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !789)
// CHECK:STDOUT: !774 = !DILocalVariable(arg: 1, scope: !773, type: !6)
// CHECK:STDOUT: !778 = !DILocation(line: 9, column: 3, scope: !773)
// CHECK:STDOUT: !780 = !DILocation(line: 9, column: 36, scope: !773)
// CHECK:STDOUT: !781 = !DILocation(line: 9, column: 30, scope: !773)
// CHECK:STDOUT: !783 = !DILocation(line: 9, column: 56, scope: !773)
// CHECK:STDOUT: !784 = !DILocation(line: 9, column: 29, scope: !773)
// CHECK:STDOUT: !785 = !DILocation(line: 9, column: 62, scope: !773)
// CHECK:STDOUT: !787 = !DILocation(line: 10, column: 10, scope: !773)
// CHECK:STDOUT: !788 = !DILocation(line: 10, column: 3, scope: !773)
// CHECK:STDOUT: !789 = !{!774}
// CHECK:STDOUT: !790 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !796)
// CHECK:STDOUT: !791 = !DILocalVariable(arg: 1, scope: !790, type: !6)
// CHECK:STDOUT: !795 = !DILocation(line: 36, column: 1, scope: !790)
// CHECK:STDOUT: !796 = !{!791}
// CHECK:STDOUT: !797 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c9880f178514995", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !803)
// CHECK:STDOUT: !798 = !DILocalVariable(arg: 1, scope: !797, type: !7)
// CHECK:STDOUT: !801 = !DILocation(line: 38, column: 5, scope: !797)
// CHECK:STDOUT: !802 = !DILocation(line: 36, column: 1, scope: !797)
// CHECK:STDOUT: !803 = !{!798}
// CHECK:STDOUT: !804 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bce4c96155993aa", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !810)
// CHECK:STDOUT: !805 = !DILocalVariable(arg: 1, scope: !804, type: !7)
// CHECK:STDOUT: !808 = !DILocation(line: 38, column: 5, scope: !804)
// CHECK:STDOUT: !809 = !DILocation(line: 36, column: 1, scope: !804)
// CHECK:STDOUT: !810 = !{!805}
// CHECK:STDOUT: !811 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8b96a92e58aca424", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !751, retainedNodes: !817)
// CHECK:STDOUT: !812 = !DILocalVariable(arg: 1, scope: !811, type: !7)
// CHECK:STDOUT: !815 = !DILocation(line: 38, column: 5, scope: !811)
// CHECK:STDOUT: !816 = !DILocation(line: 36, column: 1, scope: !811)
// CHECK:STDOUT: !817 = !{!812}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_template_value_field.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_template_value_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !820 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %M.call = call i32 @_CM.Main.e5213e63d0e37a17(i32 1), !dbg !823
// CHECK:STDOUT:   ret i32 %M.call, !dbg !824
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CM.Main.e5213e63d0e37a17(i32 %x) #0 !dbg !825 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.232.temp = alloca { i32, i32 }, align 4, !dbg !831
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.232.temp), !dbg !831
// CHECK:STDOUT:   %.4b3.a = getelementptr inbounds nuw { i32, i32 }, ptr %.232.temp, i32 0, i32 0, !dbg !831
// CHECK:STDOUT:   store i32 %x, ptr %.4b3.a, align 4, !dbg !831
// CHECK:STDOUT:   %.8b4.b = getelementptr inbounds nuw { i32, i32 }, ptr %.232.temp, i32 0, i32 1, !dbg !831
// CHECK:STDOUT:   store i32 3, ptr %.8b4.b, align 4, !dbg !831
// CHECK:STDOUT:   %.8c7.a = getelementptr inbounds nuw { i32, i32 }, ptr %.232.temp, i32 0, i32 0, !dbg !834
// CHECK:STDOUT:   %.d40 = load i32, ptr %.8c7.a, align 4, !dbg !834
// CHECK:STDOUT:   ret i32 %.d40, !dbg !835
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!819}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !818 = !DIFile(filename: "let_class_value_with_template_value_field.carbon", directory: "")
// CHECK:STDOUT: !819 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !818, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !820 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !818, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !819)
// CHECK:STDOUT: !823 = !DILocation(line: 14, column: 10, scope: !820)
// CHECK:STDOUT: !824 = !DILocation(line: 14, column: 3, scope: !820)
// CHECK:STDOUT: !825 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main.e5213e63d0e37a17", scope: null, file: !818, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !819, retainedNodes: !836)
// CHECK:STDOUT: !826 = !DILocalVariable(arg: 1, scope: !825, type: !6)
// CHECK:STDOUT: !831 = !DILocation(line: 9, column: 17, scope: !825)
// CHECK:STDOUT: !834 = !DILocation(line: 10, column: 10, scope: !825)
// CHECK:STDOUT: !835 = !DILocation(line: 10, column: 3, scope: !825)
// CHECK:STDOUT: !836 = !{!826}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @Box.val.loc9_29.2 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !839 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main.55456748a8a2eb70(i32 3), !dbg !842
// CHECK:STDOUT:   ret i32 %Get.call, !dbg !843
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Main.55456748a8a2eb70(i32 %x) #0 !dbg !844 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.ac9.temp = alloca { i32, i32 }, align 4, !dbg !849
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.ac9.temp), !dbg !849
// CHECK:STDOUT:   %.edf.item = getelementptr inbounds nuw { i32, i32 }, ptr %.ac9.temp, i32 0, i32 0, !dbg !849
// CHECK:STDOUT:   %.897 = load i32, ptr @Box.val.loc9_29.2, align 4, !dbg !852
// CHECK:STDOUT:   %.340 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.loc9_29.2, i64 4), align 4, !dbg !853
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.897, %.340, !dbg !852
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !854
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!838}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !837 = !DIFile(filename: "let_class_value_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !838 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !837, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !839 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !837, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !838)
// CHECK:STDOUT: !842 = !DILocation(line: 14, column: 10, scope: !839)
// CHECK:STDOUT: !843 = !DILocation(line: 14, column: 3, scope: !839)
// CHECK:STDOUT: !844 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.55456748a8a2eb70", scope: null, file: !837, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !838, retainedNodes: !855)
// CHECK:STDOUT: !845 = !DILocalVariable(arg: 1, scope: !844, type: !6)
// CHECK:STDOUT: !849 = !DILocation(line: 9, column: 19, scope: !844)
// CHECK:STDOUT: !852 = !DILocation(line: 10, column: 10, scope: !844)
// CHECK:STDOUT: !853 = !DILocation(line: 10, column: 19, scope: !844)
// CHECK:STDOUT: !854 = !DILocation(line: 10, column: 3, scope: !844)
// CHECK:STDOUT: !855 = !{!845}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_with_field_default_from_template_value.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_with_field_default_from_template_value.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.408 = internal constant { i32, i32 } { i32 3, i32 5 }
// CHECK:STDOUT: @C.val.408.loc9_21.8 = internal constant { i32, i32 } { i32 3, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !858 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !861
// CHECK:STDOUT:   ret i32 %G.call, !dbg !862
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2508ed710019eba8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !863 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !865
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.1.b), !dbg !865
// CHECK:STDOUT:   %.loc9_21.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !865
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.4.a), !dbg !865
// CHECK:STDOUT:   ret void, !dbg !865
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !867 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.1.b = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !869
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.1.b), !dbg !869
// CHECK:STDOUT:   %.loc9_21.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !869
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_21.4.a), !dbg !869
// CHECK:STDOUT:   ret void, !dbg !869
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !871 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_21.2.temp = alloca { i32, i32 }, align 4, !dbg !874
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_21.2.temp), !dbg !874
// CHECK:STDOUT:   %.loc9_21.3.a = getelementptr inbounds nuw { i32, i32 }, ptr %.loc9_21.2.temp, i32 0, i32 0, !dbg !874
// CHECK:STDOUT:   %.e04.a = getelementptr inbounds nuw { i32, i32 }, ptr %.loc9_21.2.temp, i32 0, i32 0, !dbg !874
// CHECK:STDOUT:   %.loc10_11.2 = load i32, ptr @C.val.408.loc9_21.8, align 4, !dbg !877
// CHECK:STDOUT:   %.loc10_17.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @C.val.408.loc9_21.8, i64 4), align 4, !dbg !878
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_11.2, %.loc10_17.2, !dbg !877
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val.408), !dbg !874
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !879
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !880 {
// CHECK:STDOUT:   ret void, !dbg !885
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !887 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !891
// CHECK:STDOUT:   ret void, !dbg !892
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!857}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !856 = !DIFile(filename: "let_class_value_with_field_default_from_template_value.carbon", directory: "")
// CHECK:STDOUT: !857 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !856, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !858 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !856, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !857)
// CHECK:STDOUT: !861 = !DILocation(line: 14, column: 10, scope: !858)
// CHECK:STDOUT: !862 = !DILocation(line: 14, column: 3, scope: !858)
// CHECK:STDOUT: !863 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2508ed710019eba8:core.SubobjectDestroy.Core", scope: null, file: !856, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !857, retainedNodes: !866)
// CHECK:STDOUT: !864 = !DILocalVariable(arg: 1, scope: !863, type: !7)
// CHECK:STDOUT: !865 = !DILocation(line: 9, column: 14, scope: !863)
// CHECK:STDOUT: !866 = !{!864}
// CHECK:STDOUT: !867 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !856, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !857, retainedNodes: !870)
// CHECK:STDOUT: !868 = !DILocalVariable(arg: 1, scope: !867, type: !7)
// CHECK:STDOUT: !869 = !DILocation(line: 9, column: 14, scope: !867)
// CHECK:STDOUT: !870 = !{!868}
// CHECK:STDOUT: !871 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !856, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !857)
// CHECK:STDOUT: !874 = !DILocation(line: 9, column: 14, scope: !871)
// CHECK:STDOUT: !877 = !DILocation(line: 10, column: 10, scope: !871)
// CHECK:STDOUT: !878 = !DILocation(line: 10, column: 16, scope: !871)
// CHECK:STDOUT: !879 = !DILocation(line: 10, column: 3, scope: !871)
// CHECK:STDOUT: !880 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !857, retainedNodes: !886)
// CHECK:STDOUT: !881 = !DILocalVariable(arg: 1, scope: !880, type: !6)
// CHECK:STDOUT: !885 = !DILocation(line: 36, column: 1, scope: !880)
// CHECK:STDOUT: !886 = !{!881}
// CHECK:STDOUT: !887 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !857, retainedNodes: !893)
// CHECK:STDOUT: !888 = !DILocalVariable(arg: 1, scope: !887, type: !7)
// CHECK:STDOUT: !891 = !DILocation(line: 38, column: 5, scope: !887)
// CHECK:STDOUT: !892 = !DILocation(line: 36, column: 1, scope: !887)
// CHECK:STDOUT: !893 = !{!888}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_associated_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val.loc17_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !896 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !902
// CHECK:STDOUT:   ret i32 %G.call, !dbg !903
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !905 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !907
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !907
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !907
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !907
// CHECK:STDOUT:   ret void, !dbg !907
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !909 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !911
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !911
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !911
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !911
// CHECK:STDOUT:   ret void, !dbg !911
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x) #0 !dbg !913 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !918
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !918
// CHECK:STDOUT:   %.011.item = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 0, !dbg !919
// CHECK:STDOUT:   %.e46.n = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 1, !dbg !919
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !918
// CHECK:STDOUT:   %.2e1.n = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 1, !dbg !921
// CHECK:STDOUT:   %.95b = load i32, ptr %.2e1.n, align 4, !dbg !921
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %b.var), !dbg !918
// CHECK:STDOUT:   ret i32 %.95b, !dbg !922
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !924 {
// CHECK:STDOUT:   ret void, !dbg !929
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %t) #0 !dbg !931 {
// CHECK:STDOUT:   call void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %t), !dbg !935
// CHECK:STDOUT:   ret void, !dbg !936
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!895}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !894 = !DIFile(filename: "var_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !895 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !894, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !896 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !894, line: 21, type: !176, spFlags: DISPFlagDefinition, unit: !895, retainedNodes: !904)
// CHECK:STDOUT: !897 = !DILocalVariable(arg: 1, scope: !896, type: !7)
// CHECK:STDOUT: !902 = !DILocation(line: 22, column: 10, scope: !896)
// CHECK:STDOUT: !903 = !DILocation(line: 22, column: 3, scope: !896)
// CHECK:STDOUT: !904 = !{!897}
// CHECK:STDOUT: !905 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core", scope: null, file: !894, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !895, retainedNodes: !908)
// CHECK:STDOUT: !906 = !DILocalVariable(arg: 1, scope: !905, type: !7)
// CHECK:STDOUT: !907 = !DILocation(line: 17, column: 3, scope: !905)
// CHECK:STDOUT: !908 = !{!906}
// CHECK:STDOUT: !909 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core", scope: null, file: !894, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !895, retainedNodes: !912)
// CHECK:STDOUT: !910 = !DILocalVariable(arg: 1, scope: !909, type: !7)
// CHECK:STDOUT: !911 = !DILocation(line: 17, column: 3, scope: !909)
// CHECK:STDOUT: !912 = !{!910}
// CHECK:STDOUT: !913 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !894, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !895, retainedNodes: !923)
// CHECK:STDOUT: !914 = !DILocalVariable(arg: 1, scope: !913, type: !7)
// CHECK:STDOUT: !918 = !DILocation(line: 17, column: 3, scope: !913)
// CHECK:STDOUT: !919 = !DILocation(line: 17, column: 19, scope: !913)
// CHECK:STDOUT: !921 = !DILocation(line: 18, column: 10, scope: !913)
// CHECK:STDOUT: !922 = !DILocation(line: 18, column: 3, scope: !913)
// CHECK:STDOUT: !923 = !{!914}
// CHECK:STDOUT: !924 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !895, retainedNodes: !930)
// CHECK:STDOUT: !925 = !DILocalVariable(arg: 1, scope: !924, type: !6)
// CHECK:STDOUT: !929 = !DILocation(line: 36, column: 1, scope: !924)
// CHECK:STDOUT: !930 = !{!925}
// CHECK:STDOUT: !931 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a2ad491e30eebf2f", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !895, retainedNodes: !937)
// CHECK:STDOUT: !932 = !DILocalVariable(arg: 1, scope: !931, type: !7)
// CHECK:STDOUT: !935 = !DILocation(line: 38, column: 5, scope: !931)
// CHECK:STDOUT: !936 = !DILocation(line: 36, column: 1, scope: !931)
// CHECK:STDOUT: !937 = !{!932}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return_class_template_associated_field.carbon'
// CHECK:STDOUT: source_filename = "return_class_template_associated_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return, ptr %h) #0 !dbg !940 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Main.882856c67732e28b(ptr %return, ptr %h, i32 4), !dbg !946
// CHECK:STDOUT:   ret void, !dbg !949
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.882856c67732e28b(ptr sret({ i32, i32 }) %return, ptr %x, i32 %y) #0 !dbg !951 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.38b.item = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !959
// CHECK:STDOUT:   store i32 %y, ptr %.38b.item, align 4, !dbg !959
// CHECK:STDOUT:   %.acc.n = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !959
// CHECK:STDOUT:   store i32 5, ptr %.acc.n, align 4, !dbg !959
// CHECK:STDOUT:   ret void, !dbg !960
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!939}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !938 = !DIFile(filename: "return_class_template_associated_field.carbon", directory: "")
// CHECK:STDOUT: !939 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !938, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !940 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !938, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !939, retainedNodes: !950)
// CHECK:STDOUT: !941 = !DILocalVariable(arg: 1, scope: !940, type: !7)
// CHECK:STDOUT: !946 = !DILocation(line: 21, column: 10, scope: !940)
// CHECK:STDOUT: !947 = !{!7, !7, !6}
// CHECK:STDOUT: !948 = !DISubroutineType(types: !947)
// CHECK:STDOUT: !949 = !DILocation(line: 21, column: 3, scope: !940)
// CHECK:STDOUT: !950 = !{!941}
// CHECK:STDOUT: !951 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !938, line: 16, type: !948, spFlags: DISPFlagDefinition, unit: !939, retainedNodes: !961)
// CHECK:STDOUT: !952 = !DILocalVariable(arg: 1, scope: !951, type: !7)
// CHECK:STDOUT: !953 = !DILocalVariable(arg: 2, scope: !951, type: !6)
// CHECK:STDOUT: !959 = !DILocation(line: 17, column: 10, scope: !951)
// CHECK:STDOUT: !960 = !DILocation(line: 17, column: 3, scope: !951)
// CHECK:STDOUT: !961 = !{!952, !953}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_factory_associated_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_factory_associated_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !964 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Box.Main.882856c67732e28b(ptr %return, i32 4), !dbg !967
// CHECK:STDOUT:   ret void, !dbg !968
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.882856c67732e28b(ptr sret({ i32, i32 }) %return, i32 %item) #0 !dbg !969 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.dad.item = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 0, !dbg !975
// CHECK:STDOUT:   store i32 %item, ptr %.dad.item, align 4, !dbg !975
// CHECK:STDOUT:   %.d11.n = getelementptr inbounds nuw { i32, i32 }, ptr %return, i32 0, i32 1, !dbg !975
// CHECK:STDOUT:   store i32 5, ptr %.d11.n, align 4, !dbg !975
// CHECK:STDOUT:   ret void, !dbg !976
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!963}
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
// CHECK:STDOUT: !962 = !DIFile(filename: "class_template_factory_associated_field.carbon", directory: "")
// CHECK:STDOUT: !963 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !962, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !964 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !962, line: 20, type: !30, spFlags: DISPFlagDefinition, unit: !963)
// CHECK:STDOUT: !967 = !DILocation(line: 21, column: 10, scope: !964)
// CHECK:STDOUT: !968 = !DILocation(line: 21, column: 3, scope: !964)
// CHECK:STDOUT: !969 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.882856c67732e28b", scope: null, file: !962, line: 15, type: !36, spFlags: DISPFlagDefinition, unit: !963, retainedNodes: !977)
// CHECK:STDOUT: !970 = !DILocalVariable(arg: 1, scope: !969, type: !6)
// CHECK:STDOUT: !975 = !DILocation(line: 16, column: 12, scope: !969)
// CHECK:STDOUT: !976 = !DILocation(line: 16, column: 5, scope: !969)
// CHECK:STDOUT: !977 = !{!970}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_template_associated_pointer_field.carbon'
// CHECK:STDOUT: source_filename = "class_template_associated_pointer_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h, ptr %p) #0 !dbg !982 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h, ptr %p), !dbg !991
// CHECK:STDOUT:   ret i32 %G.call, !dbg !992
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c7c5f587829da198:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !994 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 1, !dbg !996
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !996
// CHECK:STDOUT:   %.loc17_3.4.p = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 0, !dbg !996
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc17_3.4.p), !dbg !996
// CHECK:STDOUT:   ret void, !dbg !996
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7e8b2aae0019e436:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !998 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 1, !dbg !1000
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1000
// CHECK:STDOUT:   %.loc17_3.4.p = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %self, i32 0, i32 0, !dbg !1000
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc17_3.4.p), !dbg !1000
// CHECK:STDOUT:   ret void, !dbg !1000
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x, ptr %p) #0 !dbg !1002 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca <{ ptr, i32 }>, align 8, !dbg !1009
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !1009
// CHECK:STDOUT:   %.f19.p = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %b.var, i32 0, i32 0, !dbg !1011
// CHECK:STDOUT:   store ptr %p, ptr %.f19.p, align 8, !dbg !1011
// CHECK:STDOUT:   %.1ef.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %b.var, i32 0, i32 1, !dbg !1011
// CHECK:STDOUT:   store i32 5, ptr %.1ef.n, align 4, !dbg !1011
// CHECK:STDOUT:   %.f4f.n = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %b.var, i32 0, i32 1, !dbg !1013
// CHECK:STDOUT:   %.c16 = load i32, ptr %.f4f.n, align 4, !dbg !1013
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d6d6762635e76811(ptr %b.var), !dbg !1009
// CHECK:STDOUT:   ret i32 %.c16, !dbg !1014
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1016 {
// CHECK:STDOUT:   ret void, !dbg !1021
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %t) #0 !dbg !1023 {
// CHECK:STDOUT:   ret void, !dbg !1028
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d6d6762635e76811(ptr %t) #0 !dbg !1030 {
// CHECK:STDOUT:   call void @"_COp.7e8b2aae0019e436:core.SubobjectDestroy.Core"(ptr %t), !dbg !1034
// CHECK:STDOUT:   ret void, !dbg !1035
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4f29d15a20894e9b, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!979}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !173 = !{null, !7}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !978 = !DIFile(filename: "class_template_associated_pointer_field.carbon", directory: "")
// CHECK:STDOUT: !979 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !978, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !980 = !{!6, !7, !7}
// CHECK:STDOUT: !981 = !DISubroutineType(types: !980)
// CHECK:STDOUT: !982 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !978, line: 21, type: !981, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !993)
// CHECK:STDOUT: !983 = !DILocalVariable(arg: 1, scope: !982, type: !7)
// CHECK:STDOUT: !984 = !DILocalVariable(arg: 2, scope: !982, type: !7)
// CHECK:STDOUT: !991 = !DILocation(line: 22, column: 10, scope: !982)
// CHECK:STDOUT: !992 = !DILocation(line: 22, column: 3, scope: !982)
// CHECK:STDOUT: !993 = !{!983, !984}
// CHECK:STDOUT: !994 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c7c5f587829da198:core.SubobjectDestroy.Core", scope: null, file: !978, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !997)
// CHECK:STDOUT: !995 = !DILocalVariable(arg: 1, scope: !994, type: !7)
// CHECK:STDOUT: !996 = !DILocation(line: 17, column: 3, scope: !994)
// CHECK:STDOUT: !997 = !{!995}
// CHECK:STDOUT: !998 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7e8b2aae0019e436:core.SubobjectDestroy.Core", scope: null, file: !978, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !1001)
// CHECK:STDOUT: !999 = !DILocalVariable(arg: 1, scope: !998, type: !7)
// CHECK:STDOUT: !1000 = !DILocation(line: 17, column: 3, scope: !998)
// CHECK:STDOUT: !1001 = !{!999}
// CHECK:STDOUT: !1002 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !978, line: 16, type: !981, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !1015)
// CHECK:STDOUT: !1003 = !DILocalVariable(arg: 1, scope: !1002, type: !7)
// CHECK:STDOUT: !1004 = !DILocalVariable(arg: 2, scope: !1002, type: !7)
// CHECK:STDOUT: !1009 = !DILocation(line: 17, column: 3, scope: !1002)
// CHECK:STDOUT: !1011 = !DILocation(line: 17, column: 22, scope: !1002)
// CHECK:STDOUT: !1013 = !DILocation(line: 18, column: 10, scope: !1002)
// CHECK:STDOUT: !1014 = !DILocation(line: 18, column: 3, scope: !1002)
// CHECK:STDOUT: !1015 = !{!1003, !1004}
// CHECK:STDOUT: !1016 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !1022)
// CHECK:STDOUT: !1017 = !DILocalVariable(arg: 1, scope: !1016, type: !6)
// CHECK:STDOUT: !1021 = !DILocation(line: 36, column: 1, scope: !1016)
// CHECK:STDOUT: !1022 = !{!1017}
// CHECK:STDOUT: !1023 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4f29d15a20894e9b", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !1029)
// CHECK:STDOUT: !1024 = !DILocalVariable(arg: 1, scope: !1023, type: !7)
// CHECK:STDOUT: !1028 = !DILocation(line: 36, column: 1, scope: !1023)
// CHECK:STDOUT: !1029 = !{!1024}
// CHECK:STDOUT: !1030 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d6d6762635e76811", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !979, retainedNodes: !1036)
// CHECK:STDOUT: !1031 = !DILocalVariable(arg: 1, scope: !1030, type: !7)
// CHECK:STDOUT: !1034 = !DILocation(line: 38, column: 5, scope: !1030)
// CHECK:STDOUT: !1035 = !DILocation(line: 36, column: 1, scope: !1030)
// CHECK:STDOUT: !1036 = !{!1031}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_class_template_computed_argument.carbon'
// CHECK:STDOUT: source_filename = "nested_class_template_computed_argument.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val.loc12_3.1 = internal constant { { i32 } } { { i32 } { i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1039 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(), !dbg !1042
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1043
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1044 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1046
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1046
// CHECK:STDOUT:   ret void, !dbg !1046
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1048 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1050
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1050
// CHECK:STDOUT:   ret void, !dbg !1050
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.261148a79c42f5a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1052 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1054
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1054
// CHECK:STDOUT:   ret void, !dbg !1054
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1056 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1058
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1058
// CHECK:STDOUT:   ret void, !dbg !1058
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540() #0 !dbg !1060 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !1063
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !1063
// CHECK:STDOUT:   %.8bf0.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1064
// CHECK:STDOUT:   %.f3b.a = getelementptr inbounds nuw { i32 }, ptr %.8bf0.c, i32 0, i32 0, !dbg !1065
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !1063
// CHECK:STDOUT:   %.099.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1067
// CHECK:STDOUT:   %.4ab.a = getelementptr inbounds nuw { i32 }, ptr %.099.c, i32 0, i32 0, !dbg !1067
// CHECK:STDOUT:   %.341 = load i32, ptr %.4ab.a, align 4, !dbg !1067
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %o.var), !dbg !1063
// CHECK:STDOUT:   ret i32 %.341, !dbg !1068
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1069 {
// CHECK:STDOUT:   ret void, !dbg !1074
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %t) #0 !dbg !1076 {
// CHECK:STDOUT:   call void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1080
// CHECK:STDOUT:   ret void, !dbg !1081
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %t) #0 !dbg !1083 {
// CHECK:STDOUT:   call void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %t), !dbg !1087
// CHECK:STDOUT:   ret void, !dbg !1088
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.794a24d0b06c8187, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1038}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1037 = !DIFile(filename: "nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !1038 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1037, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1039 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1037, line: 16, type: !98, spFlags: DISPFlagDefinition, unit: !1038)
// CHECK:STDOUT: !1042 = !DILocation(line: 17, column: 10, scope: !1039)
// CHECK:STDOUT: !1043 = !DILocation(line: 17, column: 3, scope: !1039)
// CHECK:STDOUT: !1044 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core", scope: null, file: !1037, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1047)
// CHECK:STDOUT: !1045 = !DILocalVariable(arg: 1, scope: !1044, type: !7)
// CHECK:STDOUT: !1046 = !DILocation(line: 12, column: 3, scope: !1044)
// CHECK:STDOUT: !1047 = !{!1045}
// CHECK:STDOUT: !1048 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core", scope: null, file: !1037, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1051)
// CHECK:STDOUT: !1049 = !DILocalVariable(arg: 1, scope: !1048, type: !7)
// CHECK:STDOUT: !1050 = !DILocation(line: 12, column: 3, scope: !1048)
// CHECK:STDOUT: !1051 = !{!1049}
// CHECK:STDOUT: !1052 = distinct !DISubprogram(name: "Op", linkageName: "_COp.261148a79c42f5a2:core.SubobjectDestroy.Core", scope: null, file: !1037, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1055)
// CHECK:STDOUT: !1053 = !DILocalVariable(arg: 1, scope: !1052, type: !7)
// CHECK:STDOUT: !1054 = !DILocation(line: 12, column: 3, scope: !1052)
// CHECK:STDOUT: !1055 = !{!1053}
// CHECK:STDOUT: !1056 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core", scope: null, file: !1037, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1059)
// CHECK:STDOUT: !1057 = !DILocalVariable(arg: 1, scope: !1056, type: !7)
// CHECK:STDOUT: !1058 = !DILocation(line: 12, column: 3, scope: !1056)
// CHECK:STDOUT: !1059 = !{!1057}
// CHECK:STDOUT: !1060 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !1037, line: 11, type: !98, spFlags: DISPFlagDefinition, unit: !1038)
// CHECK:STDOUT: !1063 = !DILocation(line: 12, column: 3, scope: !1060)
// CHECK:STDOUT: !1064 = !DILocation(line: 12, column: 21, scope: !1060)
// CHECK:STDOUT: !1065 = !DILocation(line: 12, column: 27, scope: !1060)
// CHECK:STDOUT: !1067 = !DILocation(line: 13, column: 10, scope: !1060)
// CHECK:STDOUT: !1068 = !DILocation(line: 13, column: 3, scope: !1060)
// CHECK:STDOUT: !1069 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1075)
// CHECK:STDOUT: !1070 = !DILocalVariable(arg: 1, scope: !1069, type: !6)
// CHECK:STDOUT: !1074 = !DILocation(line: 36, column: 1, scope: !1069)
// CHECK:STDOUT: !1075 = !{!1070}
// CHECK:STDOUT: !1076 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.794a24d0b06c8187", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1082)
// CHECK:STDOUT: !1077 = !DILocalVariable(arg: 1, scope: !1076, type: !7)
// CHECK:STDOUT: !1080 = !DILocation(line: 38, column: 5, scope: !1076)
// CHECK:STDOUT: !1081 = !DILocation(line: 36, column: 1, scope: !1076)
// CHECK:STDOUT: !1082 = !{!1077}
// CHECK:STDOUT: !1083 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2be7e388e59d57eb", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1038, retainedNodes: !1089)
// CHECK:STDOUT: !1084 = !DILocalVariable(arg: 1, scope: !1083, type: !7)
// CHECK:STDOUT: !1087 = !DILocation(line: 38, column: 5, scope: !1083)
// CHECK:STDOUT: !1088 = !DILocation(line: 36, column: 1, scope: !1083)
// CHECK:STDOUT: !1089 = !{!1084}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_nested_class_template_computed_argument.carbon'
// CHECK:STDOUT: source_filename = "assign_nested_class_template_computed_argument.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val.loc12_3.1 = internal constant { { i32 } } { { i32 } { i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1092 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.9406548dbddf2540(i32 6), !dbg !1095
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1096
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1097 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1099
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1099
// CHECK:STDOUT:   ret void, !dbg !1099
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.a = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1103
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.1.a), !dbg !1103
// CHECK:STDOUT:   ret void, !dbg !1103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.261148a79c42f5a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1105 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1107
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1107
// CHECK:STDOUT:   ret void, !dbg !1107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.c = getelementptr inbounds nuw { { i32 } }, ptr %self, i32 0, i32 0, !dbg !1111
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %.loc12_3.1.c), !dbg !1111
// CHECK:STDOUT:   ret void, !dbg !1111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.9406548dbddf2540(i32 %x) #0 !dbg !1113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { i32 } }, align 4, !dbg !1118
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !1118
// CHECK:STDOUT:   %.8bf0.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1119
// CHECK:STDOUT:   %.f3b.a = getelementptr inbounds nuw { i32 }, ptr %.8bf0.c, i32 0, i32 0, !dbg !1120
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %o.var, ptr align 4 @Outer.val.loc12_3.1, i64 4, i1 false), !dbg !1118
// CHECK:STDOUT:   %.099f45.2.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1125
// CHECK:STDOUT:   %.e45.a = getelementptr inbounds nuw { i32 }, ptr %.099f45.2.c, i32 0, i32 0, !dbg !1124
// CHECK:STDOUT:   store i32 %x, ptr %.e45.a, align 4, !dbg !1124
// CHECK:STDOUT:   %.099f45.1.c = getelementptr inbounds nuw { { i32 } }, ptr %o.var, i32 0, i32 0, !dbg !1126
// CHECK:STDOUT:   %.4ab.a = getelementptr inbounds nuw { i32 }, ptr %.099f45.1.c, i32 0, i32 0, !dbg !1126
// CHECK:STDOUT:   %.341 = load i32, ptr %.4ab.a, align 4, !dbg !1126
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %o.var), !dbg !1118
// CHECK:STDOUT:   ret i32 %.341, !dbg !1127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1129 {
// CHECK:STDOUT:   ret void, !dbg !1134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.794a24d0b06c8187(ptr %t) #0 !dbg !1136 {
// CHECK:STDOUT:   call void @"_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1140
// CHECK:STDOUT:   ret void, !dbg !1141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2be7e388e59d57eb(ptr %t) #0 !dbg !1143 {
// CHECK:STDOUT:   call void @"_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core"(ptr %t), !dbg !1147
// CHECK:STDOUT:   ret void, !dbg !1148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.794a24d0b06c8187, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1091}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1090 = !DIFile(filename: "assign_nested_class_template_computed_argument.carbon", directory: "")
// CHECK:STDOUT: !1091 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1090, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1092 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1090, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !1091)
// CHECK:STDOUT: !1095 = !DILocation(line: 18, column: 10, scope: !1092)
// CHECK:STDOUT: !1096 = !DILocation(line: 18, column: 3, scope: !1092)
// CHECK:STDOUT: !1097 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15e9ca085e5fab32:core.SubobjectDestroy.Core", scope: null, file: !1090, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1100)
// CHECK:STDOUT: !1098 = !DILocalVariable(arg: 1, scope: !1097, type: !7)
// CHECK:STDOUT: !1099 = !DILocation(line: 12, column: 3, scope: !1097)
// CHECK:STDOUT: !1100 = !{!1098}
// CHECK:STDOUT: !1101 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6e5810ae2f96dd3f:core.SubobjectDestroy.Core", scope: null, file: !1090, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1104)
// CHECK:STDOUT: !1102 = !DILocalVariable(arg: 1, scope: !1101, type: !7)
// CHECK:STDOUT: !1103 = !DILocation(line: 12, column: 3, scope: !1101)
// CHECK:STDOUT: !1104 = !{!1102}
// CHECK:STDOUT: !1105 = distinct !DISubprogram(name: "Op", linkageName: "_COp.261148a79c42f5a2:core.SubobjectDestroy.Core", scope: null, file: !1090, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1108)
// CHECK:STDOUT: !1106 = !DILocalVariable(arg: 1, scope: !1105, type: !7)
// CHECK:STDOUT: !1107 = !DILocation(line: 12, column: 3, scope: !1105)
// CHECK:STDOUT: !1108 = !{!1106}
// CHECK:STDOUT: !1109 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5ad9b3330fc7b8a7:core.SubobjectDestroy.Core", scope: null, file: !1090, line: 12, type: !174, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1112)
// CHECK:STDOUT: !1110 = !DILocalVariable(arg: 1, scope: !1109, type: !7)
// CHECK:STDOUT: !1111 = !DILocation(line: 12, column: 3, scope: !1109)
// CHECK:STDOUT: !1112 = !{!1110}
// CHECK:STDOUT: !1113 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.9406548dbddf2540", scope: null, file: !1090, line: 11, type: !104, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1128)
// CHECK:STDOUT: !1114 = !DILocalVariable(arg: 1, scope: !1113, type: !6)
// CHECK:STDOUT: !1118 = !DILocation(line: 12, column: 3, scope: !1113)
// CHECK:STDOUT: !1119 = !DILocation(line: 12, column: 21, scope: !1113)
// CHECK:STDOUT: !1120 = !DILocation(line: 12, column: 27, scope: !1113)
// CHECK:STDOUT: !1124 = !DILocation(line: 13, column: 13, scope: !1113)
// CHECK:STDOUT: !1125 = !DILocation(line: 13, column: 7, scope: !1113)
// CHECK:STDOUT: !1126 = !DILocation(line: 14, column: 10, scope: !1113)
// CHECK:STDOUT: !1127 = !DILocation(line: 14, column: 3, scope: !1113)
// CHECK:STDOUT: !1128 = !{!1114}
// CHECK:STDOUT: !1129 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1135)
// CHECK:STDOUT: !1130 = !DILocalVariable(arg: 1, scope: !1129, type: !6)
// CHECK:STDOUT: !1134 = !DILocation(line: 36, column: 1, scope: !1129)
// CHECK:STDOUT: !1135 = !{!1130}
// CHECK:STDOUT: !1136 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.794a24d0b06c8187", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1142)
// CHECK:STDOUT: !1137 = !DILocalVariable(arg: 1, scope: !1136, type: !7)
// CHECK:STDOUT: !1140 = !DILocation(line: 38, column: 5, scope: !1136)
// CHECK:STDOUT: !1141 = !DILocation(line: 36, column: 1, scope: !1136)
// CHECK:STDOUT: !1142 = !{!1137}
// CHECK:STDOUT: !1143 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2be7e388e59d57eb", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1091, retainedNodes: !1149)
// CHECK:STDOUT: !1144 = !DILocalVariable(arg: 1, scope: !1143, type: !7)
// CHECK:STDOUT: !1147 = !DILocation(line: 38, column: 5, scope: !1143)
// CHECK:STDOUT: !1148 = !DILocation(line: 36, column: 1, scope: !1143)
// CHECK:STDOUT: !1149 = !{!1144}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_field_of_class_of_associated_pointer.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_field_of_class_of_associated_pointer.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc21_3.1 = internal constant { { i32 }, i32 } { { i32 } { i32 1 }, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1152 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1158
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1161 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1163
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1163
// CHECK:STDOUT:   ret void, !dbg !1163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.423e9609729764a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1165 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1167
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1167
// CHECK:STDOUT:   ret void, !dbg !1167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c353d39d13a3b1dc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1169 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1171
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1171
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1171
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba268610cde9a2fd(ptr %.loc21_3.4.c), !dbg !1171
// CHECK:STDOUT:   ret void, !dbg !1171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1173 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1175
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1175
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1175
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba268610cde9a2fd(ptr %.loc21_3.4.c), !dbg !1175
// CHECK:STDOUT:   ret void, !dbg !1175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %t) #0 !dbg !1177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !1182
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !1182
// CHECK:STDOUT:   %.be5.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1183
// CHECK:STDOUT:   %.e54.x = getelementptr inbounds nuw { i32 }, ptr %.be5.c, i32 0, i32 0, !dbg !1184
// CHECK:STDOUT:   %.ef0.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1183
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !1182
// CHECK:STDOUT:   %.d10.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1186
// CHECK:STDOUT:   %.c09.x = getelementptr inbounds nuw { i32 }, ptr %.d10.c, i32 0, i32 0, !dbg !1186
// CHECK:STDOUT:   %.72b.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1187
// CHECK:STDOUT:   %.bbe = load i32, ptr %.c09.x, align 4, !dbg !1186
// CHECK:STDOUT:   %.624 = load i32, ptr %.72b.k, align 4, !dbg !1187
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.bbe, %.624, !dbg !1186
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %d.var), !dbg !1182
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1190 {
// CHECK:STDOUT:   ret void, !dbg !1195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ba268610cde9a2fd(ptr %t) #0 !dbg !1197 {
// CHECK:STDOUT:   call void @"_COp.423e9609729764a2:core.SubobjectDestroy.Core"(ptr %t), !dbg !1201
// CHECK:STDOUT:   ret void, !dbg !1202
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %t) #0 !dbg !1204 {
// CHECK:STDOUT:   call void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !1208
// CHECK:STDOUT:   ret void, !dbg !1209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ba268610cde9a2fd, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1151}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1150 = !DIFile(filename: "var_class_template_field_of_class_of_associated_pointer.carbon", directory: "")
// CHECK:STDOUT: !1151 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1150, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1152 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1150, line: 25, type: !176, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1160)
// CHECK:STDOUT: !1153 = !DILocalVariable(arg: 1, scope: !1152, type: !7)
// CHECK:STDOUT: !1158 = !DILocation(line: 26, column: 10, scope: !1152)
// CHECK:STDOUT: !1159 = !DILocation(line: 26, column: 3, scope: !1152)
// CHECK:STDOUT: !1160 = !{!1153}
// CHECK:STDOUT: !1161 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !1150, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1164)
// CHECK:STDOUT: !1162 = !DILocalVariable(arg: 1, scope: !1161, type: !7)
// CHECK:STDOUT: !1163 = !DILocation(line: 21, column: 3, scope: !1161)
// CHECK:STDOUT: !1164 = !{!1162}
// CHECK:STDOUT: !1165 = distinct !DISubprogram(name: "Op", linkageName: "_COp.423e9609729764a2:core.SubobjectDestroy.Core", scope: null, file: !1150, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1168)
// CHECK:STDOUT: !1166 = !DILocalVariable(arg: 1, scope: !1165, type: !7)
// CHECK:STDOUT: !1167 = !DILocation(line: 21, column: 3, scope: !1165)
// CHECK:STDOUT: !1168 = !{!1166}
// CHECK:STDOUT: !1169 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c353d39d13a3b1dc:core.SubobjectDestroy.Core", scope: null, file: !1150, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1172)
// CHECK:STDOUT: !1170 = !DILocalVariable(arg: 1, scope: !1169, type: !7)
// CHECK:STDOUT: !1171 = !DILocation(line: 21, column: 3, scope: !1169)
// CHECK:STDOUT: !1172 = !{!1170}
// CHECK:STDOUT: !1173 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core", scope: null, file: !1150, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1176)
// CHECK:STDOUT: !1174 = !DILocalVariable(arg: 1, scope: !1173, type: !7)
// CHECK:STDOUT: !1175 = !DILocation(line: 21, column: 3, scope: !1173)
// CHECK:STDOUT: !1176 = !{!1174}
// CHECK:STDOUT: !1177 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1150, line: 20, type: !176, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1189)
// CHECK:STDOUT: !1178 = !DILocalVariable(arg: 1, scope: !1177, type: !7)
// CHECK:STDOUT: !1182 = !DILocation(line: 21, column: 3, scope: !1177)
// CHECK:STDOUT: !1183 = !DILocation(line: 21, column: 17, scope: !1177)
// CHECK:STDOUT: !1184 = !DILocation(line: 21, column: 23, scope: !1177)
// CHECK:STDOUT: !1186 = !DILocation(line: 22, column: 10, scope: !1177)
// CHECK:STDOUT: !1187 = !DILocation(line: 22, column: 18, scope: !1177)
// CHECK:STDOUT: !1188 = !DILocation(line: 22, column: 3, scope: !1177)
// CHECK:STDOUT: !1189 = !{!1178}
// CHECK:STDOUT: !1190 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1196)
// CHECK:STDOUT: !1191 = !DILocalVariable(arg: 1, scope: !1190, type: !6)
// CHECK:STDOUT: !1195 = !DILocation(line: 36, column: 1, scope: !1190)
// CHECK:STDOUT: !1196 = !{!1191}
// CHECK:STDOUT: !1197 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ba268610cde9a2fd", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1203)
// CHECK:STDOUT: !1198 = !DILocalVariable(arg: 1, scope: !1197, type: !7)
// CHECK:STDOUT: !1201 = !DILocation(line: 38, column: 5, scope: !1197)
// CHECK:STDOUT: !1202 = !DILocation(line: 36, column: 1, scope: !1197)
// CHECK:STDOUT: !1203 = !{!1198}
// CHECK:STDOUT: !1204 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8c0947e82998c44a", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1151, retainedNodes: !1210)
// CHECK:STDOUT: !1205 = !DILocalVariable(arg: 1, scope: !1204, type: !7)
// CHECK:STDOUT: !1208 = !DILocation(line: 38, column: 5, scope: !1204)
// CHECK:STDOUT: !1209 = !DILocation(line: 36, column: 1, scope: !1204)
// CHECK:STDOUT: !1210 = !{!1205}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_field_of_class_of_associated_struct.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_field_of_class_of_associated_struct.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc21_3.1 = internal constant { { i32 }, i32 } { { i32 } { i32 1 }, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1213 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1219
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1220
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1224
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1224
// CHECK:STDOUT:   ret void, !dbg !1224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.401fa91c9e5495e9:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1226 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !1228
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.x), !dbg !1228
// CHECK:STDOUT:   ret void, !dbg !1228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.70b6dcf4b154e641:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1230 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1232
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1232
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1232
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fcfdf97741f8eaf7(ptr %.loc21_3.4.c), !dbg !1232
// CHECK:STDOUT:   ret void, !dbg !1232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_3.1.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !1236
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc21_3.1.k), !dbg !1236
// CHECK:STDOUT:   %.loc21_3.4.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !1236
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fcfdf97741f8eaf7(ptr %.loc21_3.4.c), !dbg !1236
// CHECK:STDOUT:   ret void, !dbg !1236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %t) #0 !dbg !1238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { i32 }, i32 }, align 4, !dbg !1243
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !1243
// CHECK:STDOUT:   %.889.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1244
// CHECK:STDOUT:   %.907.x = getelementptr inbounds nuw { i32 }, ptr %.889.c, i32 0, i32 0, !dbg !1245
// CHECK:STDOUT:   %.ef0.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1244
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc21_3.1, i64 8, i1 false), !dbg !1243
// CHECK:STDOUT:   %.44d.c = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1247
// CHECK:STDOUT:   %.bcb.x = getelementptr inbounds nuw { i32 }, ptr %.44d.c, i32 0, i32 0, !dbg !1247
// CHECK:STDOUT:   %.72b.k = getelementptr inbounds nuw { { i32 }, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1248
// CHECK:STDOUT:   %.bc9 = load i32, ptr %.bcb.x, align 4, !dbg !1247
// CHECK:STDOUT:   %.624 = load i32, ptr %.72b.k, align 4, !dbg !1248
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.bc9, %.624, !dbg !1247
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %d.var), !dbg !1243
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1249
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1251 {
// CHECK:STDOUT:   ret void, !dbg !1256
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fcfdf97741f8eaf7(ptr %t) #0 !dbg !1258 {
// CHECK:STDOUT:   call void @"_COp.401fa91c9e5495e9:core.SubobjectDestroy.Core"(ptr %t), !dbg !1262
// CHECK:STDOUT:   ret void, !dbg !1263
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8c0947e82998c44a(ptr %t) #0 !dbg !1265 {
// CHECK:STDOUT:   call void @"_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !1269
// CHECK:STDOUT:   ret void, !dbg !1270
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.fcfdf97741f8eaf7, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1212}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1211 = !DIFile(filename: "var_class_template_field_of_class_of_associated_struct.carbon", directory: "")
// CHECK:STDOUT: !1212 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1211, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1213 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1211, line: 25, type: !176, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1221)
// CHECK:STDOUT: !1214 = !DILocalVariable(arg: 1, scope: !1213, type: !7)
// CHECK:STDOUT: !1219 = !DILocation(line: 26, column: 10, scope: !1213)
// CHECK:STDOUT: !1220 = !DILocation(line: 26, column: 3, scope: !1213)
// CHECK:STDOUT: !1221 = !{!1214}
// CHECK:STDOUT: !1222 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !1211, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1225)
// CHECK:STDOUT: !1223 = !DILocalVariable(arg: 1, scope: !1222, type: !7)
// CHECK:STDOUT: !1224 = !DILocation(line: 21, column: 3, scope: !1222)
// CHECK:STDOUT: !1225 = !{!1223}
// CHECK:STDOUT: !1226 = distinct !DISubprogram(name: "Op", linkageName: "_COp.401fa91c9e5495e9:core.SubobjectDestroy.Core", scope: null, file: !1211, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1229)
// CHECK:STDOUT: !1227 = !DILocalVariable(arg: 1, scope: !1226, type: !7)
// CHECK:STDOUT: !1228 = !DILocation(line: 21, column: 3, scope: !1226)
// CHECK:STDOUT: !1229 = !{!1227}
// CHECK:STDOUT: !1230 = distinct !DISubprogram(name: "Op", linkageName: "_COp.70b6dcf4b154e641:core.SubobjectDestroy.Core", scope: null, file: !1211, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1233)
// CHECK:STDOUT: !1231 = !DILocalVariable(arg: 1, scope: !1230, type: !7)
// CHECK:STDOUT: !1232 = !DILocation(line: 21, column: 3, scope: !1230)
// CHECK:STDOUT: !1233 = !{!1231}
// CHECK:STDOUT: !1234 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f7ccf95ec07ce1eb:core.SubobjectDestroy.Core", scope: null, file: !1211, line: 21, type: !174, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1237)
// CHECK:STDOUT: !1235 = !DILocalVariable(arg: 1, scope: !1234, type: !7)
// CHECK:STDOUT: !1236 = !DILocation(line: 21, column: 3, scope: !1234)
// CHECK:STDOUT: !1237 = !{!1235}
// CHECK:STDOUT: !1238 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1211, line: 20, type: !176, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1250)
// CHECK:STDOUT: !1239 = !DILocalVariable(arg: 1, scope: !1238, type: !7)
// CHECK:STDOUT: !1243 = !DILocation(line: 21, column: 3, scope: !1238)
// CHECK:STDOUT: !1244 = !DILocation(line: 21, column: 17, scope: !1238)
// CHECK:STDOUT: !1245 = !DILocation(line: 21, column: 23, scope: !1238)
// CHECK:STDOUT: !1247 = !DILocation(line: 22, column: 10, scope: !1238)
// CHECK:STDOUT: !1248 = !DILocation(line: 22, column: 18, scope: !1238)
// CHECK:STDOUT: !1249 = !DILocation(line: 22, column: 3, scope: !1238)
// CHECK:STDOUT: !1250 = !{!1239}
// CHECK:STDOUT: !1251 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1257)
// CHECK:STDOUT: !1252 = !DILocalVariable(arg: 1, scope: !1251, type: !6)
// CHECK:STDOUT: !1256 = !DILocation(line: 36, column: 1, scope: !1251)
// CHECK:STDOUT: !1257 = !{!1252}
// CHECK:STDOUT: !1258 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fcfdf97741f8eaf7", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1264)
// CHECK:STDOUT: !1259 = !DILocalVariable(arg: 1, scope: !1258, type: !7)
// CHECK:STDOUT: !1262 = !DILocation(line: 38, column: 5, scope: !1258)
// CHECK:STDOUT: !1263 = !DILocation(line: 36, column: 1, scope: !1258)
// CHECK:STDOUT: !1264 = !{!1259}
// CHECK:STDOUT: !1265 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8c0947e82998c44a", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1212, retainedNodes: !1271)
// CHECK:STDOUT: !1266 = !DILocalVariable(arg: 1, scope: !1265, type: !7)
// CHECK:STDOUT: !1269 = !DILocation(line: 38, column: 5, scope: !1265)
// CHECK:STDOUT: !1270 = !DILocation(line: 36, column: 1, scope: !1265)
// CHECK:STDOUT: !1271 = !{!1266}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_literal_with_associated_field_default.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_literal_with_associated_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val.loc17_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1274 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1280
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1283 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1285
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1285
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1285
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !1285
// CHECK:STDOUT:   ret void, !dbg !1285
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1287 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1289
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !1289
// CHECK:STDOUT:   %.loc17_3.4.item = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1289
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.4.item), !dbg !1289
// CHECK:STDOUT:   ret void, !dbg !1289
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x) #0 !dbg !1291 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i32, i32 }, align 4, !dbg !1296
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !1296
// CHECK:STDOUT:   %.011.item = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 0, !dbg !1297
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %b.var, ptr align 4 @Box.val.loc17_3.1, i64 8, i1 false), !dbg !1296
// CHECK:STDOUT:   %.2e1.n = getelementptr inbounds nuw { i32, i32 }, ptr %b.var, i32 0, i32 1, !dbg !1299
// CHECK:STDOUT:   %.e83 = load i32, ptr %.2e1.n, align 4, !dbg !1299
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %b.var), !dbg !1296
// CHECK:STDOUT:   ret i32 %.e83, !dbg !1300
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1302 {
// CHECK:STDOUT:   ret void, !dbg !1307
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a2ad491e30eebf2f(ptr %t) #0 !dbg !1309 {
// CHECK:STDOUT:   call void @"_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core"(ptr %t), !dbg !1313
// CHECK:STDOUT:   ret void, !dbg !1314
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1273}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1272 = !DIFile(filename: "var_class_template_literal_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !1273 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1272, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1274 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1272, line: 21, type: !176, spFlags: DISPFlagDefinition, unit: !1273, retainedNodes: !1282)
// CHECK:STDOUT: !1275 = !DILocalVariable(arg: 1, scope: !1274, type: !7)
// CHECK:STDOUT: !1280 = !DILocation(line: 22, column: 10, scope: !1274)
// CHECK:STDOUT: !1281 = !DILocation(line: 22, column: 3, scope: !1274)
// CHECK:STDOUT: !1282 = !{!1275}
// CHECK:STDOUT: !1283 = distinct !DISubprogram(name: "Op", linkageName: "_COp.15b16a5f6065ef2a:core.SubobjectDestroy.Core", scope: null, file: !1272, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !1273, retainedNodes: !1286)
// CHECK:STDOUT: !1284 = !DILocalVariable(arg: 1, scope: !1283, type: !7)
// CHECK:STDOUT: !1285 = !DILocation(line: 17, column: 3, scope: !1283)
// CHECK:STDOUT: !1286 = !{!1284}
// CHECK:STDOUT: !1287 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2d9d2f32d64eec9f:core.SubobjectDestroy.Core", scope: null, file: !1272, line: 17, type: !174, spFlags: DISPFlagDefinition, unit: !1273, retainedNodes: !1290)
// CHECK:STDOUT: !1288 = !DILocalVariable(arg: 1, scope: !1287, type: !7)
// CHECK:STDOUT: !1289 = !DILocation(line: 17, column: 3, scope: !1287)
// CHECK:STDOUT: !1290 = !{!1288}
// CHECK:STDOUT: !1291 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1272, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !1273, retainedNodes: !1301)
// CHECK:STDOUT: !1292 = !DILocalVariable(arg: 1, scope: !1291, type: !7)
// CHECK:STDOUT: !1296 = !DILocation(line: 17, column: 3, scope: !1291)
// CHECK:STDOUT: !1297 = !DILocation(line: 17, column: 19, scope: !1291)
// CHECK:STDOUT: !1299 = !DILocation(line: 18, column: 10, scope: !1291)
// CHECK:STDOUT: !1300 = !DILocation(line: 18, column: 3, scope: !1291)
// CHECK:STDOUT: !1301 = !{!1292}
// CHECK:STDOUT: !1302 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !1273, retainedNodes: !1308)
// CHECK:STDOUT: !1303 = !DILocalVariable(arg: 1, scope: !1302, type: !6)
// CHECK:STDOUT: !1307 = !DILocation(line: 36, column: 1, scope: !1302)
// CHECK:STDOUT: !1308 = !{!1303}
// CHECK:STDOUT: !1309 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a2ad491e30eebf2f", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1273, retainedNodes: !1315)
// CHECK:STDOUT: !1310 = !DILocalVariable(arg: 1, scope: !1309, type: !7)
// CHECK:STDOUT: !1313 = !DILocation(line: 38, column: 5, scope: !1309)
// CHECK:STDOUT: !1314 = !DILocation(line: 36, column: 1, scope: !1309)
// CHECK:STDOUT: !1315 = !{!1310}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_associated_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_associated_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Box.val = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @Box.val.loc17_29.2 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %h) #0 !dbg !1318 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.882856c67732e28b(ptr %h), !dbg !1324
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.882856c67732e28b(ptr %x) #0 !dbg !1327 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.75b.temp = alloca { i32, i32 }, align 4, !dbg !1332
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.75b.temp), !dbg !1332
// CHECK:STDOUT:   %.871.item = getelementptr inbounds nuw { i32, i32 }, ptr %.75b.temp, i32 0, i32 0, !dbg !1332
// CHECK:STDOUT:   %.203 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Box.val.loc17_29.2, i64 4), align 4, !dbg !1335
// CHECK:STDOUT:   ret i32 %.203, !dbg !1336
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1317}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !175 = !{!6, !7}
// CHECK:STDOUT: !176 = !DISubroutineType(types: !175)
// CHECK:STDOUT: !1316 = !DIFile(filename: "let_class_template_value_with_associated_field_default.carbon", directory: "")
// CHECK:STDOUT: !1317 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1316, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1318 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1316, line: 21, type: !176, spFlags: DISPFlagDefinition, unit: !1317, retainedNodes: !1326)
// CHECK:STDOUT: !1319 = !DILocalVariable(arg: 1, scope: !1318, type: !7)
// CHECK:STDOUT: !1324 = !DILocation(line: 22, column: 10, scope: !1318)
// CHECK:STDOUT: !1325 = !DILocation(line: 22, column: 3, scope: !1318)
// CHECK:STDOUT: !1326 = !{!1319}
// CHECK:STDOUT: !1327 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.882856c67732e28b", scope: null, file: !1316, line: 16, type: !176, spFlags: DISPFlagDefinition, unit: !1317, retainedNodes: !1337)
// CHECK:STDOUT: !1328 = !DILocalVariable(arg: 1, scope: !1327, type: !7)
// CHECK:STDOUT: !1332 = !DILocation(line: 17, column: 19, scope: !1327)
// CHECK:STDOUT: !1335 = !DILocation(line: 18, column: 10, scope: !1327)
// CHECK:STDOUT: !1336 = !DILocation(line: 18, column: 3, scope: !1327)
// CHECK:STDOUT: !1337 = !{!1328}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_class_template_literal_with_produced_field_default.carbon'
// CHECK:STDOUT: source_filename = "var_class_template_literal_with_produced_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc9_3.1 = internal constant { i32, i32 } { i32 4, i32 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1340 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !1343
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1344
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1345 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.k), !dbg !1347
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !1347
// CHECK:STDOUT:   ret void, !dbg !1347
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.148989919c5cf6af:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !1349 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.k = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !1351
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.1.k), !dbg !1351
// CHECK:STDOUT:   %.loc9_3.4.a = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !1351
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.a), !dbg !1351
// CHECK:STDOUT:   ret void, !dbg !1351
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !1353 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { i32, i32 }, align 4, !dbg !1356
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !1356
// CHECK:STDOUT:   %.c0e.a = getelementptr inbounds nuw { i32, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1357
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %d.var, ptr align 4 @D.val.loc9_3.1, i64 8, i1 false), !dbg !1356
// CHECK:STDOUT:   %.2cd.a = getelementptr inbounds nuw { i32, i32 }, ptr %d.var, i32 0, i32 0, !dbg !1359
// CHECK:STDOUT:   %.7ab.k = getelementptr inbounds nuw { i32, i32 }, ptr %d.var, i32 0, i32 1, !dbg !1360
// CHECK:STDOUT:   %.1e4 = load i32, ptr %.2cd.a, align 4, !dbg !1359
// CHECK:STDOUT:   %.bc3 = load i32, ptr %.7ab.k, align 4, !dbg !1360
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.055 = add i32 %.1e4, %.bc3, !dbg !1359
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.35956cb915572b52(ptr %d.var), !dbg !1356
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.055, !dbg !1361
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !1362 {
// CHECK:STDOUT:   ret void, !dbg !1367
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.35956cb915572b52(ptr %t) #0 !dbg !1369 {
// CHECK:STDOUT:   call void @"_COp.148989919c5cf6af:core.SubobjectDestroy.Core"(ptr %t), !dbg !1373
// CHECK:STDOUT:   ret void, !dbg !1374
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1339}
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
// CHECK:STDOUT: !203 = !{null, !6}
// CHECK:STDOUT: !204 = !DISubroutineType(types: !203)
// CHECK:STDOUT: !220 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !1338 = !DIFile(filename: "var_class_template_literal_with_produced_field_default.carbon", directory: "")
// CHECK:STDOUT: !1339 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1338, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1340 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1338, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1339)
// CHECK:STDOUT: !1343 = !DILocation(line: 14, column: 10, scope: !1340)
// CHECK:STDOUT: !1344 = !DILocation(line: 14, column: 3, scope: !1340)
// CHECK:STDOUT: !1345 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3ded5c475ad7274e:core.SubobjectDestroy.Core", scope: null, file: !1338, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !1339, retainedNodes: !1348)
// CHECK:STDOUT: !1346 = !DILocalVariable(arg: 1, scope: !1345, type: !7)
// CHECK:STDOUT: !1347 = !DILocation(line: 9, column: 3, scope: !1345)
// CHECK:STDOUT: !1348 = !{!1346}
// CHECK:STDOUT: !1349 = distinct !DISubprogram(name: "Op", linkageName: "_COp.148989919c5cf6af:core.SubobjectDestroy.Core", scope: null, file: !1338, line: 9, type: !174, spFlags: DISPFlagDefinition, unit: !1339, retainedNodes: !1352)
// CHECK:STDOUT: !1350 = !DILocalVariable(arg: 1, scope: !1349, type: !7)
// CHECK:STDOUT: !1351 = !DILocation(line: 9, column: 3, scope: !1349)
// CHECK:STDOUT: !1352 = !{!1350}
// CHECK:STDOUT: !1353 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !1338, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1339)
// CHECK:STDOUT: !1356 = !DILocation(line: 9, column: 3, scope: !1353)
// CHECK:STDOUT: !1357 = !DILocation(line: 9, column: 17, scope: !1353)
// CHECK:STDOUT: !1359 = !DILocation(line: 10, column: 10, scope: !1353)
// CHECK:STDOUT: !1360 = !DILocation(line: 10, column: 16, scope: !1353)
// CHECK:STDOUT: !1361 = !DILocation(line: 10, column: 3, scope: !1353)
// CHECK:STDOUT: !1362 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !220, line: 36, type: !204, spFlags: DISPFlagDefinition, unit: !1339, retainedNodes: !1368)
// CHECK:STDOUT: !1363 = !DILocalVariable(arg: 1, scope: !1362, type: !6)
// CHECK:STDOUT: !1367 = !DILocation(line: 36, column: 1, scope: !1362)
// CHECK:STDOUT: !1368 = !{!1363}
// CHECK:STDOUT: !1369 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.35956cb915572b52", scope: null, file: !220, line: 36, type: !174, spFlags: DISPFlagDefinition, unit: !1339, retainedNodes: !1375)
// CHECK:STDOUT: !1370 = !DILocalVariable(arg: 1, scope: !1369, type: !7)
// CHECK:STDOUT: !1373 = !DILocation(line: 38, column: 5, scope: !1369)
// CHECK:STDOUT: !1374 = !DILocation(line: 36, column: 1, scope: !1369)
// CHECK:STDOUT: !1375 = !{!1370}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_type_parameter_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_type_parameter_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val = internal constant { i32, i32 } { i32 4, i32 7 }
// CHECK:STDOUT: @D.val.loc9_24.2 = internal constant { i32, i32 } { i32 4, i32 7 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1378 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.55456748a8a2eb70(), !dbg !1381
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1382
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.55456748a8a2eb70() #0 !dbg !1383 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.685.temp = alloca { i32, i32 }, align 4, !dbg !1386
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.685.temp), !dbg !1386
// CHECK:STDOUT:   %.803.a = getelementptr inbounds nuw { i32, i32 }, ptr %.685.temp, i32 0, i32 0, !dbg !1386
// CHECK:STDOUT:   %.047 = load i32, ptr @D.val.loc9_24.2, align 4, !dbg !1389
// CHECK:STDOUT:   %.38b = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.loc9_24.2, i64 4), align 4, !dbg !1390
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.047, %.38b, !dbg !1389
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1391
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1377}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !1376 = !DIFile(filename: "let_class_template_value_with_type_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !1377 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1376, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1378 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1376, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1377)
// CHECK:STDOUT: !1381 = !DILocation(line: 14, column: 10, scope: !1378)
// CHECK:STDOUT: !1382 = !DILocation(line: 14, column: 3, scope: !1378)
// CHECK:STDOUT: !1383 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.55456748a8a2eb70", scope: null, file: !1376, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1377)
// CHECK:STDOUT: !1386 = !DILocation(line: 9, column: 17, scope: !1383)
// CHECK:STDOUT: !1389 = !DILocation(line: 10, column: 10, scope: !1383)
// CHECK:STDOUT: !1390 = !DILocation(line: 10, column: 16, scope: !1383)
// CHECK:STDOUT: !1391 = !DILocation(line: 10, column: 3, scope: !1383)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_value_of_nested_literal_with_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_value_of_nested_literal_with_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Outer.val = internal constant { { i32, i32 } } { { i32, i32 } { i32 3, i32 2 } }
// CHECK:STDOUT: @Outer.val.loc13_36.2 = internal constant { { i32, i32 } } { { i32, i32 } { i32 3, i32 2 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1394 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.e5213e63d0e37a17(), !dbg !1397
// CHECK:STDOUT:   ret i32 %G.call, !dbg !1398
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.e5213e63d0e37a17() #0 !dbg !1399 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.e60.temp = alloca { { i32, i32 } }, align 4, !dbg !1402
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.e60.temp), !dbg !1402
// CHECK:STDOUT:   %.694.inner = getelementptr inbounds nuw { { i32, i32 } }, ptr %.e60.temp, i32 0, i32 0, !dbg !1402
// CHECK:STDOUT:   %.ff0.a = getelementptr inbounds nuw { i32, i32 }, ptr %.694.inner, i32 0, i32 0, !dbg !1403
// CHECK:STDOUT:   %.loc14_17.2 = load i32, ptr @Outer.val.loc13_36.2, align 4, !dbg !1406
// CHECK:STDOUT:   %.loc14_29.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @Outer.val.loc13_36.2, i64 4), align 4, !dbg !1407
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc14_17.2, %.loc14_29.2, !dbg !1406
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1408
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1393}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !1392 = !DIFile(filename: "let_class_value_of_nested_literal_with_field_default.carbon", directory: "")
// CHECK:STDOUT: !1393 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1392, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1394 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1392, line: 17, type: !98, spFlags: DISPFlagDefinition, unit: !1393)
// CHECK:STDOUT: !1397 = !DILocation(line: 18, column: 10, scope: !1394)
// CHECK:STDOUT: !1398 = !DILocation(line: 18, column: 3, scope: !1394)
// CHECK:STDOUT: !1399 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e5213e63d0e37a17", scope: null, file: !1392, line: 12, type: !98, spFlags: DISPFlagDefinition, unit: !1393)
// CHECK:STDOUT: !1402 = !DILocation(line: 13, column: 18, scope: !1399)
// CHECK:STDOUT: !1403 = !DILocation(line: 13, column: 28, scope: !1399)
// CHECK:STDOUT: !1406 = !DILocation(line: 14, column: 10, scope: !1399)
// CHECK:STDOUT: !1407 = !DILocation(line: 14, column: 22, scope: !1399)
// CHECK:STDOUT: !1408 = !DILocation(line: 14, column: 3, scope: !1399)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_class_template_value_with_parameter_field_default.carbon'
// CHECK:STDOUT: source_filename = "let_class_template_value_with_parameter_field_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val = internal constant { i32, i32 } { i32 4, i32 3 }
// CHECK:STDOUT: @D.val.loc9_24.2 = internal constant { i32, i32 } { i32 4, i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !1411 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call i32 @_CMake.Main.e5213e63d0e37a17(), !dbg !1414
// CHECK:STDOUT:   ret i32 %Make.call, !dbg !1415
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.Main.e5213e63d0e37a17() #0 !dbg !1416 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.7d3.temp = alloca { i32, i32 }, align 4, !dbg !1419
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7d3.temp), !dbg !1419
// CHECK:STDOUT:   %.e11.a = getelementptr inbounds nuw { i32, i32 }, ptr %.7d3.temp, i32 0, i32 0, !dbg !1419
// CHECK:STDOUT:   %.e5d = load i32, ptr @D.val.loc9_24.2, align 4, !dbg !1422
// CHECK:STDOUT:   %.838 = load i32, ptr getelementptr inbounds nuw (i8, ptr @D.val.loc9_24.2, i64 4), align 4, !dbg !1423
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.e5d, %.838, !dbg !1422
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !1424
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1410}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !97 = !{!6}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !1409 = !DIFile(filename: "let_class_template_value_with_parameter_field_default.carbon", directory: "")
// CHECK:STDOUT: !1410 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !1409, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !1411 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !1409, line: 13, type: !98, spFlags: DISPFlagDefinition, unit: !1410)
// CHECK:STDOUT: !1414 = !DILocation(line: 14, column: 10, scope: !1411)
// CHECK:STDOUT: !1415 = !DILocation(line: 14, column: 3, scope: !1411)
// CHECK:STDOUT: !1416 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.e5213e63d0e37a17", scope: null, file: !1409, line: 8, type: !98, spFlags: DISPFlagDefinition, unit: !1410)
// CHECK:STDOUT: !1419 = !DILocation(line: 9, column: 17, scope: !1416)
// CHECK:STDOUT: !1422 = !DILocation(line: 10, column: 10, scope: !1416)
// CHECK:STDOUT: !1423 = !DILocation(line: 10, column: 16, scope: !1416)
// CHECK:STDOUT: !1424 = !DILocation(line: 10, column: 3, scope: !1416)
// CHECK:STDOUT:
