// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   0
//   0
//   0
//   0
//   0
//   0
//   0
//   0
//   6042
//   7
//   -8
//   7
//
// An adapter has the data of the type that it adapts. If copying the bytes of an
// object copies it, and destroying it does nothing, then C++ can copy an
// adapter, pass it by value and store it. The program prints how many of these
// uses give another value than the one that Carbon stored. A C++ class can also
// derive from an adapter. The class that an adapter adapts needs no default
// constructor. `std::atomic` clears the padding of an object, and must not take
// other bits for padding. Then an adapter goes from Carbon through C++ and back.

import Core library "io";
import Cpp inline '''c++
struct Point { double x; int n; };
inline Point MakePoint(int n) { return {1.5, n}; }
struct NoDefault {
  explicit NoDefault(int n) : n(n) {}
  int n;
};
''';

class Data { var a: i64; var n: i32; }
base class Base { var a: i64; }
class Derived { extend base: Base; var n: i32; }
// Neither abstract base has a destructor of its own. The derived class can
// be copied as bytes whether or not the base has a virtual method.
abstract class Root { var a: i64; }
class Leaf { extend base: Root; var n: i32; }
abstract class Shape { abstract fn Area(self) -> i32; }
class Square {
  extend base: Shape;
  var side: i32;
  override fn Area(self) -> i32 { return self.side * self.side; }
}
choice Choice { None, Some(n: i32) }

class OfData { adapt Data; }
class OfDerived { adapt Derived; }
class OfLeaf { adapt Leaf; }
class OfSquare { adapt Square; }
class OfInt { adapt i32; }
class OfTuple { adapt (i64, i32); }
class OfStruct { adapt {.a: f32, .n: i32}; }
class OfArray { adapt array(i32, 5); }
class OfCpp { adapt Cpp.Point; }
class OfAdapter { adapt OfTuple; }
class OfChoice { adapt Choice; }
class Generic(T: type) { adapt T; }
base class OfDataBase { adapt Data; }
class OfNoDefault { adapt Cpp.NoDefault; }

fn OfDataMake(n: i32) -> OfData { return ({.a = 1, .n = n} as Data) as OfData; }
fn OfDataGet(p: OfData*) -> i32 { return (*p as Data).n; }
fn OfDerivedMake(n: i32) -> OfDerived {
  return ({.base = {.a = 1}, .n = n} as Derived) as OfDerived;
}
fn OfDerivedGet(p: OfDerived*) -> i32 { return (*p as Derived).n; }
fn OfLeafMake(n: i32) -> OfLeaf {
  return ({.base = {.a = 1}, .n = n} as Leaf) as OfLeaf;
}
fn OfLeafGet(p: OfLeaf*) -> i32 { return (*p as Leaf).n; }
fn OfSquareMake(n: i32) -> OfSquare {
  return ({.base = {}, .side = n} as Square) as OfSquare;
}
fn OfSquareGet(p: OfSquare*) -> i32 { return (*p as Square).side; }
fn OfIntMake(n: i32) -> OfInt { return (n + 0) as OfInt; }
fn OfIntGet(p: OfInt*) -> i32 { return *p as i32; }
fn OfTupleMake(n: i32) -> OfTuple {
  return ((1, n) as (i64, i32)) as OfTuple;
}
fn OfTupleGet(p: OfTuple*) -> i32 { return (*p as (i64, i32)).1; }
fn OfStructMake(n: i32) -> OfStruct {
  return ({.a = 1.5, .n = n} as {.a: f32, .n: i32}) as OfStruct;
}
fn OfStructGet(p: OfStruct*) -> i32 { return (*p as {.a: f32, .n: i32}).n; }
fn OfArrayMake(n: i32) -> OfArray {
  return ((1, 2, 3, 4, n) as array(i32, 5)) as OfArray;
}
fn OfArrayGet(p: OfArray*) -> i32 { return (*p as array(i32, 5))[4]; }
fn OfCppMake(n: i32) -> OfCpp { return Cpp.MakePoint(n) as OfCpp; }
fn OfCppGet(p: OfCpp*) -> i32 { return (*p as Cpp.Point).n; }
fn OfAdapterMake(n: i32) -> OfAdapter { return OfTupleMake(n) as OfAdapter; }
fn OfAdapterGet(p: OfAdapter*) -> i32 {
  return ((*p as OfTuple) as (i64, i32)).1;
}
fn OfChoiceMake(n: i32) -> OfChoice { return Choice.Some(n) as OfChoice; }
fn OfChoiceGet(p: OfChoice*) -> i32 {
  match (*p as Choice) {
    case .Some(n: i32) => { return n; }
    default => { return 0; }
  }
}
fn GenericMake(n: i32) -> Generic(i64) { return ((n as i64) + 0) as Generic(i64); }
fn GenericGet(p: Generic(i64)*) -> i32 { return (*p as i64) as i32; }
fn OfDataBaseMake(n: i32) -> OfDataBase {
  return ({.a = 1, .n = n} as Data) as OfDataBase;
}
fn OfDataBaseSet(p: OfDataBase*, n: i32) { *p = OfDataBaseMake(n); }
fn OfDataBaseGet(p: OfDataBase*) -> i32 { return (*p as Data).n; }
fn OfNoDefaultSet(p: OfNoDefault*, n: i32) {
  *p = Cpp.NoDefault.NoDefault(n) as OfNoDefault;
}
fn OfNoDefaultGet(p: OfNoDefault*) -> i32 { return (*p as Cpp.NoDefault).n; }

inline Cpp '''c++
#include <atomic>
#include <optional>
#include <utility>
#include <vector>

template <typename T> __attribute__((noinline)) T PickSecond(T, double, T t) {
  return t;
}

template <typename T>
int CountWrong(T (*make)(int), int (*get)(T*)) {
  struct Member { char before; T value; int next; };
  int wrong = 0;
  auto check = [&](T value, int n) { wrong += get(&value) != n; };
  T first = make(-5), second = make(-6);
  check(first, -5);
  T copy = second;
  check(copy, -6);
  copy = first;
  check(copy, -5);
  std::swap(first, copy = second);
  check(first, -6);
  first = make(-5);
  check(PickSecond(first, 1.0, second), -6);
  Member member{1, first, 42};
  Member member_copy = member;
  check(member_copy.value, -5);
  wrong += member_copy.next != 42;
  std::vector<T> vector;
  for (int i = 0; i < 9; ++i) vector.push_back(i % 2 == 0 ? first : second);
  vector.erase(vector.begin());
  check(vector[0], -6);
  std::optional<T> optional = second;
  check(*optional, -6);
  check([second] { return second; }(), -6);
  T array[2] = {first, second};
  check(array[1], -6);
  return wrong;
}

#define WRONG(T) \
  inline int Wrong##T() { return CountWrong(Carbon::T##Make, Carbon::T##Get); }
WRONG(OfData)
WRONG(OfDerived)
WRONG(OfLeaf)
WRONG(OfSquare)
WRONG(OfInt)
WRONG(OfTuple)
WRONG(OfStruct)
WRONG(OfArray)
WRONG(OfCpp)
WRONG(OfAdapter)
WRONG(OfChoice)
WRONG(Generic)

inline int CheckAbstractBases() {
  if (__is_empty(Carbon::OfLeaf) || sizeof(Carbon::OfLeaf) != 16 ||
      __is_empty(Carbon::OfSquare)) {
    return 1;
  }
  return WrongOfLeaf() + WrongOfSquare();
}

inline int DeriveFromAdapter() {
  struct CppDerived : Carbon::OfDataBase { signed char next = 42; };
  CppDerived derived;
  Carbon::OfDataBaseSet(&derived, 6);
  return Carbon::OfDataBaseGet(&derived) * 1000 + derived.next;
}
inline int WithoutDefault() {
  Carbon::OfNoDefault adapter;
  Carbon::OfNoDefaultSet(&adapter, 7);
  Carbon::OfNoDefault copy = adapter;
  return Carbon::OfNoDefaultGet(&copy);
}
inline int ThroughAtomic() {
  std::atomic<Carbon::Generic<long>> atomic(Carbon::GenericMake(-8));
  Carbon::Generic<long> generic = atomic.exchange(Carbon::GenericMake(0));
  return Carbon::GenericGet(&generic);
}
inline Carbon::OfTuple Return(Carbon::OfTuple tuple) { return tuple; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.WrongOfData());
  Core.Print(Cpp.WrongOfDerived());
  Core.Print(Cpp.WrongOfInt());
  Core.Print(Cpp.WrongOfTuple());
  Core.Print(Cpp.WrongOfStruct());
  Core.Print(Cpp.WrongOfArray());
  Core.Print(Cpp.WrongOfCpp());
  Core.Print(Cpp.WrongOfAdapter());
  Core.Print(Cpp.WrongOfChoice());
  Core.Print(Cpp.WrongGeneric());
  Core.Print(Cpp.DeriveFromAdapter());
  Core.Print(Cpp.WithoutDefault());
  Core.Print(Cpp.ThroughAtomic());
  var tuple: OfTuple = Cpp.Return(OfTupleMake(7));
  Core.Print(OfTupleGet(&tuple));
  return Cpp.CheckAbstractBases();
}
