// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Drive the original CCTZ civil-time library without sharing code with the port.
#include <cstdint>
#include <iostream>

#include "absl/time/internal/cctz/include/cctz/civil_time.h"

#if ABSL_LTS_RELEASE_VERSION != 20260107 || ABSL_LTS_RELEASE_PATCH_LEVEL != 1
#error "Use the local 20260107.1 reference"
#endif

namespace civil = absl::time_internal::cctz;

template <typename Unit>
auto Emit(civil::civil_second start, std::int64_t step) -> bool {
  const Unit aligned(start);
  const Unit shifted = aligned + step;
  if (shifted - aligned != step || shifted - step != aligned) {
    return false;
  }
  const int order = (shifted > start) - (shifted < start);
  std::cout << ' ' << shifted << ' ' << (shifted - Unit(1970)) << ' ' << order;
  return true;
}

auto main() -> int {
  while (true) {
    std::cin >> std::ws;
    if (std::cin.eof() && !std::cin.bad()) {
      return std::cout.flush() ? 0 : 3;
    }
    std::int64_t input[8];
    for (auto& field : input) {
      if (!(std::cin >> field) || field < -1000000 || field > 1000000) {
        return 2;
      }
    }
    const auto& [year, month, day, hour, minute, second, step, target] = input;
    if (target < 0 || target > 6) {
      return 2;
    }
    const auto wd = static_cast<civil::weekday>(target);
    const civil::civil_second start(year, month, day, hour, minute, second);
    const civil::civil_day date(start);
    std::cout << start << ' ' << civil::get_weekday(start) << ' '
              << civil::get_yearday(start) << ' '
              << civil::prev_weekday(date, wd) << ' '
              << civil::next_weekday(date, wd);
    if (!Emit<civil::civil_year>(start, step) ||
        !Emit<civil::civil_month>(start, step) ||
        !Emit<civil::civil_day>(start, step) ||
        !Emit<civil::civil_hour>(start, step) ||
        !Emit<civil::civil_minute>(start, step) ||
        !Emit<civil::civil_second>(start, step)) {
      return 3;
    }
    std::cout << '\n';
  }
}
