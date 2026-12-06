// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   68
//   36
//   168
//   48
//   524
//   206
//
// Differential runtime test for C++ multiple, multi-level, polymorphic,
// virtual, and diamond inheritance imported into Carbon. Exercises pointer
// upcasts (including non-zero base offsets and `const` pointers), direct
// inherited field reads and writes, virtual dispatch through secondary
// polymorphic base pointers, and value/reference/temporary expression
// categories across virtual base conversions.

import Core library "io";
import Cpp;

inline Cpp '''
volatile int g_seed = 10;

auto Seed(int offset) -> int { return g_seed + offset; }

struct A {
  int a;
  auto ReadA() const -> int { return a; }
};

struct B {
  int b;
  auto ReadB() const -> int { return b; }
};

struct C : A, B {
  int c;
};

auto MakeC(int a, int b, int c) -> C {
  C r;
  r.a = a;
  r.b = b;
  r.c = c;
  return r;
}

struct BaseA {
  int x;
};

struct BaseB {
  int y;
};

struct Left : BaseA {
  int l;
};

struct Right : BaseB {
  int r;
};

struct Leaf : Left, Right {
  int z;
};

auto MakeLeaf(int x, int y, int z) -> Leaf {
  Leaf v;
  v.x = x;
  v.l = 1;
  v.y = y;
  v.r = 2;
  v.z = z;
  return v;
}

struct Poly1 {
  int p1;
  Poly1() = default;
  Poly1(const Poly1&) = default;
  virtual auto Eval1() const -> int { return p1; }
  virtual ~Poly1() = default;
};

struct Poly2 {
  int p2;
  Poly2() = default;
  Poly2(const Poly2&) = default;
  virtual auto Eval2() const -> int { return p2; }
  virtual ~Poly2() = default;
};

struct TwoPoly : Poly1, Poly2 {
  int extra;
  auto Eval1() const -> int override { return p1 * 2 + extra; }
  auto Eval2() const -> int override { return p2 * 3 + extra; }
};

auto MakeTwoPoly(int p1, int p2, int extra) -> TwoPoly {
  TwoPoly t;
  t.p1 = p1;
  t.p2 = p2;
  t.extra = extra;
  return t;
}

auto Dispatch1(const Poly1* _Nonnull p) -> int { return p->Eval1(); }
auto Dispatch2(const Poly2* _Nonnull p) -> int { return p->Eval2(); }

struct VirtA {
  int a;
  auto ReadVA() const -> int { return a; }
};

struct VirtB : virtual VirtA {
  int b;
};

auto MakeVirtB(int a, int b) -> VirtB {
  VirtB v;
  v.a = a;
  v.b = b;
  return v;
}

struct DiamondA {
  int a;
};

struct DiamondB : virtual DiamondA {
  int b;
};

struct DiamondC : virtual DiamondA {
  int c;
};

struct DiamondD : DiamondB, DiamondC {
  int d;
};

auto MakeDiamondD(int a, int b, int c, int d) -> DiamondD {
  DiamondD x;
  x.a = a;
  x.b = b;
  x.c = c;
  x.d = d;
  return x;
}
''';

fn ReadDiamondByValue(x: Cpp.DiamondD) -> i32 {
  return x.a + x.b + x.c + x.d;
}

fn Run() -> i32 {
  let s1: i32 = Cpp.Seed(1);
  let s2: i32 = Cpp.Seed(2);
  let s3: i32 = Cpp.Seed(3);
  let s4: i32 = Cpp.Seed(4);

  // 1. Multiple non-virtual bases: pointer upcasts, mutation, const pointer.
  var c: Cpp.C = Cpp.MakeC(s1, s2, s3);
  let pa: Cpp.A* = &c;
  let pb: Cpp.B* = &c;
  c.b = c.b + 10;
  let pc_const: const Cpp.C* = &c;
  let pb_const: const Cpp.B* = pc_const;
  Core.Print(pa->ReadA() + pb->ReadB() + pb_const->b + c.c);

  // 2. Multi-level non-virtual multiple inheritance.
  var lf: Cpp.Leaf = Cpp.MakeLeaf(s1, s2, s3);
  let pba: Cpp.BaseA* = &lf;
  let pbb: Cpp.BaseB* = &lf;
  Core.Print(pba->x + pbb->y + lf.z);

  // 3. Multiple polymorphic bases with virtual dispatch through both bases.
  var tp: Cpp.TwoPoly = Cpp.MakeTwoPoly(s1, s2, s3);
  let pp1: Cpp.Poly1* = &tp;
  let pp2: Cpp.Poly2* = &tp;
  Core.Print(Cpp.Dispatch1(pp1) + Cpp.Dispatch2(pp2) + pp1->Eval1() +
             pp2->Eval2());

  // 4. Single virtual base: upcast, mutation, base method call.
  var vb: Cpp.VirtB = Cpp.MakeVirtB(s1, s2);
  let pva: Cpp.VirtA* = &vb;
  vb.a = vb.a + 7;
  Core.Print(pva->ReadVA() + vb.a + vb.b);

  // 5. Diamond virtual inheritance: shared virtual base subobject across all
  //    paths, const pointer conversion, explicit `as`, value param, temporary.
  var d: Cpp.DiamondD = Cpp.MakeDiamondD(s1, s2, s3, s4);
  let pdb: Cpp.DiamondB* = &d;
  let pdc: Cpp.DiamondC* = &d;
  let pda_direct: Cpp.DiamondA* = &d;
  let pda_via_b: Cpp.DiamondA* = pdb;
  let pda_via_c: Cpp.DiamondA* = pdc;
  pda_via_b->a = pda_via_b->a + 100;
  d.a = d.a + 20;
  let pd_const: const Cpp.DiamondD* = &d;
  let pda_const: const Cpp.DiamondA* = pd_const;
  Core.Print(pda_direct->a + pda_via_c->a + pda_const->a +
             (d as Cpp.DiamondA).a);
  Core.Print((d as Cpp.DiamondB).b + (d as Cpp.DiamondC).c +
             ReadDiamondByValue(d) + Cpp.MakeDiamondD(s1, s2, s3, s4).a);

  return 0;
}
