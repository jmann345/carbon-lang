// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/overlapping_constructor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/overlapping_constructor.carbon

// --- records.h

struct Less {
  bool operator()(int a, int b) const { return a < b; }
};

struct Sorter {
  [[no_unique_address]] Less less;
  int Min(int a, int b) const { return less(a, b) ? a : b; }
};

struct alignas(16) Table {
  [[no_unique_address]] Sorter sorter;
};
static_assert(__is_empty(Sorter) && __is_aggregate(Sorter));
static_assert(__is_empty(Table) && __is_aggregate(Table));
static_assert(__is_trivially_constructible(Sorter));
static_assert(__is_trivially_constructible(Table));

inline int made = 0;
struct Loud {
  Loud() { ++made; }
};

struct Holder {
  [[no_unique_address]] Loud loud;
};

struct Wrapper {
  [[no_unique_address]] Holder holder;
};
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
static_assert(__is_empty(Wrapper) && __is_aggregate(Wrapper));
static_assert(!__is_trivially_constructible(Holder));
static_assert(!__is_trivially_constructible(Wrapper));

// --- trivial.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn Direct() -> Cpp.Sorter {
  return {};
}

fn Nested() -> Cpp.Table {
  return {};
}

// --- fail_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Empty braces would skip Loud's constructor.
fn Direct() {
  // CHECK:STDERR:        ╭─┤ fail_constructor.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused h: Cpp.Holder = {};
  // CHECK:STDERR:        ·   ━┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Holder`
  // CHECK:STDERR:        ·       ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused h: Cpp.Holder = {};
}

// --- fail_nested_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Holder declares no constructor of its own, but initializing it must
// still construct its member.
fn Nested() {
  // CHECK:STDERR:        ╭─┤ fail_nested_constructor.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   var unused w: Cpp.Wrapper = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to `Cpp.Wrapper`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused w: Cpp.Wrapper = {};
}
