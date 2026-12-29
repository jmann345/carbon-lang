// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1970-01-01T00:00:00 Thursday 1 1969-12-25 1970-01-08 1970 0 0 1970-01 0 0 1970-01-01 0 0 1970-01-01T00 0 0 1970-01-01T00:00 0 0 1970-01-01T00:00:00 0 0
//   2000-02-28T23:59:59 Monday 59 2000-02-22 2000-02-29 2001 31 1 2000-03 362 1 2000-02-29 11016 1 2000-02-29T00 264384 1 2000-02-29T00:00 15863040 1 2000-02-29T00:00:00 951782400 1
//   2015-02-01T00:00:00 Sunday 32 2015-01-25 2015-02-08 2016 46 1 2015-03 542 1 2015-02-02 16468 1 2015-02-01T01 395209 1 2015-02-01T00:01 23712481 1 2015-02-01T00:00:01 1422748801 1
//   -2-11-30T00:00:00 Monday 334 -2-11-25 -2-12-02 -14 -1984 -1 -3-11 -23666 -1 -2-11-18 -719937 -1 -2-11-29T12 -17278212 -1 -2-11-29T23:48 -1036692012 -1 -2-11-29T23:59:48 -62201520012 -1
//
// Expected rows from Abseil 20260107.1 CCTZ. The sibling library points to
// the port so that each case exercises the same parser and calendar arithmetic.

import library "civil";
import Cpp inline '''c++
#include <iostream>
#include <sstream>
#include <streambuf>
#include <string>
#include <string_view>

std::istringstream dates;
std::ostringstream rows;
std::streambuf* _Nullable saved_input;
std::streambuf* _Nullable saved_output;

void SetStreams(std::string_view input) {
  dates.str(std::string(input));
  rows.str("");
  saved_input = std::cin.rdbuf(dates.rdbuf());
  saved_output = std::cout.rdbuf(rows.rdbuf());
}

bool RestoreStreams() {
  // Malformed input can set failbit. Swapping the buffers clears all flags.
  bool ok = !std::cin.bad() && std::cout.good();
  std::cin.rdbuf(saved_input);
  std::cout.rdbuf(saved_output);
  if (!ok || !std::cin.good() || !std::cout.good() ||
      std::cin.rdbuf() != saved_input || std::cout.rdbuf() != saved_output) {
    return false;
  }
  std::cout << rows.str();
  return std::cout.good();
}
''';

fn Check(input: str, expected: i32) -> bool {
  Cpp.SetStreams(input);
  let status: i32 = CivilTime();
  let restored: bool = Cpp.RestoreStreams();
  return restored and status == expected;
}

fn Run() -> i32 {
  // Reject a malformed prefix. An invalid target after a complete record
  // keeps the epoch row, including the strictly previous and next Thursdays.
  if (not Check("x 1970 1 1 0 0 0 0 3", 2)) { return 1; }
  if (not Check("1970 1 1 0 0 0 0 3\n2000 2 29 12 0 0 0 7", 2)) {
    return 2;
  }
  // Step onto leap day, carry a second into February, then normalize
  // month zero and day zero in a negative year.
  if (not Check("2000 2 28 23 59 59 1 1", 0)) { return 3; }
  if (not Check("2015 1 31 23 59 60 1 6", 0)) { return 4; }
  if (not Check("-1 0 0 0 0 0 -12 2", 0)) { return 5; }
  return 0;
}
