// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/packages/local_entity_mangle.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/packages/local_entity_mangle.carbon

// A class or a function that is declared in a function needs a symbol of its own,
// also if another function, or another block of this function, has one of the
// same name. A generic function can have it in each file that uses it.

// --- one_file.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn V(unused self) {}
}

fn CallG(template T: type) { T.G(); }

fn First(b: bool) {
  class Local {
    extend base: Base;
    override fn V(unused self) {}
    fn G() {}
  }
  var _: Local = {.base = {}};
  CallG(Local);
  if (b) {
    class Local {
      fn G() {}
    }
    CallG(Local);
  }
}

class C {
  fn Second() {
    class Local {
      extend base: Base;
      override fn V(unused self) {}
      fn G() {}
    }
    var _: Local = {.base = {}};
    CallG(Local);
  }
  fn Third() {
    fn Local() {}
    Local();
  }
}

fn Fourth() {
  fn Local() {}
  Local();
}

// --- a.carbon

library "[[@TEST_NAME]]";

fn Generic_a(unused generic T: type) {
  class Local {
    fn G() {}
  }
  Local.G();
}

// --- b.carbon

library "[[@TEST_NAME]]";

fn Generic_b(unused generic T: type) {
  class Local {
    fn G() {}
  }
  Local.G();
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "a";
import library "b";

fn Use() {
  Generic_a(());
  Generic_b(());
}

