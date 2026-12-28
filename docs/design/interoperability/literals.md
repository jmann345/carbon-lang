# C++ interop type mapping for literals

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

<!-- toc -->

## Table of contents

-   [Overview](#overview)
-   [Carbon to C++ type mapping](#carbon-to-c-type-mapping)
    -   [Integer literals](#integer-literals)
    -   [Floating-point literals](#floating-point-literals)
    -   [String literals](#string-literals)
-   [C++ to Carbon type mapping](#c-to-carbon-type-mapping)
    -   [Integer literals](#integer-literals-1)
    -   [Floating-point literals](#floating-point-literals-1)
-   [Alternatives considered](#alternatives-considered)
-   [References](#references)

<!-- tocstop -->

## Overview

The behavior of literals that participate in interop depends on the direction of
interop, but generally follows C++ rules:

-   **Carbon literal to C++ type**: A Carbon literal will be given a C++ type
    according to the C++ rules when used in C++ context, such as calling a C++
    function. The fork first offers a [string literal](#string-literals)
    as a counted view, so an overload taking a view can win where a native
    C++ literal selects a pointer.
-   **C++ literal to Carbon type**: A C++ literal will be given a C++ type
    following the C++ rules, which will then be mapped to a Carbon type as
    defined in
    [primitive types mapping](/proposals/p005448-carbon-c-interop-primitive-types.md#carbon-primitive-types).
    -   For example, `1` becomes `int` according to C++ rules, and `int` maps to
        `i32` in Carbon.

This is used:

-   During overload resolution of C++ functions, when a C++ function is called
    from Carbon with a literal as an argument.
-   When importing C++ macros to Carbon, such as macros defining constants where
    the constant is a literal.

## Carbon to C++ type mapping

### Integer literals

Because there are no suffixes in Carbon for the integer types, a Carbon decimal
integer literal will follow the C++ rules for decimal integers. Carbon also
doesn't make a distinction between hexadecimal and binary literals for interop,
so these literals will also follow the C++ rules for decimal integers without a
suffix.

The first type from the following list in which the literal's value can fit is
selected:

-   `int`
-   `long`
-   `long long`
-   `__int128`

If the value doesn’t fit in any of these types, the program is ill-formed and
diagnosed with an error. This matches the C++ standard behavior rather than
Clang's `-Wimplicitly-unsigned-literal` behavior.

Because decimal numbers are most commonly used as integer literals, this should
match most existing C++ calls. To match a C++ call with a non-decimal literal
argument expecting an unsigned type, an explicit unsigned type must be provided
in Carbon. For example:

```carbon
Cpp.f(0xDEADBEEF as u32);
```

### Floating-point literals

As there are no suffixes in Carbon for the floating-point literals, a Carbon
floating-point literal will map to C++ `double`. If the value doesn’t fit in
`double`, the program is ill-formed.

### String literals

> Fork decision [F-078](/fork/decision-log.md) for calls and operators
> imported from C++ and for initialization of a C++ class. The retry
> described here is pending implementation.

A Carbon string literal has type `str`. First use the ordinary
[`std::string_view` mapping](README.md#stdstring_view-and-str). For example,
given overloads taking `std::string_view`, `std::string` and `const char*`,
the view overload wins. A native C++ literal selects the pointer.

A **direct string literal with no zero byte** can also supply an array.
Parentheses and an identity conversion such as `"text" as str` leave it
direct. Only a whole argument, operator operand or initializer qualifies.
Do not reinterpret a literal nested inside a tuple or struct. In particular,
passing `("abc", "de")` to a C++ function taking a string must not turn two
unrelated arrays into an iterator pair. The same boundary applies when
initializing a Carbon aggregate. In `var c: C = {.s = "a"};` the nested
literal stays a view even if the field has a C++ class type. An explicit
constructor call in that field can take a direct literal argument.

A name, a projection and a call returning `str` keep their view
interpretation, even when the bytes are known at compile time. This includes
a C++ string macro used by name, such as `Cpp.VERSION`. An arbitrary view
can end in the middle of a buffer.

If the view mapping is unavailable or there is no viable C++ candidate,
repeat [overload resolution](README.md#overload-resolution) once with
**all** eligible literals as arrays. Leave every other argument unchanged.
Use the conversions of the selected candidate to initialize the arguments.
An ambiguity, a deleted or inaccessible selection, or a failure to perform a
selected conversion is final.

For example, consider this overload set.

```cpp
template <typename X> int G(X);
int G(const char*);
```

When `<string_view>` makes the view mapping available, `Cpp.G("a")` selects
the template with `X` equal to `std::string_view`. Without that mapping the
array retry selects the non-template pointer overload. Adding a header can
therefore change which overload runs.

Apply the same rule to an operator before falling back to a Carbon
implementation. For example, if a C++ string accepts the view in
`s += "cd"`, keep that selection. If no C++ candidate accepts the view in
`s + "cd"`, try the array before looking for a Carbon addition. An imported
class initializer, including a function result in a `return`, follows the
same rule.

A successful array retry takes precedence over a Carbon operator
implementation or a Carbon `ImplicitAs` conversion to the C++ class. This
can change an existing program that uses a Carbon fallback. For example,
`s + "cd"` selects a viable C++ `operator+(S, const char*)` before a
Carbon `impl Cpp.S as Core.AddWith(str)`. Similarly, when initializing an
`S` from `"cd"`, a viable C++ converting constructor `S(const char*)`
wins before `impl str as Core.ImplicitAs(Cpp.S)`. A name of type `str`
keeps the previous fallback in both examples.

The toolchain does not support calls through C++ ellipses yet. When it
does, a literal matched to `...` in the view pass must count as a miss. A
counted view through `...` cannot supply the pointer expected by `%s`.
Only a literal eligible for the array interpretation can supply such an
argument. Selecting an ellipsis for a literal still represented as a view
is an error.

In the second interpretation, a literal of `N` bytes is a C++ lvalue of type
`const char[N + 1]` with static storage duration. Its contents are the
[Carbon bytes](../lexical_conventions/string_literals.md#encoding) followed
by one zero byte, even for the empty literal. UTF-8 and arbitrary escaped
bytes undergo no validation or transcoding. Array decay provides a non-null
`const char*` that remains valid after the call. The array cannot supply a
writable `char*`.

With just `const char*` and `std::string` overloads, array decay wins over a
converting constructor. With just `bool` and `std::string` overloads, the
standard conversion of the pointer to `bool` also wins over construction of
a string. With only a `std::string` parameter, its non-`explicit` constructor
initializes the parameter directly. A `const std::string&`
parameter binds to a temporary owner with the usual
[temporary lifetime](../ownership.md#the-rules). The reference cannot be
used after that owner dies. A returned `std::string` belongs to the caller.

```carbon
import Cpp inline '''c++
#include <string>
#include <string_view>
inline void Save(std::string) {}
inline void Read(const std::string&) {}
inline void Parse(const char*) {}
''';

fn Message() -> Cpp.std.string { return "ready"; }

fn Use(s: str) {
  Cpp.Save("hello");
  Cpp.Read("hello");
  Cpp.Parse("42");
  Cpp.Save(Cpp.std.string.basic_string(s));
  Cpp.Save(Cpp.std.string.basic_string("a\0b"));
}
```

Explicit construction from a view, including `s as Cpp.std.string`, may use
an `explicit` constructor. It copies all the bytes, including the zero in the
three-byte example above. Passing `"a\0b"` directly to `Parse` or `Save` is
ill-formed because a null-terminated conversion would lose the suffix. These
rules add no implicit conversion from `str` to an owning string or pointer in
Carbon's type system.

## C++ to Carbon type mapping

### Integer literals

A C++ integer literal will be given a C++ integer type following the C++ rules,
which is then mapped to a Carbon type as defined in the
[primitive types mapping](/proposals/p005448-carbon-c-interop-primitive-types.md#carbon-primitive-types).

| C++ literal suffix                      | Carbon type with decimal C++ integer literals                     | Carbon type with hexadecimal, binary and octal C++ integer literals                                       |
| --------------------------------------- | ----------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| (none)                                  | `Cpp.int`, `Cpp.long`, `Cpp.long_long`                            | `Cpp.int`, `Cpp.unsigned_int`, `Cpp.long`, `Cpp.unsigned_long`, `Cpp.long_long`, `Cpp.unsigned_long_long` |
| `u` or `U`                              | `Cpp.unsigned_int`, `Cpp.unsigned_long`, `Cpp.unsigned_long_long` | `Cpp.unsigned_int`, `Cpp.unsigned_long`, `Cpp.unsigned_long_long`                                         |
| `l` or `L`                              | `Cpp.long`, `Cpp.long_long`                                       | `Cpp.long`, `Cpp.unsigned_long`, `Cpp.long_long`, `Cpp.unsigned_long_long`                                |
| `u` or `U` and `l` or `L`               | `Cpp.unsigned_long`, `Cpp.unsigned_long_long`                     | `Cpp.unsigned_long`, `Cpp.unsigned_long_long`                                                             |
| `ll` or `LL`                            | `Cpp.long_long`                                                   | `Cpp.long_long`, `Cpp.unsigned_long_long`                                                                 |
| `u` or `U` and `ll` or `LL`             | `Cpp.unsigned_long_long`                                          | `Cpp.unsigned_long_long`                                                                                  |
| `z` or `Z` (since C++23)                | `Cpp.uintptr_t`                                                   | `Cpp.uintptr_t`, `Cpp.size_t`                                                                             |
| `u` or `U` and `z` or `Z` (since C++23) | `Cpp.size_t`                                                      | `Cpp.size_t`                                                                                              |

### Floating-point literals

A C++ floating literal will be given a C++ type following the C++ rules, which
is then mapped to a Carbon type as defined in
[primitive types mapping](/proposals/p005448-carbon-c-interop-primitive-types.md#carbon-primitive-types).
:

| C++ floating-point literal suffix | Carbon floating-point literal type |
| --------------------------------- | ---------------------------------- |
| (none)                            | `f64`                              |
| `f` or `F`                        | `f32`                              |
| `l` or `L`                        | `Cpp.long_double`                  |
| `f16` or `F16` (since C++23)      | `f16`                              |
| `f32` or `F32` (since C++23)      | TBD                                |
| `f64` or `F64` (since C++23)      | TBD                                |
| `f128` or `F128` (since C++23)    | `f128`                             |
| `bf16` or `BF16` (since C++23)    | TBD                                |

## Alternatives considered

Carbon to C++ type mapping

-   [Use the C++ standard rules for hexadecimal and binary literals](/proposals/p006668-c-interop-type-mapping-for-integer-and-floating-point-literals.md#use-the-c-standard-rules-for-hexadecimal-and-binary-literals)
-   [Use the Clang way of determining the type](/proposals/p006668-c-interop-type-mapping-for-integer-and-floating-point-literals.md#use-the-clang-way-of-determining-the-type)

C++ to Carbon type mapping

-   [Use Carbon literal types](/proposals/p006668-c-interop-type-mapping-for-integer-and-floating-point-literals.md#use-carbon-literal-types)

## References

-   [Proposal #144: Numeric literal semantics](https://github.com/carbon-language/carbon-lang/pull/144)
-   [Proposal #5448: Carbon / C++ interop primitive types](https://github.com/carbon-language/carbon-lang/pull/5448)
-   [Proposal #6668: C++ interop type mapping for integer and floating-point literals](https://github.com/carbon-language/carbon-lang/pull/6668)
