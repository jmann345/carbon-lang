// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/pointer/equality.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/pointer/equality.carbon

// `==` and `!=` on two pointers of one type use the prelude's impl of
// `Core.EqWith` for every pointer type, which compares the addresses.

// --- builtin_pointee.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(p: i32*, q: i32*) -> bool { return p == q; }
fn Different(p: i32*, q: i32*) -> bool { return p != q; }
//@dump-sem-ir-end

// --- const_pointee.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(p: const i32*, q: const i32*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- class_pointee.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

//@dump-sem-ir-begin
fn Same(p: C*, q: C*) -> bool { return p == q; }
fn Different(p: C*, q: C*) -> bool { return p != q; }
//@dump-sem-ir-end

// --- incomplete_pointee.carbon

library "[[@TEST_NAME]]";

class Incomplete;

// The comparison reads neither pointee, so the pointee type can be incomplete.
//@dump-sem-ir-begin
fn Same(p: Incomplete*, q: Incomplete*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- pointer_pointee.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same(p: i32**, q: i32**) -> bool { return p == q; }
//@dump-sem-ir-end

// --- cpp_class_pointee.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct S {
  int x;
};
''';

//@dump-sem-ir-begin
fn Same(p: Cpp.S*, q: Cpp.S*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- generic.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

fn SameI32(p: i32*, q: i32*) -> bool { return Same(p, q); }
//@dump-sem-ir-end

// --- library_impl.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

// This impl is more specific than the prelude's impl for every pointer type,
// so `==` on two `C*` selects it.
//@dump-sem-ir-begin
impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

fn Same(p: C*, q: C*) -> bool { return p == q; }
//@dump-sem-ir-end

// --- generic_library_impl.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

// The prelude's impl is not `final`, so `p == q` in the generic is resolved
// for each specific: for `C` it is the impl above.
//@dump-sem-ir-begin
fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

fn SameC(p: C*, q: C*) -> bool { return Same(p, q); }
//@dump-sem-ir-end

// --- fail_todo_mixed_const.carbon

library "[[@TEST_NAME]]";

class C {}

// TODO: A `C*` should compare with a `const C*`. `EqWith` is selected without
// implicit conversions and the prelude's impl has one pointer type on both
// sides, so each direction needs an impl of its own.
fn MutableWithConst(p: C*, q: const C*) -> bool { return p == q; }
fn ConstWithMutable(p: const C*, q: C*) -> bool { return p == q; }

// --- fail_different_pointees.carbon

library "[[@TEST_NAME]]";

class A {}
class B {}

fn F(p: A*, q: B*) -> bool { return p == q; }

// --- fail_ordering.carbon

library "[[@TEST_NAME]]";

class C {}

// Pointers have an equality and no ordering.
fn F(p: C*, q: C*) -> bool { return p < q; }
