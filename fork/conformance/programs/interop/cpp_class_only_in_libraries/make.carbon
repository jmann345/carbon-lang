// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "make";

import Cpp inline '''c++
namespace shop { struct Item { int price; }; }
''';

inline Cpp '''
inline shop::Item* _Nonnull NewItem() { static shop::Item i{6}; return &i; }
''';

fn Make() -> Cpp.shop.Item* { return Cpp.NewItem(); }
