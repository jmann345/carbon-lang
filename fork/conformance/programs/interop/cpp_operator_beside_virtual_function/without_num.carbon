// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "without_num";

import library "shapes";
import library "list";
import Cpp;

inline Cpp '''c++
template <class T, class U>
concept CanAdd = requires(const T& t, const U& u) { t + u; };

inline int AddLists(const Carbon::List* list) { return *list + *list; }
inline auto AddOne(const Carbon::List* list) { return *list + 1; }
template <class T>
int CountOperators() { return CanAdd<T, T> + CanAdd<T, int>; }
inline int CountOperatorsOfList() { return CountOperators<Carbon::List>(); }
''';

fn AddTwoLists(list: List*) -> i32 { return Cpp.AddLists(list); }
fn AddOneToList(list: List*) -> i32 { return ValueOf(Cpp.AddOne(list)); }
fn CountOperators() -> i32 { return Cpp.CountOperatorsOfList(); }
