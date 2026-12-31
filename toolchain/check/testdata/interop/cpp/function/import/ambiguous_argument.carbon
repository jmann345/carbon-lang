// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++23
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/function/import/ambiguous_argument.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/function/import/ambiguous_argument.carbon

// --- two.h

// For `bool` or `long`, neither conversion function is better.
struct Two {
  operator int() const;
  operator double() const;
};

// --- not_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp library "two.h";
inline Cpp '''
void TakeInt(int);
void Overloaded(bool);
void Overloaded(Two);
''';

fn Call(t: Cpp.Two) {
  Cpp.TakeInt(t);
  Cpp.Overloaded(t);
}

// --- fail_function.carbon

library "[[@TEST_NAME]]";

import Cpp library "two.h";
inline Cpp '''
void Value(bool);
void ConstRef(const bool&);
void RValueRef(long&&);
void Second(int, long, bool = true);
template <class T> void Template(T, bool);
void Variadic(bool, ...);
void Overloaded(bool);
void Overloaded(void*);
''';

fn Call(t: Cpp.Two) {
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+19]]:13
  // CHECK:STDERR:        │ void Value(bool);
  // CHECK:STDERR:        ·                ┬
  // CHECK:STDERR:        ·                ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Value(t);
  // CHECK:STDERR:        ·             ┳
  // CHECK:STDERR:        ·             ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Value(t);
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+21]]:16
  // CHECK:STDERR:        │ void ConstRef(const bool&);
  // CHECK:STDERR:        ·                          ┬
  // CHECK:STDERR:        ·                          ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                             │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.ConstRef(t);
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ error: reference initialization of type 'const bool &' with
  // CHECK:STDERR:        ·                   ┃        initializer of type 'const Two' is ambiguous
  // CHECK:STDERR:        ·                   ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.ConstRef(t);
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+21]]:17
  // CHECK:STDERR:        │ void RValueRef(long&&);
  // CHECK:STDERR:        ·                      ┬
  // CHECK:STDERR:        ·                      ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                         │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.RValueRef(t);
  // CHECK:STDERR:        ·                 ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: reference initialization of type 'long &&' with
  // CHECK:STDERR:        ·                    ┃        initializer of type 'const Two' is ambiguous
  // CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.RValueRef(t);
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+20]]:17
  // CHECK:STDERR:        │ void Second(int, long, bool = true);
  // CHECK:STDERR:        ·                      ┬
  // CHECK:STDERR:        ·                      ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                         │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Second(1, t);
  // CHECK:STDERR:        ·                 ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: conversion from 'const Two' to 'long' is ambiguous
  // CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Second(1, t);
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+20]]:19
  // CHECK:STDERR:        │ template <class T> void Template(T, bool);
  // CHECK:STDERR:        ·                                         ┬
  // CHECK:STDERR:        ·                                         ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                                            │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Template(1, t);
  // CHECK:STDERR:        ·                   ┳
  // CHECK:STDERR:        ·                   ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·                      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Template(1, t);
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+19]]:16
  // CHECK:STDERR:        │ void Variadic(bool, ...);
  // CHECK:STDERR:        ·                   ┬
  // CHECK:STDERR:        ·                   ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Variadic(t);
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·                   ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Variadic(t);
  // CHECK:STDERR:        ╭─┤ fail_function.carbon:[[@LINE+20]]:18
  // CHECK:STDERR:        │ void Overloaded(bool);
  // CHECK:STDERR:        ·                     ┬
  // CHECK:STDERR:        ·                     ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                        │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Overloaded(t);
  // CHECK:STDERR:        ·                  ┳
  // CHECK:STDERR:        ·                  ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·                     ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Overloaded(t);
}

// --- fail_list.carbon

library "[[@TEST_NAME]]";

import Cpp library "two.h";
inline Cpp '''
void Array(const bool (&)[2]);
''';

fn Call(t: Cpp.Two) {
  // CHECK:STDERR:        ╭─┤ fail_list.carbon:[[@LINE+40]]:14
  // CHECK:STDERR: ->     │   Cpp.Array((t, t));
  // CHECK:STDERR:        ·              ┳
  // CHECK:STDERR:        ·              ┗━━┫ error: conversion from 'const Two' to 'const bool' is
  // CHECK:STDERR:        ·                 ┃        ambiguous
  // CHECK:STDERR:        ·                 ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_list.carbon:[[@LINE+24]]:17
  // CHECK:STDERR:        │ void Array(const bool (&)[2]);
  // CHECK:STDERR:        ·                         ┬
  // CHECK:STDERR:        ·                         ╰──┤ in initialization of temporary of type 'const
  // CHECK:STDERR:        ·                         │  │ bool[2]' created to list-initialize this reference
  // CHECK:STDERR:        ·                         │  │ [CppInteropParseNote]
  // CHECK:STDERR:        ·                         ╰────┤ passing argument to parameter here
  // CHECK:STDERR:        ·                              │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Array((t, t));
  // CHECK:STDERR:        ·                 ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: conversion from 'const Two' to 'const bool' is
  // CHECK:STDERR:        ·                    ┃        ambiguous
  // CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Array((t, t));
}

// --- fail_class.carbon

library "[[@TEST_NAME]]";

import Cpp library "two.h";
inline Cpp '''
struct C {
  C(bool);
  C(int, bool);
  void Method(bool) const;
  static void Static(bool);
  void ExplicitObject(this const C& self, bool);
};
struct ToBool {
  void ExplicitObject(this bool self);
  operator int() const;
  operator double() const;
};
''';

fn Call(c: Cpp.C, t: Cpp.Two) {
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+19]]:11
  // CHECK:STDERR:        │   C(bool);
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.C.C(t);
  // CHECK:STDERR:        ·           ┳
  // CHECK:STDERR:        ·           ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.C.C(t);
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+19]]:3
  // CHECK:STDERR:        │   C(bool);
  // CHECK:STDERR:        ·         ┬
  // CHECK:STDERR:        ·         ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   t as Cpp.C;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  t as Cpp.C;
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+19]]:7
  // CHECK:STDERR:        │   C(int, bool);
  // CHECK:STDERR:        ·              ┬
  // CHECK:STDERR:        ·              ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   (1, t) as Cpp.C;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  (1, t) as Cpp.C;
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+19]]:12
  // CHECK:STDERR:        │   void Method(bool) const;
  // CHECK:STDERR:        ·                   ┬
  // CHECK:STDERR:        ·                   ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.Method(t);
  // CHECK:STDERR:        ·            ┳
  // CHECK:STDERR:        ·            ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.Method(t);
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+20]]:16
  // CHECK:STDERR:        │   static void Static(bool);
  // CHECK:STDERR:        ·                          ┬
  // CHECK:STDERR:        ·                          ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                             │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.C.Static(t);
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·                   ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.C.Static(t);
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+22]]:20
  // CHECK:STDERR:        │   void ExplicitObject(this const C& self, bool);
  // CHECK:STDERR:        ·                                               ┬
  // CHECK:STDERR:        ·                                               ╰──┤ passing argument to parameter
  // CHECK:STDERR:        ·                                                  │ here
  // CHECK:STDERR:        ·                                                  │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   c.ExplicitObject(t);
  // CHECK:STDERR:        ·                    ┳
  // CHECK:STDERR:        ·                    ┗━━┫ error: conversion from 'const Two' to 'bool' is
  // CHECK:STDERR:        ·                       ┃        ambiguous
  // CHECK:STDERR:        ·                       ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.ExplicitObject(t);
}

fn CallOnObject(t: Cpp.ToBool) {
  // CHECK:STDERR:        ╭─┤ fail_class.carbon:[[@LINE+18]]:3
  // CHECK:STDERR:        │   void ExplicitObject(this bool self);
  // CHECK:STDERR:        ·                                 ┬
  // CHECK:STDERR:        ·                                 ╰──┤ passing argument to parameter 'self' here
  // CHECK:STDERR:        ·                                    │ [CppInteropParseNote]
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   t.ExplicitObject();
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: conversion from 'const ToBool' to 'bool' is ambiguous
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  t.ExplicitObject();
}

// --- fail_constructors.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// For an `int`, neither constructor is better.
struct Number {
  Number(long);
  Number(short);
};
void Value(Number);
void ConstRef(const Number&);
void RValueRef(Number&&);
''';

fn Call(n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_constructors.carbon:[[@LINE+18]]:13
  // CHECK:STDERR:        │   Number(long);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        │   Number(short);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        │ };
  // CHECK:STDERR:        │ void Value(Number);
  // CHECK:STDERR:        ·                  ┬
  // CHECK:STDERR:        ·                  ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.Value(n);
  // CHECK:STDERR:        ·             ┳
  // CHECK:STDERR:        ·             ┗━━┫ error: conversion from 'int' to 'Number' is ambiguous
  // CHECK:STDERR:        ·                ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.Value(n);
  // Overload resolution doesn't report these. The initialization does.
  // CHECK:STDERR:        ╭─┤ fail_constructors.carbon:[[@LINE+14]]:16
  // CHECK:STDERR:        │   Number(long);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        │   Number(short);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.ConstRef(n);
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ error: conversion from 'int' to 'const Number' is ambiguous
  // CHECK:STDERR:        ·                   ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.ConstRef(n);
  // CHECK:STDERR:        ╭─┤ fail_constructors.carbon:[[@LINE+14]]:16
  // CHECK:STDERR:        │   Number(long);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        │   Number(short);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.ConstRef(5);
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ error: conversion from 'int' to 'const Number' is ambiguous
  // CHECK:STDERR:        ·                   ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.ConstRef(5);
  // CHECK:STDERR:        ╭─┤ fail_constructors.carbon:[[@LINE+14]]:17
  // CHECK:STDERR:        │   Number(long);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        │   Number(short);
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate constructor [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.RValueRef(n);
  // CHECK:STDERR:        ·                 ┳
  // CHECK:STDERR:        ·                 ┗━━┫ error: conversion from 'int' to 'Number' is ambiguous
  // CHECK:STDERR:        ·                    ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.RValueRef(n);
}

// --- constructor_is_better.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Source;
struct Any {
  Any(int);
  template <class T> Any(T&&);
};
struct Source {
  operator Any() const;
  operator const Any() const;
  operator Any&&() const;
};
void ConstRef(const Any&);
void RValueRef(Any&&);
''';

// Overload resolution only considers the conversion functions, which are equally
// good. The initialization also considers the constructors.
fn Call() {
  var s: Cpp.Source = Cpp.Source.Source();
  Cpp.ConstRef(s);
  Cpp.RValueRef(s);
}

// --- warns_once.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Source;
struct Any {
  Any(int);
  template <class T> [[deprecated]] Any(T&&);
};
struct Source {
  operator Any() const;
  operator const Any() const;
};
void ConstRef(const Any&);
''';

fn Call() {
  var s: Cpp.Source = Cpp.Source.Source();
  // CHECK:STDERR:        ╭─┤ warns_once.carbon:[[@LINE+18]]:16
  // CHECK:STDERR:        │   template <class T> {{\[\[}}deprecated]] Any(T&&);
  // CHECK:STDERR:        ·                        ┬
  // CHECK:STDERR:        ·                        ╰──┤ 'Any<Source &>' has been explicitly marked
  // CHECK:STDERR:        ·                           │ deprecated here
  // CHECK:STDERR:        ·                           │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ void ConstRef(const Any&);
  // CHECK:STDERR:        ·                         ┬
  // CHECK:STDERR:        ·                         ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Cpp.ConstRef(s);
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ warning: 'Any<Source &>' is deprecated
  // CHECK:STDERR:        ·                   ┃          [CppInteropParseWarning]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.ConstRef(s);
}

// --- fail_operator.carbon

library "[[@TEST_NAME]]";

import Cpp library "two.h";
inline Cpp '''
struct X {
  int operator-(long) const;
  int operator[](long) const;
  X& operator+=(long);
  X& operator=(long);
};
int operator+(X, bool);
''';

fn Call(ref x: Cpp.X, t: Cpp.Two) {
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+20]]:7
  // CHECK:STDERR:        │ int operator+(X, bool);
  // CHECK:STDERR:        ·                      ┬
  // CHECK:STDERR:        ·                      ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                         │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x + t;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: conversion from 'const Two' to 'bool' is ambiguous
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x + t;
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+20]]:7
  // CHECK:STDERR:        │   int operator-(long) const;
  // CHECK:STDERR:        ·                     ┬
  // CHECK:STDERR:        ·                     ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                        │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x - t;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: conversion from 'const Two' to 'long' is ambiguous
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x - t;
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+20]]:5
  // CHECK:STDERR:        │   int operator[](long) const;
  // CHECK:STDERR:        ·                      ┬
  // CHECK:STDERR:        ·                      ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                         │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x[t];
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: conversion from 'const Two' to 'long' is ambiguous
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x[t];
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+20]]:8
  // CHECK:STDERR:        │   X& operator+=(long);
  // CHECK:STDERR:        ·                     ┬
  // CHECK:STDERR:        ·                     ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                        │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x += t;
  // CHECK:STDERR:        ·        ┳
  // CHECK:STDERR:        ·        ┗━━┫ error: conversion from 'const Two' to 'long' is ambiguous
  // CHECK:STDERR:        ·           ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x += t;
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+19]]:7
  // CHECK:STDERR:        │   X& operator=(long);
  // CHECK:STDERR:        ·                    ┬
  // CHECK:STDERR:        ·                    ╰──┤ passing argument to parameter here [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   x = t;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: conversion from 'const Two' to 'long' is ambiguous
  // CHECK:STDERR:        ·          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  x = t;
}

fn Subtract[T: type, U: Core.SubWith(T) where .Result = i32](u: U, t: T)
    -> i32 {
  return u - t;
}

fn CallGeneric(x: Cpp.X, t: Cpp.Two) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_operator.carbon:[[@LINE+25]]:23
  // CHECK:STDERR:        │   int operator-(long) const;
  // CHECK:STDERR:        ·                     ┬
  // CHECK:STDERR:        ·                     ╰──┤ passing argument to parameter here
  // CHECK:STDERR:        ·                        │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Subtract[T: type, U: Core.SubWith(T) where .Result = i32](u: U, t: T)
  // CHECK:STDERR:        ·    ────┬───
  // CHECK:STDERR:        ·        ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·           │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Subtract(x, t);
  // CHECK:STDERR:        ·                       ┳
  // CHECK:STDERR:        ·                       ┗━━┫ error: conversion from 'Two' to 'long' is ambiguous
  // CHECK:STDERR:        ·                          ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./two.h
  // CHECK:STDERR:        │   operator int() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   operator double() const;
  // CHECK:STDERR:        ·   ┬
  // CHECK:STDERR:        ·   ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Subtract(x, t);
}

// --- fail_swap.carbon

library "[[@TEST_NAME]]";

import Cpp library "two.h";
inline Cpp '''
void swap(bool, bool);
''';

fn Swap[T: Core.Swap](ref a: T, ref b: T) { a.(Core.Swap.Op)(ref b); }

// `Two` has no `swap` that C++ can call.
fn Call(ref a: Cpp.Two, ref b: Cpp.Two) {
  // CHECK:STDERR:        ╭─┤ fail_swap.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn Swap[T: Core.Swap](ref a: T, ref b: T) { a.(Core.Swap.Op)(ref b); }
  // CHECK:STDERR:        ·    ──┬─
  // CHECK:STDERR:        ·      ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·         │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Swap(ref a, ref b);
  // CHECK:STDERR:        ·   ━━┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot convert type `Cpp.Two` into type implementing `Core.Swap`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Swap(ref a, ref b);
}

// --- fail_no_object.carbon

library "[[@TEST_NAME]]";

import Cpp;
inline Cpp '''
struct C {
  void Method(int) const;
  void ExplicitObject(this const C& self, int);
};
''';

fn Call() {
  // CHECK:STDERR:        ╭─┤ fail_no_object.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.C.Method(1);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: call to non-static member function without an object argument
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.C.Method(1);
  // CHECK:STDERR:        ╭─┤ fail_no_object.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   Cpp.C.ExplicitObject(1);
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: call to explicit member function without an object argument
  // CHECK:STDERR:        ·      ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Cpp.C.ExplicitObject(1);
}
