// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE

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
  void Inside() { this->F(); }
};
''';
