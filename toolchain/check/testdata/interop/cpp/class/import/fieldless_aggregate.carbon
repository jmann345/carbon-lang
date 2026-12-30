// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE

// --- records.h

struct alignas(16) Tag {
  unsigned : 0;
};

union alignas(8) Empty {
  unsigned : 0;
};

union Active {
  unsigned : 0;
  int n;
};

struct Built {
  Built() {}
};

struct Base {};
struct Derived : Base {};

struct Bits {
  unsigned : 0;
  unsigned n : 3;
};

struct Storage {
  unsigned : 0;
  unsigned : 3;
};

union Constructed {
  int n;
  Constructed() : n(42) {}
};

// --- separator_only.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// These separators do not supply any fields to initialize.
fn Tags() -> array(Cpp.Tag, 2) {
  let blank: {} = {};
  return (blank, {});
}

fn MakeEmpty() -> Cpp.Empty {
  //@dump-sem-ir-begin
  return {};
  //@dump-sem-ir-end
}

// A real member of a union still needs its own store.
fn FormActive() {
  //@dump-sem-ir-begin
  var unused x: const Cpp.Active = {.n = 42};
  //@dump-sem-ir-end
}

// --- nested_constant.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

class Box {
  var tag: Cpp.Tag;
  var slot: Cpp.Empty;
}

// The class and union subobjects can both occur in an aggregate constant.
//@dump-sem-ir-begin
alias Folded = {.tag = {}, .slot = {}} as Box;
//@dump-sem-ir-end

// --- fail_empty_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Empty braces cannot bypass a user-provided constructor.
fn F() {
  var unused x: Cpp.Built = {};
}

// --- fail_empty_base.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// Even an empty base is an aggregate element.
fn F() {
  var unused x: Cpp.Derived = {};
}

// --- fail_bit_field.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// A field omitted from the imported layout is still a field in C++.
fn F() {
  var unused x: Cpp.Bits = {};
}

// --- fail_unnamed_storage.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

// An unnamed field of positive width is not a zero-width separator.
fn F() {
  var unused x: Cpp.Storage = {};
}

// --- fail_missing_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  var unused x: Cpp.Active = {};
}

// --- fail_unexpected_member.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  var unused x: Cpp.Empty = {.n = 1};
}

// --- fail_union_constructor.carbon

library "[[@TEST_NAME]]";

import Cpp library "records.h";

fn F() {
  var unused x: Cpp.Constructed = {.n = 1};
}
