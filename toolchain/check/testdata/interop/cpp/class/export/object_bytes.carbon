// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/object_bytes.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/object_bytes.carbon

// C++ cannot name what is in a choice or in an adapter. It sees one member that
// covers the whole object, unless the object needs destruction or has a C++ class
// that can't be copied by its bytes.

// --- classes.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct CppData {
  long a;
  int b;
};
struct CppCopy {
  CppCopy();
  CppCopy(const CppCopy&);
  int a;
};
''';

class Empty {}
class Data { var a: i64; var b: i32; }
abstract class Root { var a: i64; }
class Leaf { extend base: Root; var n: i32; }
class OfLeaf { adapt Leaf; }

choice Letters { A, B, C }
choice Payload { None, Some(a: i64) }

class OfData { adapt Data; }
class OfTuple { adapt (i64, i32); }
class OfChoice { adapt Payload; }
class OfAdapter { adapt OfTuple; }
class OfCppData { adapt Cpp.CppData; }
class OfEmpty { adapt Empty; }
base class OfDataBase { adapt Data; }

union PrivatePadding {
  var a: i64;
  private var b: array(i32, 3);
}
class PrivateField { private var a: i64; }
union NestedPrivatePadding {
  var a: PrivateField;
  var b: array(i32, 3);
}

// C++ copies the bytes of these. TODO: It has to use their `Core.Copy`.
class OwnCopy {
  adapt Data;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return ({.a = (self as Data).a, .b = 1} as Data) as OwnCopy;
    }
  }
}
class OfOwnCopy { adapt (OwnCopy, i32); }
class Number { adapt i32; }
impl Number as Core.Copy { fn Op(self) -> Self = "primitive_copy"; }

// These are not copied as bytes. TODO: C++ has to know their bytes too.
class OwnDestroy {
  adapt Data;
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}
class OfOwnDestroy { adapt OwnDestroy; }
class OfCppCopy { adapt Cpp.CppCopy; }

inline Cpp '''c++
#pragma clang diagnostic ignored "-Winvalid-offsetof"

template <typename T>
struct Holder {
  [[no_unique_address]] T value;
  signed char next;
};
// Returns whether a member of a C++ class can be over the last byte of `T`.
template <typename T>
constexpr bool IsShared() {
  return __builtin_offsetof(Holder<T>, next) < sizeof(T);
}

static_assert(sizeof(Carbon::Letters) == 1);
static_assert(!IsShared<Carbon::Letters>());
static_assert(sizeof(Carbon::Payload) == 16);
static_assert(alignof(Carbon::Payload) == 8);
static_assert(!IsShared<Carbon::Payload>());

static_assert(!IsShared<Carbon::OfData>());
static_assert(!__is_empty(Carbon::OfLeaf));
static_assert(!IsShared<Carbon::OfLeaf>());
static_assert(!IsShared<Carbon::OfTuple>());
static_assert(!IsShared<Carbon::OfChoice>());
static_assert(!IsShared<Carbon::OfAdapter>());
static_assert(!IsShared<Carbon::OfCppData>());
static_assert(sizeof(Carbon::OfTuple) == 16);
static_assert(alignof(Carbon::OfTuple) == 8);
static_assert(__is_trivially_copyable(Carbon::OfTuple));
static_assert(__is_standard_layout(Carbon::OfTuple));
static_assert(!__is_empty(Carbon::OfTuple));
static_assert(!__is_aggregate(Carbon::OfTuple));
// The tuple has padding, so equal objects can have different bytes.
static_assert(!__has_unique_object_representations(Carbon::OfTuple));

struct Derived : Carbon::OfDataBase {
  signed char next;
};
static_assert(sizeof(Derived) == 24);

// An object without bytes has no member.
static_assert(sizeof(Carbon::OfEmpty) == 0);
static_assert(__is_empty(Carbon::OfEmpty));

static_assert(!IsShared<Carbon::PrivatePadding>());
static_assert(!__is_aggregate(Carbon::PrivatePadding));
static_assert(!IsShared<Carbon::NestedPrivatePadding>());
static_assert(__is_aggregate(Carbon::NestedPrivatePadding));

static_assert(__is_empty(Carbon::OwnDestroy));
static_assert(!__is_empty(Carbon::OwnCopy));
static_assert(!__is_empty(Carbon::Number));
static_assert(__is_empty(Carbon::OfOwnDestroy));
static_assert(!__is_empty(Carbon::OfOwnCopy));
static_assert(__is_empty(Carbon::OfCppCopy));
''';

// --- import.carbon
library "[[@TEST_NAME]]";

import library "classes";
import Cpp;

inline Cpp '''c++
// Another file sees the same classes.
static_assert(!__is_empty(Carbon::Payload));
static_assert(!__is_empty(Carbon::OfLeaf));
static_assert(!__is_empty(Carbon::OfTuple));
static_assert(!__is_empty(Carbon::OfAdapter));
static_assert(__is_empty(Carbon::OwnDestroy));
static_assert(!__is_empty(Carbon::OwnCopy));
static_assert(!__is_empty(Carbon::Number));
''';

// --- fail_name_member.carbon
library "[[@TEST_NAME]]";

import Cpp;

choice Payload { None, Some(a: i64) }

inline Cpp '''c++
inline void F() {
  Carbon::Payload payload;
  // CHECK:STDERR:        ╭─┤ fail_name_member.carbon:[[@LINE+12]]:8
  // CHECK:STDERR:        │ choice Payload { None, Some(a: i64) }
  // CHECK:STDERR:        ·                ┬
  // CHECK:STDERR:        ·                ╰──┤ implicitly declared private here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   auto [bytes] = payload;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: cannot bind private member '<object bytes>' of
  // CHECK:STDERR:        ·           ┃        'Carbon::Main::Payload'
  // CHECK:STDERR:        ·           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  auto [bytes] = payload;
}
''';
