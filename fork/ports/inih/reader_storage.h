// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_FORK_PORTS_INIH_READER_STORAGE_H_
#define CARBON_FORK_PORTS_INIH_READER_STORAGE_H_

#include <map>
#include <set>
#include <string>
#include <string_view>
#include <vector>

namespace inih {

using Values = std::map<std::string, std::string>;
using Position = Values::const_iterator;
using Names = std::vector<std::string>;
using NameSet = std::set<std::string>;

inline auto Empty() -> Values { return {}; }
inline auto EmptyNames() -> Names { return {}; }
inline auto EmptySet() -> NameSet { return {}; }

inline auto CopyNames(const NameSet& names) -> Names {
  return Names(names.begin(), names.end());
}

inline auto AtEnd(const Values& values, const Position& pos) -> bool {
  return pos == values.cend();
}

// A const std::string& cannot yet be viewed directly as a Carbon str.
inline auto View(const std::string& text) -> std::string_view { return text; }

}  // namespace inih

#endif  // CARBON_FORK_PORTS_INIH_READER_STORAGE_H_
