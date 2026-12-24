// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "imports_library";

import Core library "io";
// This is the only way to the impls. The file only uses one class that has a field
// from there, see `code_org/impl_for_specific_of_indirect_import`.
import library "library";
import Cpp inline '''c++
#include <type_traits>
''';

inline Cpp '''c++
int AskWithLibrary() {
  return !std::is_trivially_destructible_v<Carbon::HasGeneric>;
}
int Get(const Carbon::HasGeneric& has_generic) { return has_generic.n; }
''';

fn ReadAndDestroy() {
  var has_generic: HasGeneric = MakeHasGeneric(5);
  Core.Print(Cpp.Get(has_generic));
}
