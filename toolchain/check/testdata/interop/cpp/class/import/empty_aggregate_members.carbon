// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/empty_aggregate_members.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/empty_aggregate_members.carbon

// --- records.h

// An omitted aggregate member is copy-list-initialized from {}. Check the
// native expression as well as the corresponding Carbon conversion.
template<typename T, typename = decltype(T{})>
constexpr bool AcceptsBraces(int) { return true; }

template<typename T>
constexpr bool AcceptsBraces(...) { return false; }

struct Explicit {
  explicit Explicit() = default;
};

// The other constructor keeps each member a non-aggregate even in C++17.
struct Private {
  Private(int) {}
 private:
  Private() = default;
};

struct Deleted {
  Deleted(int) {}
  Deleted() = delete;
};

struct WithExplicit { [[no_unique_address]] Explicit member; };
struct WithPrivate { [[no_unique_address]] Private member; };
struct WithDeleted { [[no_unique_address]] Deleted member; };

static_assert(__is_trivially_constructible(WithExplicit));
static_assert(!AcceptsBraces<WithExplicit>(0));
static_assert(!AcceptsBraces<WithPrivate>(0));
static_assert(!AcceptsBraces<WithDeleted>(0));

inline int made = 0;
struct Quiet {};
struct Loud {
  Loud() { ++made; }
};
inline Quiet MakeQuiet() {
  ++made;
  return {};
}

union Inactive {
  [[no_unique_address]] Quiet first;
  [[no_unique_address]] Loud other;
};

union Active {
  [[no_unique_address]] Loud first;
  [[no_unique_address]] Quiet other;
};

union Selected {
  [[no_unique_address]] Quiet first;
  [[no_unique_address]] Quiet other = MakeQuiet();
};

static_assert(AcceptsBraces<Inactive>(0));
static_assert(AcceptsBraces<Active>(0));
static_assert(AcceptsBraces<Selected>(0));

// --- fail_explicit.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_explicit.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused h: Cpp.WithExplicit = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to
  // CHECK:STDERR:        ·      ┃        `Cpp.WithExplicit`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused h: Cpp.WithExplicit = {};
}

// --- fail_private.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_private.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused h: Cpp.WithPrivate = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to
  // CHECK:STDERR:        ·      ┃        `Cpp.WithPrivate`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused h: Cpp.WithPrivate = {};
}

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused h: Cpp.WithDeleted = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to
  // CHECK:STDERR:        ·      ┃        `Cpp.WithDeleted`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused h: Cpp.WithDeleted = {};
}

// --- inactive.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Clang selects the first field. The other field's constructor never runs.
fn F() {
  var unused u: Cpp.Inactive = {};
}

// --- fail_active.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Clang selects Loud here. Carbon cannot skip its constructor.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_active.carbon:[[@LINE+8]]:30
  // CHECK:STDERR: ->     │   var unused u: Cpp.Active = {};
  // CHECK:STDERR:        ·                              ┳━
  // CHECK:STDERR:        ·                              ┗━━┫ error: initializer for union `Cpp.Active` must
  // CHECK:STDERR:        ·                                 ┃        designate exactly one field; found 0
  // CHECK:STDERR:        ·                                 ┃        [UnionInitNotSingleField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused u: Cpp.Active = {};
}

// --- fail_selected.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// The second field's default initializer takes precedence over the first.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_selected.carbon:[[@LINE+9]]:32
  // CHECK:STDERR: ->     │   var unused u: Cpp.Selected = {};
  // CHECK:STDERR:        ·                                ┳━
  // CHECK:STDERR:        ·                                ┗━━┫ error: initializer for union `Cpp.Selected`
  // CHECK:STDERR:        ·                                   ┃        must designate exactly one field;
  // CHECK:STDERR:        ·                                   ┃        found 0
  // CHECK:STDERR:        ·                                   ┃        [UnionInitNotSingleField]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused u: Cpp.Selected = {};
}

// --- lists.h

namespace std {
template<typename T> class initializer_list {
  const T* data;
  __SIZE_TYPE__ size;
};
}

inline int calls = 0;
struct ListOnly {
  ListOnly(std::initializer_list<int>) { ++calls; }
};
struct Both {
  Both() = default;
  Both(std::initializer_list<int>) { ++calls; }
};

struct WithList { [[no_unique_address]] ListOnly member; };
struct WithBoth { [[no_unique_address]] Both member; };

static_assert(__is_same(decltype(WithList{}), WithList));
static_assert(__is_same(decltype(WithBoth{}), WithBoth));

// --- default_before_list.carbon

library "[[@TEST_NAME]]";

import Cpp library "lists.h";

// Empty braces use the trivial default constructor when it is available.
fn F() {
  var unused h: Cpp.WithBoth = {};
}

// --- fail_list_only.carbon

library "[[@TEST_NAME]]";

import Cpp library "lists.h";

// Without that constructor, even the empty list calls user code.
fn F() {
  // CHECK:STDERR:        ╭─┤ fail_list_only.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   var unused h: Cpp.WithList = {};
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `{}` to
  // CHECK:STDERR:        ·      ┃        `Cpp.WithList`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused h: Cpp.WithList = {};
}
