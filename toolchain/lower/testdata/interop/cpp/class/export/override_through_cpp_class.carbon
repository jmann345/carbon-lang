// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_through_cpp_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_through_cpp_class.carbon

// --- override_through_public_base.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X {
  virtual void f() {}
};
struct Y : X {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

fn Call(z: Z*) {
  z->CallF();
}

// --- override_through_private_base.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X {
  virtual void f() {}
};
struct Y : private X {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

fn Call(z: Z*) {
  z->CallF();
}

// --- override_base_index_differs_from_offset.carbon
library "[[@TEST_NAME]]";

import Cpp;

// `X` is element 1 of `Y`'s layout, after `E`, but sits at byte offset 0
// because it is `Y`'s primary base.
inline Cpp '''
struct E {
  int e;
};
struct X {
  virtual void f() {}
};
struct Y : E, X {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

fn Call(z: Z*) {
  z->CallF();
}

// --- override_through_two_cpp_classes.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct X {
  virtual void f() {}
};
struct W : X {};
struct Y : W {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
''';

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

fn Call(z: Z*) {
  z->CallF();
}
