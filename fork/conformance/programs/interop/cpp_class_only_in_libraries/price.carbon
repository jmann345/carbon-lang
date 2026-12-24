// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "price";

import Cpp inline '''c++
namespace shop { struct Item { int price; }; }
''';

fn PriceOf(item: Cpp.shop.Item*) -> i32 { return item->price; }
