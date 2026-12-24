// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/member_class_definition.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/member_class_definition.carbon

// In C++, a member class is defined in the enclosing class, or after it. So the
// enclosing class of a Carbon class is completed first.

// --- protected_member_of_field.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class Part {
 public:
  explicit Part(int value);

 protected:
  Part();
  Part& operator=(const Part&);
};
''';

class Outer {
  var a: i32;
  class Inner {
    var part: Cpp.Part;
  }
  class Box(T: type) {
    var value: T;
  }
  class Middle {
    class Deep {
      var part: Cpp.Part;
    }
  }
}

// Even here, a member class can't use a protected member for its field.
class OuterFromPart {
  extend base: Cpp.Part;
  class Inner {
    var part: Cpp.Part;
  }
}

fn MakeInner() -> Outer.Inner*;
fn MakeBox() -> Outer.Box(Cpp.Part)*;
fn MakeDeep() -> Outer.Middle.Deep*;
fn MakeInnerFromPart() -> OuterFromPart.Inner*;

// C++ checks the access to `Part` in the member class. For that, Clang reads
// the base classes of the classes around it.
inline Cpp '''
// CHECK:STDERR:        ╭─┤ protected_member_of_field.carbon:[[@LINE+25]]:47
// CHECK:STDERR: ->     │ template <typename T> void Check(T* _Nonnull (*)()) {
// CHECK:STDERR:        ·                                               ╻╷
// CHECK:STDERR:        ·                                               ┗━━━┫ warning: pointer is missing
// CHECK:STDERR:        ·                                               ││  ┃          a nullability type
// CHECK:STDERR:        ·                                               ││  ┃          specifier
// CHECK:STDERR:        ·                                               ││  ┃          (_Nonnull,
// CHECK:STDERR:        ·                                               ││  ┃          _Nullable, or
// CHECK:STDERR:        ·                                               ││  ┃          _Null_unspecified)
// CHECK:STDERR:        ·                                               ││  ┃          [CppInteropParseWarning]
// CHECK:STDERR:        ·                                               ╰─────┤ insert '_Nullable' if the
// CHECK:STDERR:        ·                                               ││    │ pointer may be null
// CHECK:STDERR:        ·                                               ││    │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                               ╰───────┤ insert '_Nonnull' if the
// CHECK:STDERR:        ·                                                │      │ pointer should never be
// CHECK:STDERR:        ·                                                │      │ null
// CHECK:STDERR:        ·                                                │      │ [CppInteropParseNote]
// CHECK:STDERR:        ·                                                ╰────────┤ insert `_Nullable`
// CHECK:STDERR:        ·                                                │        │ here
// CHECK:STDERR:        ·                                                │        │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ·                                                ╰──────────┤ insert `_Nonnull`
// CHECK:STDERR:        ·                                                           │ here
// CHECK:STDERR:        ·                                                           │ [CppInteropFixItInsertion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
template <typename T> void Check(T* _Nonnull (*)()) {
  static_assert(!__is_constructible(T));
  static_assert(__is_constructible(T, const T&));
  static_assert(!__is_assignable(T&, const T&));
}
void CheckAll() {
  Check(&Carbon::MakeInner);
  Check(&Carbon::MakeBox);
  Check(&Carbon::MakeDeep);
  Check(&Carbon::MakeInnerFromPart);
}
''';

// --- field_of_member_class.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class Part {
 public:
  explicit Part(int value);

 protected:
  Part();
  Part& operator=(const Part&);
};
''';

class Outer {
  class Inner {
    var part: Cpp.Part;
  }
  var inner: Inner;
}

inline Cpp '''
static_assert(sizeof(Carbon::Outer) == sizeof(Carbon::Outer::Inner));
static_assert(!__is_constructible(Carbon::Outer));
''';

// --- enclosing_class_after_member_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

base class Outer {
  var a: i64;
  class Inner {
    var i: i32;
  }
  fn Three() -> i32 { return 3; }
  virtual fn Get(self: Self) -> i64 { return self.a; }
}
fn Make() -> Outer.Inner { return {.i = 1}; }

// The first use completes `Outer`, and then `Inner`.
inline Cpp '''
int UseInner() { return Carbon::Make().i; }
int UseThree() { return Carbon::Outer::Three(); }
struct Derived : Carbon::Outer { long Get() const override { return a + 1; } };
static_assert(sizeof(Carbon::Outer) == 16);
static_assert(__is_polymorphic(Carbon::Outer));
''';

// --- member_class_as_base_class.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Tag { explicit Tag(int value); Tag(const Tag&); };
''';

base class Outer {
  base class Root {
    var r: i32;
  }
  base class Middle {
    extend base: Root;
    var tag: Cpp.Tag;
  }
  extend base: Middle;
}
fn MakeRoot() -> Outer.Root { return {.r = 1}; }

inline Cpp '''
int UseRoot() { return Carbon::MakeRoot().r; }
static_assert(__is_base_of(Carbon::Outer::Root, Carbon::Outer::Middle));
static_assert(__is_base_of(Carbon::Outer::Middle, Carbon::Outer));
''';

// --- assignment_of_enclosing_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Outer {
  var a: i32;
  class Inner {
    var i: i32;
  }
}
fn Make() -> Outer.Inner { return {.i = 1}; }

inline Cpp '''
int UseInner() { return Carbon::Make().i; }
using CopyAssignment = Carbon::Outer& (Carbon::Outer::*)(const Carbon::Outer&);
using MoveAssignment = Carbon::Outer& (Carbon::Outer::*)(Carbon::Outer&&);
auto copy_assignment = static_cast<CopyAssignment>(&Carbon::Outer::operator=);
auto move_assignment = static_cast<MoveAssignment>(&Carbon::Outer::operator=);
''';
