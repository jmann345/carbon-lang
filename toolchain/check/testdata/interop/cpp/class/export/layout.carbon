// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/layout.carbon

// --- simple.carbon
library "[[@TEST_NAME]]";

import Cpp;

class ThreeInts {
  var a: i32;
  var b: i32;
  var c: i32;
}

inline Cpp '''c++
static_assert(sizeof(Carbon::ThreeInts) == 12);
static_assert(alignof(Carbon::ThreeInts) == 4);
''';

// --- packed.carbon
library "[[@TEST_NAME]]";

import Cpp;

class PointerInt {
  var a: i32*;
  var b: i32;
}

class PointerIntInt {
  var c: PointerInt;
  var d: i32;
}

inline Cpp '''c++
static_assert(sizeof(Carbon::PointerInt) == 16);
static_assert(alignof(Carbon::PointerInt) == 8);
static_assert(sizeof(Carbon::PointerIntInt) == 24);
static_assert(alignof(Carbon::PointerIntInt) == 8);
static_assert(__builtin_offsetof(Carbon::PointerIntInt, d) == 16);
''';

// --- base.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
// The last 4 bytes of `CppBase` are tail padding, which C++ reuses.
struct CppBase {
  long a;
  int b;
  CppBase(long a, int b);
};
''';

base class DataBase {
  var a: i64;
  var b: i32;
}

base class PrivateBase {
  var a: i64;
  private var b: i32;
}

base class Virtual {
  var b: i32;
  virtual fn F(self) -> i32 { return self.b; }
}

base class OverData { extend base: DataBase; var c: i8; }
base class OverPrivate { extend base: PrivateBase; var c: i8; }
base class OverCpp { extend base: Cpp.CppBase; var c: i8; }
base class OverVirtual { extend base: Virtual; var c: i8; }
base class OnlyCpp { extend base: Cpp.CppBase; }

inline Cpp '''c++
#pragma clang diagnostic ignored "-Winvalid-offsetof"

static_assert(sizeof(Carbon::DataBase) == 16);
static_assert(sizeof(Carbon::PrivateBase) == 16);
static_assert(sizeof(Carbon::Virtual) == 16);

// A Carbon class places nothing in the tail padding of its base.
static_assert(sizeof(Carbon::OverData) == 24);
static_assert(__builtin_offsetof(Carbon::OverData, c) == 16);
static_assert(sizeof(Carbon::OverPrivate) == 24);
static_assert(__builtin_offsetof(Carbon::OverPrivate, c) == 16);
static_assert(sizeof(Carbon::OverCpp) == 24);
static_assert(__builtin_offsetof(Carbon::OverCpp, c) == 16);
static_assert(sizeof(Carbon::OverVirtual) == 24);
static_assert(__builtin_offsetof(Carbon::OverVirtual, c) == 16);

// A C++ class places nothing there either, but it does in that of a C++ class.
template <typename Base>
struct Over : Base {
  signed char next;
};
static_assert(__builtin_offsetof(Over<CppBase>, next) == 12);
static_assert(__builtin_offsetof(Over<Carbon::DataBase>, next) == 16);
static_assert(__builtin_offsetof(Over<Carbon::PrivateBase>, next) == 16);
static_assert(__builtin_offsetof(Over<Carbon::Virtual>, next) == 16);
static_assert(__builtin_offsetof(Over<Carbon::OverData>, next) == 24);
static_assert(__builtin_offsetof(Over<Carbon::OnlyCpp>, next) == 16);
static_assert(sizeof(Carbon::OnlyCpp) == 16);
''';

// --- fields.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Empty {}

class Small {
  var a: i16;
  var b: i8;
}

class Generic(T: type) {
  var a: T;
  var b: i8;
}

class Wide {
  var a: i128;
  var b: i8;
}

class Adapter { adapt Small; }

class TupleAdapter { adapt (i64, i32); }

union Union {
  var a: i32;
  var b: Small;
}

class Fields {
  var a: Small;
  var b: i8;
  var c: Small;
  var d: i8;
  var e: Generic(i32);
  var f: i8;
  var g: Empty;
  var h: Wide;
  var i: i8;
}

inline Cpp '''c++
static_assert(sizeof(Carbon::Small) == 4);
static_assert(sizeof(Carbon::Small[3]) == 12);
static_assert(sizeof(Carbon::Generic<int>) == 8);
static_assert(sizeof(Carbon::Generic<Carbon::Small>) == 6);
static_assert(sizeof(Carbon::Wide) == 32);
static_assert(alignof(Carbon::Wide) == 16);
static_assert(sizeof(Carbon::Adapter) == 4);
static_assert(sizeof(Carbon::TupleAdapter) == 16);
static_assert(sizeof(Carbon::Union) == 4);
static_assert(__builtin_offsetof(Carbon::Fields, b) == 4);
static_assert(__builtin_offsetof(Carbon::Fields, c) == 6);
static_assert(__builtin_offsetof(Carbon::Fields, d) == 10);
static_assert(__builtin_offsetof(Carbon::Fields, e) == 12);
static_assert(__builtin_offsetof(Carbon::Fields, f) == 20);
static_assert(__builtin_offsetof(Carbon::Fields, h) == 32);
static_assert(__builtin_offsetof(Carbon::Fields, i) == 64);
static_assert(sizeof(Carbon::Fields) == 80);
''';
