// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign.carbon

// --- assign_cpp.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  int value;
  explicit Cell(int v) : value(v) {}
  Cell(const Cell&) = default;
  Cell(Cell&&) = default;
  static auto Make(int v) -> Cell { return Cell(v); }
  auto operator=(int n) -> Cell&;
  auto operator=(const Cell& other) -> Cell&;
  auto operator=(Cell&& other) -> Cell&;
};

struct RefQual {
  int value;
  explicit RefQual(int v) : value(v) {}
  static auto Make(int v) -> RefQual { return RefQual(v); }
  auto operator=(int n) & -> RefQual&;
};
''';

fn AssignGeneric[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn TestDirectAndGeneric(x: i32) {
  //@dump-sem-ir-begin
  var c1: Cpp.Cell = Cpp.Cell.Make(1);
  var c2: Cpp.Cell = Cpp.Cell.Make(2);
  var rq: Cpp.RefQual = Cpp.RefQual.Make(3);

  c1 = 42;
  c1 = c2;
  c1 = Cpp.Cell.Make(99);
  rq = x;

  AssignGeneric(ref c1, x);
  AssignGeneric(ref rq, x);
  AssignSame(ref c1, c2);
  //@dump-sem-ir-end
}

// --- assign_carbon.carbon

library "[[@TEST_NAME]]";

class Box {
  var v: i32;

  impl as Core.AssignWith(i32) {
    fn Op(ref self, other: i32) { self.v = other; }
  }

  impl as Core.AssignWith(Self) {
    fn Op(ref self, other: Self) { self.v = other.v; }
  }
}

fn AssignGeneric[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn TestCarbon(x: i32) {
  //@dump-sem-ir-begin
  var b1: Box = {.v = 1};
  var b2: Box = {.v = 2};
  b1 = x;
  b1 = b2;
  AssignGeneric(ref b1, x);
  AssignSame(ref b1, b2);
  //@dump-sem-ir-end
}

// --- fail_deleted_assign.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Deleted {
  auto operator=(int) -> Deleted& = delete;
  auto operator=(const Deleted&) -> Deleted& = delete;
};
''';

fn TestDeleted() {
  var d1: Cpp.Deleted = {};
  var d2: Cpp.Deleted = {};
  d1 = 1;
  d1 = d2;
}

// --- fail_ambiguous_assign.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Ambiguous {
  auto operator=(char) -> Ambiguous&;
  auto operator=(short) -> Ambiguous&;
};
''';

fn TestAmbiguous() {
  var a: Cpp.Ambiguous = {};
  a = 1;
}

// --- fail_private_assign.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class PrivateAssign {
 public:
  PrivateAssign() = default;
 private:
  auto operator=(int) -> PrivateAssign&;
};
''';

fn TestPrivate() {
  var p: Cpp.PrivateAssign = Cpp.PrivateAssign.PrivateAssign();
  p = 1;
}

// --- fail_assign_to_let.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  int value;
  auto operator=(int n) -> Cell&;
};
''';

fn TestAssignToLet() {
  let c: Cpp.Cell = {.value = 1};
  c = 42;
}

// --- fail_no_assign_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct NoAssign {
  auto operator=(const NoAssign&) -> NoAssign& = delete;
};
''';

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn TestNoImpl() {
  var a: Cpp.NoAssign = {};
  var b: Cpp.NoAssign = {};
  AssignSame(ref a, b);
}
