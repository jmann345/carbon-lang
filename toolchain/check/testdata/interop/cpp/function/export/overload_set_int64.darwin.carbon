// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=arm64-apple-darwin
//
// AUTOUPDATE

// 64-bit Darwin is LP64, but its `int64_t` is `long long`: an exported `i64`
// parameter is a C++ `long long` there, and `long` is a different type. The
// sibling `overload_set.carbon` runs on the host target; this file pins the
// Darwin mapping so that every host checks it.

// --- int64_is_long_long.carbon

library "[[@TEST_NAME]]";

import Cpp;

overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// Both arguments have type `long long`, an exact match for the `i64` member.
// Were that member exported as `F(long)`, each call would be ambiguous with
// `F(bool)`.
inline Cpp '''
inline int CallWithInt64() {
  return Carbon::F(static_cast<__INT64_TYPE__>(7));
}
inline int CallWithLongLong() { return Carbon::F(7LL); }
''';

//@dump-sem-ir-begin
fn Use() -> i32 { return Cpp.CallWithInt64() + Cpp.CallWithLongLong(); }
//@dump-sem-ir-end

// --- fail_long_is_not_int64.carbon

library "[[@TEST_NAME]]";

import Cpp;

overload fn F(unused x: i64) -> i32 { return 1; }
overload fn F(unused b: bool) -> i32 { return 2; }

// `long -> long long` and `long -> bool` are both Conversion rank, so a `long`
// argument selects neither member.
inline Cpp '''
inline int CallWithLong() { return Carbon::F(7L); }
''';
