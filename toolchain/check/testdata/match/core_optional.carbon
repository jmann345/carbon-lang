// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/core_optional.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/core_optional.carbon

// Refutable matching on `Core.Optional(T)` and user-defined classes via
// `Core.Match`.

// --- match.carbon

library "[[@TEST_NAME]]";

fn F(o: Core.Optional(i32)) -> i32 {
  match (o) {
    case .Some(value: i32) => {
      return value;
    }
    default => {
      return -1;
    }
  }
  return -2;
}

// --- if_let.carbon

library "[[@TEST_NAME]]";

fn G(p: Core.Optional(i32*)) -> i32 {
  if (let .Some(q: i32*) = p) {
    return *q;
  }
  return 0;
}

// --- exhaustive.carbon

library "[[@TEST_NAME]]";

fn Exhaustive(o: Core.Optional(i32)) -> i32 {
  match (o) {
    case .Some(value: i32) => {
      return value;
    }
    case .None() => {
      return -1;
    }
  }
  return -2;
}

// --- fail_bare_none.carbon

library "[[@TEST_NAME]]";

// `Optional(T).None` is a factory function, so `.None` without parentheses is
// rejected.
fn Bad(o: Core.Optional(i32)) -> i32 {
  match (o) {
    case .Some(value: i32) => {
      return value;
    }
    case .None => {
      return -1;
    }
  }
  return -2;
}

// --- fail_nonexhaustive.carbon

library "[[@TEST_NAME]]";

fn Missing(o: Core.Optional(i32)) -> i32 {
  match (o) {
    case .Some(value: i32) => {
      return value;
    }
  }
  return -1;
}

// --- user_defined_match.carbon

library "[[@TEST_NAME]]";

choice TagView {
  Val(x: i32),
  Empty
}

class TagBox {
  var has: bool;
  var x: i32;
}

impl TagBox as Core.Match where .ViewType = TagView {
  fn MatchView(self) -> TagView {
    if (self.has) {
      return TagView.Val(self.x);
    }
    return TagView.Empty;
  }
}

fn ReadBox(b: TagBox) -> i32 {
  match (b) {
    case .Val(v: i32) => {
      return v;
    }
    case .Empty => {
      return 0;
    }
  }
  return -1;
}

// --- checked_generic.carbon

library "[[@TEST_NAME]]";

fn OrDefault[T: Core.Copy & Core.Destroy](o: Core.Optional(T), d: T) -> T {
  let .Some(v: T) = o else { return d; }
  return v;
}

fn Use(o: Core.Optional(i32)) -> i32 {
  return OrDefault(o, 9);
}
