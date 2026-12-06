// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Differential C++17 equivalent of inherit_multiple_virtual_diff.carbon.

#include <cstdio>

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

auto Dispatch1(const Poly1* p) -> int { return p->Eval1(); }
auto Dispatch2(const Poly2* p) -> int { return p->Eval2(); }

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

auto ReadDiamondByValue(const DiamondD& x) -> int {
  return x.a + x.b + x.c + x.d;
}

auto main() -> int {
  const int s1 = Seed(1);
  const int s2 = Seed(2);
  const int s3 = Seed(3);
  const int s4 = Seed(4);

  C c = MakeC(s1, s2, s3);
  A* pa = &c;
  B* pb = &c;
  c.b = c.b + 10;
  const C* pc_const = &c;
  const B* pb_const = pc_const;
  std::printf("%d\n", pa->ReadA() + pb->ReadB() + pb_const->b + c.c);

  Leaf lf = MakeLeaf(s1, s2, s3);
  BaseA* pba = &lf;
  BaseB* pbb = &lf;
  std::printf("%d\n", pba->x + pbb->y + lf.z);

  TwoPoly tp = MakeTwoPoly(s1, s2, s3);
  Poly1* pp1 = &tp;
  Poly2* pp2 = &tp;
  std::printf("%d\n",
              Dispatch1(pp1) + Dispatch2(pp2) + pp1->Eval1() + pp2->Eval2());

  VirtB vb = MakeVirtB(s1, s2);
  VirtA* pva = &vb;
  vb.a = vb.a + 7;
  std::printf("%d\n", pva->ReadVA() + vb.a + vb.b);

  DiamondD d = MakeDiamondD(s1, s2, s3, s4);
  DiamondB* pdb = &d;
  DiamondC* pdc = &d;
  DiamondA* pda_direct = &d;
  DiamondA* pda_via_b = pdb;
  DiamondA* pda_via_c = pdc;
  pda_via_b->a = pda_via_b->a + 100;
  d.a = d.a + 20;
  const DiamondD* pd_const = &d;
  const DiamondA* pda_const = pd_const;
  std::printf("%d\n", pda_direct->a + pda_via_c->a + pda_const->a +
                          static_cast<const DiamondA&>(d).a);
  std::printf("%d\n", static_cast<const DiamondB&>(d).b +
                          static_cast<const DiamondC&>(d).c +
                          ReadDiamondByValue(d) +
                          MakeDiamondD(s1, s2, s3, s4).a);

  return 0;
}
