// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/operator_thunk_names.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/operator_thunk_names.carbon

// --- meters.carbon
library "meters";

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

// --- feet.carbon
library "feet";

import library "meters";
import Cpp;

class Feet {
  var value: i32;
  fn Make(n: i32) -> Feet { return {.value = n}; }
}

// The first impl in this library, as `Yards`' impl is in its library.
impl Meters as Core.AddWith(Feet) where .Result = Meters {
  fn Op(self, other: Feet) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddFeet() {
  return (Carbon::Meters::Make(1) + Carbon::Feet::Make(2)).value;
}
''';

fn RunFeet() -> i32 { return Cpp.AddFeet(); }

// --- yards.carbon
library "yards";

import library "meters";
import Cpp;

class Yards {
  var value: i32;
  fn Make(n: i32) -> Yards { return {.value = n}; }
}

impl Meters as Core.AddWith(Yards) where .Result = Meters {
  fn Op(self, other: Yards) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddYards() {
  return (Carbon::Meters::Make(1) + Carbon::Yards::Make(2)).value;
}
''';

fn RunYards() -> i32 { return Cpp.AddYards(); }
