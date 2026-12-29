// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/member_of_unfinished_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/member_of_unfinished_class.carbon

// C++ can need a member class before the definition of the class around it has
// ended. The enclosing class is completed when C++ needs it, and has all of its
// base classes, fields and virtual functions then.

// --- animal.h

struct Animal {
  explicit Animal(int age);
  virtual ~Animal();
  virtual int Legs() const;
  static int Count();
  int age;
};

template <typename T> struct Box {
  explicit Box(const T& value);
  T value;
};

using Function = int (* _Nonnull)();

// --- member_class_with_virtual_functions.carbon

library "[[@TEST_NAME]]";

import Cpp library "animal.h";

base class Zoo {
  extend base: Cpp.Animal;
  class Pen {
    base class Dog {
      extend base: Cpp.Animal;
      override fn Legs(self) -> i32 { return self.bones; }
      var bones: i32;
    }
    var dog: Dog;
  }
  virtual fn Pens(self) -> i32 { return self.pens; }
  override fn Legs(self) -> i32 { return self.pen.dog.bones; }
  var pens: i32;
  var pen: Pen;
}

inline Cpp '''
struct Husky : Carbon::Zoo::Pen::Dog {
  int Legs() const override { return bones + age; }
};
struct BigZoo : Carbon::Zoo {
  int Pens() const override { return pens + pen.dog.bones + age; }
};
static_assert(__is_base_of(Animal, Carbon::Zoo));
static_assert(!__is_base_of(Animal, Carbon::Zoo::Pen));
static_assert(sizeof(Carbon::Zoo) > sizeof(Carbon::Zoo::Pen));
''';

// --- field_of_template_of_member_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "animal.h";

class Outer {
  class Inner {
    var i: i32;
  }
  choice Choice { First, Second }
  union Union {
    var a: i32;
    var b: i64;
  }
  var inner: Cpp.Box(Inner);
  var chosen: Cpp.Box(Choice);
  var one: Cpp.Box(Union);
}

inline Cpp '''
static_assert(__is_same(decltype(Carbon::Outer::inner), Box<Carbon::Outer::Inner>));
static_assert(sizeof(Carbon::Outer) == 16);
''';

// --- function_pointer_in_field.carbon

library "[[@TEST_NAME]]";

import Cpp library "animal.h";

class Outer {
  class Inner {
    fn Get() -> i32 { return 1; }
  }
  fn Get() -> i32 { return 2; }
  var a: Cpp.Function = Get;
  var b: Cpp.Function = Inner.Get;
}

inline Cpp '''
int Call(const Carbon::Outer& o) { return o.a() + o.b() + o.Get() + Carbon::Outer::Inner::Get(); }
''';

// --- enclosing_class_without_cpp_type.carbon

library "[[@TEST_NAME]]";

import Cpp;

// C++ has no type for the field, but doesn't need a complete `Outer`.
class Outer {
  class Inner { var i: i32; }
  var pair: (i32, i32);
}
fn Make() -> Outer.Inner { return {.i = 4}; }
fn MakeOuter() -> Outer*;

inline Cpp '''
int UseInner() { return Carbon::Make().i; }
bool UseOuter() { return Carbon::MakeOuter() == nullptr; }
''';

// --- fail_todo_size_of_enclosing_class.carbon

library "[[@TEST_NAME]]";

import Cpp;

class Outer {
  class Inner { var i: i32; }
  // CHECK:STDERR:        ╭─┤ fail_todo_size_of_enclosing_class.carbon:[[@LINE+30]]:7
  // CHECK:STDERR: ->     │   var pair: (i32, i32);
  // CHECK:STDERR:        ·       ━━━━━━━━┳━━━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: semantics TODO: `failed to map Carbon type to C++`
  // CHECK:STDERR:        ·                  ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╷ ╭── included from: fail_template_of_unfinished_class.carbon [InCppInclude]
  // CHECK:STDERR:        ├─┤ ./animal.h:12:5
  // CHECK:STDERR:        │ template <typename T> struct Box {
  // CHECK:STDERR:        ·                              ┬
  // CHECK:STDERR:        ·                              ╰──┤ in instantiation of template class
  // CHECK:STDERR:        ·                                 │ 'Box<Carbon::Main::Outer>' requested here
  // CHECK:STDERR:        ·                                 │ [CppInteropParseNote]
  // CHECK:STDERR:        │   explicit Box(const T& value);
  // CHECK:STDERR: ->     │   T value;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: field has incomplete type 'Carbon::Main::Outer'
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_template_of_unfinished_class.carbon
  // CHECK:STDERR:        │ class Outer {
  // CHECK:STDERR:        ·             ┬
  // CHECK:STDERR:        ·             ╰──┤ forward declaration of 'Carbon::Main::Outer'
  // CHECK:STDERR:        ·                │ [CppInteropParseNote]
  // CHECK:STDERR:        │   var box: Cpp.Box(Outer);
  // CHECK:STDERR:        ·            ───────┬──────
  // CHECK:STDERR:        ·                   ╰──┤ in completion of type `Cpp.Box` here [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var pair: (i32, i32);
}
fn Make() -> Outer.Inner { return {.i = 4}; }

inline Cpp '''
int UseInner() { return Carbon::Make().i; }
int SizeOfOuter() { return sizeof(Carbon::Outer); }
''';

// --- names_in_enclosing_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "animal.h";

class Outer {
  class Inner { var i: i32; }
  extend base: Cpp.Animal;
  fn Make() -> Inner { return {.i = 4}; }
}
class Plain {
  class Inner { var i: i32; }
}
fn Make() -> Outer.Inner { return {.i = 4}; }
fn MakePlain() -> Plain.Inner { return {.i = 4}; }

// The first line of each function needs the member class only. After that, C++
// finds the names of the base class and the implicit members.
inline Cpp '''
int UseBase() {
  int i = Carbon::Make().i;
  return i + Carbon::Outer::Count();
}
void UseImplicit() {
  int i = Carbon::MakePlain().i;
  Carbon::Plain& (Carbon::Plain::*assign)(const Carbon::Plain&) = &Carbon::Plain::operator=;
}
''';

// --- fail_template_of_unfinished_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "animal.h";

class Outer {
  var box: Cpp.Box(Outer);
}

// --- fail_todo_function_of_unfinished_class.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template <typename T> using Function = int (* _Nonnull)(T);
''';

// TODO: This is valid in C++, where the body of a function in a class is
// compiled after the class.
class Outer {
  fn Get(o: Outer) -> i32 { return o.i; }
  var i: i32;
  // CHECK:STDERR:        ╭─┤ fail_todo_function_of_unfinished_class.carbon:[[@LINE+46]]:34
  // CHECK:STDERR:        │ class Outer {
  // CHECK:STDERR:        · ──────┬──────
  // CHECK:STDERR:        ·       ╰──┤ class is incomplete within its definition
  // CHECK:STDERR:        ·          │ [ClassIncompleteWithinDefinition]
  // CHECK:STDERR:        │   fn Get(o: Outer) -> i32 { return o.i; }
  // CHECK:STDERR:        ·   ────────────┬────────────
  // CHECK:STDERR:        ·               ╰──┤ while building thunk calling this function [ThunkCallee]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var get: Cpp.Function(Outer) = Get;
  // CHECK:STDERR:        ·                                  ┳━━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: parameter has incomplete type
  // CHECK:STDERR:        ·                                     ┃        `Outer` in function definition
  // CHECK:STDERR:        ·                                     ┃        [IncompleteTypeInFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_function_of_unfinished_class.carbon:[[@LINE+30]]:34
  // CHECK:STDERR:        │ class Outer {
  // CHECK:STDERR:        · ──────┬──────
  // CHECK:STDERR:        ·       ╰──┤ class is incomplete within its definition
  // CHECK:STDERR:        ·          │ [ClassIncompleteWithinDefinition]
  // CHECK:STDERR:        │   fn Get(o: Outer) -> i32 { return o.i; }
  // CHECK:STDERR:        ·          ────┬───
  // CHECK:STDERR:        ·              ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var get: Cpp.Function(Outer) = Get;
  // CHECK:STDERR:        ·                                  ┳━━
  // CHECK:STDERR:        ·                                  ┗━━┫ error: forming value of incomplete type
  // CHECK:STDERR:        ·                                     ┃        `Outer`
  // CHECK:STDERR:        ·                                     ┃        [IncompleteTypeInValueConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_todo_function_of_unfinished_class.carbon:[[@LINE+14]]:34
  // CHECK:STDERR:        │ class Outer {
  // CHECK:STDERR:        ·             ┬
  // CHECK:STDERR:        ·             ╰──┤ definition of 'Carbon::Main::Outer' is not complete until the
  // CHECK:STDERR:        ·                │ closing '}'
  // CHECK:STDERR:        ·                │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var get: Cpp.Function(Outer) = Get;
  // CHECK:STDERR:        ·                                  ┳
  // CHECK:STDERR:        ·                                  ┗━━┫ error: variable has incomplete type
  // CHECK:STDERR:        ·                                     ┃        'Carbon::Main::Outer'
  // CHECK:STDERR:        ·                                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var get: Cpp.Function(Outer) = Get;
}

// --- fail_todo_member_of_generic_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "animal.h";

class Outer(T: type) {
  // CHECK:STDERR:        ╭─┤ fail_todo_member_of_generic_class.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   class Dog {
  // CHECK:STDERR:        ·   ━━━━━┳━━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: semantics TODO: `interop with class nested in generic class`
  // CHECK:STDERR:        ·           ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  class Dog {
    extend base: Cpp.Animal;
    var value: T;
  }
}

// CHECK:STDERR:        ╭─┤ fail_todo_member_of_generic_class.carbon:[[@LINE+10]]:54
// CHECK:STDERR: ->     │ fn Use(dog: Outer(i32).Dog*) { let unused age: i32 = dog->Legs(); }
// CHECK:STDERR:        ·                                                      ┳━━━━━━━━
// CHECK:STDERR:        ·                                                      ┗━━┫ error: call argument
// CHECK:STDERR:        ·                                                         ┃        of type `Dog`
// CHECK:STDERR:        ·                                                         ┃        is not
// CHECK:STDERR:        ·                                                         ┃        supported
// CHECK:STDERR:        ·                                                         ┃        [CppCallArgTypeNotSupported]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(dog: Outer(i32).Dog*) { let unused age: i32 = dog->Legs(); }
