// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   2
//   3
//
// A C++ pointer to a member function is larger than a pointer to a function: it
// also holds an adjustment of `this`, which isn't zero for a function of the
// second base class. Carbon keeps the value and what is next to it, wherever it
// holds one. The values are a function, one of the second base class, a virtual
// one of that class, and null.

import Core library "io";
import Cpp inline '''c++
struct A { long a = 1; };
struct B {
  int b = 20;
  int Get(int n) const { return b + n; }
  virtual int Virtual(int n) const { return n; }
};
struct D : A, B {
  int Own(int n) const { return n * 3; }
  int Virtual(int n) const override { return b * n; }
};
using Member = int (D::*)(int) const;
inline Member GetMember(int i) {
  const Member members[] = {&D::Own, &B::Get, &B::Virtual, nullptr};
  return members[i];
}
inline int Call(Member m) { return m ? (D().*m)(7) : -1; }
// Which of the members `m` is.
inline int Find(const Member& m) {
  const int results[] = {21, 27, 140, -1};
  for (int i = 0; i < 4; ++i) {
    if (m == GetMember(i) && Call(m) == results[i]) return i;
  }
  return 100;
}

// The same fields as `Holder` below.
struct CppHolder { signed char a; Member m; signed char b; Member n; };
''';

class Holder {
  var a: i8;
  var m: Cpp.Member;
  var b: i8;
  var n: Cpp.Member;
}

inline Cpp '''c++
inline int FindInHolder(const Carbon::Holder* _Nonnull h) {
  if (sizeof(Carbon::Holder) != sizeof(CppHolder)) return 101;
  if (h->a != 1 || h->b != 2 || h->n != GetMember(0)) return 102;
  return Find(h->m);
}
''';

choice Choice { None, Some(a: i32, m: Cpp.Member) }

fn Id[T: Core.Copy & Core.Destroy](x: T) -> T { return x; }

fn Swap(ref a: Cpp.Member, ref b: Cpp.Member) {
  let old: Cpp.Member = a;
  a = b;
  b = old;
}

fn FindInChoice(c: Choice) -> i32 {
  match (c) {
    case .None => { return 103; }
    case .Some(a: i32, m: Cpp.Member) => {
      if (a != 5) { return 104; }
      return Cpp.Find(m);
    }
  }
}

fn FindInTuple(t: (i8, Cpp.Member, i8)) -> i32 {
  if (t.0 != 3 or t.2 != 4) { return 105; }
  return Cpp.Find(t.1);
}

fn Test(i: i32) -> i32 {
  var members: array(Cpp.Member, 3) =
      (Cpp.GetMember(0), Id(Cpp.GetMember(i)), Cpp.GetMember(0));
  var other: Cpp.Member = Cpp.GetMember(0);
  Swap(ref members[1], ref other);
  if (Cpp.Find(members[0]) != 0 or Cpp.Find(members[1]) != 0 or
      Cpp.Find(members[2]) != 0) {
    return 106;
  }

  var holder: Holder = {.a = 1, .m = other, .b = 2, .n = members[1]};
  if (FindInTuple((3, holder.m, 4)) != i) { return 107; }
  if (FindInChoice(Choice.Some(5, holder.m)) != i) { return 108; }
  let optional: Core.Optional(Cpp.Member) =
      Core.Optional(Cpp.Member).Some(holder.m);
  if (Cpp.Find(optional.Get()) != i) { return 109; }
  return Cpp.FindInHolder(&holder);
}

fn Run() {
  var i: i32 = 0;
  while (i < 4) {
    Core.Print(Test(i));
    i += 1;
  }
}
