// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// Differential test: an assignment to an object of a C++ class writes only the
// bytes of that object. C++ can place another member in its tail padding, when
// the object is a base class subobject or a `[[no_unique_address]]` member, and
// an empty base class has no bytes of its own. The checked generic assigns the
// C++ class without its `operator=`. That is right only for classes that copying
// their bytes moves, as here; for others see `cpp_generic_assign_tail_padding`.

import Core library "io";
import Cpp inline '''c++
struct [[clang::trivial_abi]] Padded {
  int n;
  signed char m;
  explicit Padded(int n = 0) : n(n), m(1) {}
  Padded(const Padded& other) : n(other.n), m(other.m) {}
  auto operator=(const Padded& other) -> Padded& {
    n = other.n;
    m = other.m;
    return *this;
  }
  ~Padded() {}
};

struct TriviallyCopyable {
  int n;
  signed char m;
  explicit TriviallyCopyable(int n) : n(n), m(1) {}
};

struct Empty {
  explicit Empty(int /*n*/) {}
};

struct PaddedDerived : Padded {
  signed char next = 42;
};

struct TriviallyCopyableDerived : TriviallyCopyable {
  signed char next = 42;
  TriviallyCopyableDerived() : TriviallyCopyable(0) {}
};

struct EmptyDerived : Empty {
  signed char next = 42;
  EmptyDerived() : Empty(0) {}
};

struct Holder {
  [[no_unique_address]] Padded padded;
  signed char next = 42;
};

inline auto PaddedBase(PaddedDerived* p) -> Padded* { return p; }
inline auto TriviallyCopyableBase(TriviallyCopyableDerived* p)
    -> TriviallyCopyable* {
  return p;
}
inline auto EmptyBase(EmptyDerived* p) -> Empty* { return p; }
''';

base class CarbonDerived {
  extend base: Cpp.Padded;
}

inline Cpp '''
struct CarbonDerivedDerived : Carbon::CarbonDerived {
  signed char next = 42;
};

inline auto CarbonBase(CarbonDerivedDerived* p) -> Carbon::CarbonDerived* {
  return p;
}
''';

fn Set[T: Core.Copy](p: T*, value: T) { *p = value; }

fn SetCarbonDerived(p: CarbonDerived*, n: i32) {
  *p = {.base = Cpp.Padded.Padded(n)};
}

fn Run() -> i32 {
  var a: Cpp.PaddedDerived = Cpp.PaddedDerived.PaddedDerived();
  Set(Cpp.PaddedBase(&a).Get(), Cpp.Padded.Padded(5));
  Core.Print(a.n);
  Core.Print(a.next as i32);

  var t: Cpp.TriviallyCopyableDerived =
      Cpp.TriviallyCopyableDerived.TriviallyCopyableDerived();
  Set(Cpp.TriviallyCopyableBase(&t).Get(),
      Cpp.TriviallyCopyable.TriviallyCopyable(5));
  Core.Print(t.n);
  Core.Print(t.next as i32);

  var b: Cpp.EmptyDerived = Cpp.EmptyDerived.EmptyDerived();
  Set(Cpp.EmptyBase(&b).Get(), Cpp.Empty.Empty(5));
  Core.Print(b.next as i32);

  var c: Cpp.Holder = Cpp.Holder.Holder();
  Set(&c.padded, Cpp.Padded.Padded(6));
  Core.Print(c.padded.n);
  Core.Print(c.next as i32);

  var d: Cpp.CarbonDerivedDerived =
      Cpp.CarbonDerivedDerived.CarbonDerivedDerived();
  SetCarbonDerived(Cpp.CarbonBase(&d).Get(), 7);
  Core.Print(d.n);
  Core.Print(d.next as i32);
  return 0;
}
