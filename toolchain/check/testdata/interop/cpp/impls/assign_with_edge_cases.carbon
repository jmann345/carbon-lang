// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/impls/assign_with_edge_cases.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/impls/assign_with_edge_cases.carbon

// --- types.h

struct NoConversion {};

// Nothing instantiates `R<short>` before the query in
// `uninstantiated_class_operand.carbon`.
template <typename T>
struct R {
  auto operator=(const R&) -> R&;
};
using RShort = R<short>;

struct FromRShort {
  auto operator=(const R<short>&) -> FromRShort&;
};

struct ByValue {
  ByValue(const ByValue&);
  ~ByValue();
  auto operator=(ByValue) -> ByValue&;
};

struct Copyable {
  auto operator=(const Copyable&) -> Copyable&;
};

// --- generic.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

interface IsAssignableFrom(U: type) {
  let Result: bool;
}

final impl forall [U: type, T: Core.AssignWith(U)] T as IsAssignableFrom(U)
    where .Result = true {}
impl forall [U: type, T: type] T as IsAssignableFrom(U)
    where .Result = false {}

fn AssertAssignableFrom(generic U: type,
                        unused generic T: IsAssignableFrom(U)
                            where .Result = true) {}

// --- carbon_generic_class_operand.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

class Box(T: type) {
  var v: T;
}

impl Cpp.NoConversion as Core.AssignWith(Box(i32)) {
  fn Op(unused ref self, unused other: Box(i32)) {}
}

fn F(ref a: Cpp.NoConversion, b: Box(i32)) {
  //@dump-sem-ir-begin
  AssignFrom(ref a, b);
  //@dump-sem-ir-end
}

// --- uninstantiated_class_operand.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F() {
  //@dump-sem-ir-begin
  AssertAssignableFrom(Cpp.RShort, Cpp.FromRShort);
  //@dump-sem-ir-end
}

// --- by_value_operator.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.ByValue, b: Cpp.ByValue) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

// --- fail_error_operand.carbon

library "[[@TEST_NAME]]";

import library "generic";
import Cpp library "types.h";

fn F(ref a: Cpp.Copyable, b: Undeclared) {
  AssignFrom(ref a, b);
}
