// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/export/override_method_access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/export/override_method_access.carbon

// --- export_override_of_override.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct Root {
 private:
  virtual void F();
};
struct Base : Root {
  void F() override;
};
''';

class Derived {
  extend base: Cpp.Base;
  override fn F(unused ref self) {}
}

// The declaration in Base already made F public.
inline Cpp '''
void Outside(Carbon::Derived& d) { d.F(); }
''';

// --- export_carbon_override.carbon
library "[[@TEST_NAME]]";
import Cpp;

base class Base {
  virtual fn F(unused ref self) {}
}
base class Middle {
  extend base: Base;
  override fn F(unused ref self) {}
}
class Derived {
  extend base: Middle;
  override fn F(unused ref self) {}
}

inline Cpp '''
void Outside(Carbon::Derived& d) { d.F(); }
''';

// --- fail_export_protected_override.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct Base {
 protected:
  virtual void F();
};
''';

base class Derived {
  extend base: Cpp.Base;
  override fn F(unused ref self) {}
}

inline Cpp '''
struct Further : Carbon::Derived {
  void Inside() { this->F(); }
};

// CHECK:STDERR:        ╭─┤ fail_export_protected_override.carbon:[[@LINE+13]]:38
// CHECK:STDERR:        │   override fn F(unused ref self) {}
// CHECK:STDERR:        ·                                  ┬
// CHECK:STDERR:        ·                                  ╰──┤ implicitly declared protected here
// CHECK:STDERR:        ·                                     │ [CppInteropParseNote]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ void Outside(Carbon::Derived& d) { d.F(); }
// CHECK:STDERR:        ·                                      ┳
// CHECK:STDERR:        ·                                      ┗━━┫ error: 'F' is a protected member of
// CHECK:STDERR:        ·                                         ┃        'Carbon::Main::Derived'
// CHECK:STDERR:        ·                                         ┃        [CppInteropParseError]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
void Outside(Carbon::Derived& d) { d.F(); }
''';

// --- fail_export_private_override.carbon
library "[[@TEST_NAME]]";
import Cpp;

inline Cpp '''
struct Root {
  virtual void F();
};
struct Base : Root {
 private:
  void F() override;
};
''';

base class Derived {
  extend base: Cpp.Base;
  override fn F(unused ref self) {}
}

inline Cpp '''
struct Further : Carbon::Derived {
  // CHECK:STDERR:        ╭─┤ fail_export_private_override.carbon:[[@LINE+13]]:25
  // CHECK:STDERR:        │   override fn F(unused ref self) {}
  // CHECK:STDERR:        ·                                  ┬
  // CHECK:STDERR:        ·                                  ╰──┤ implicitly declared private here
  // CHECK:STDERR:        ·                                     │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   void Inside() { this->F(); }
  // CHECK:STDERR:        ·                         ┳
  // CHECK:STDERR:        ·                         ┗━━┫ error: 'F' is a private member of
  // CHECK:STDERR:        ·                            ┃        'Carbon::Main::Derived'
  // CHECK:STDERR:        ·                            ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  void Inside() { this->F(); }
};
''';
