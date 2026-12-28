# Civil time in Carbon

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

This port of [CCTZ in Abseil 20260107.1](https://github.com/abseil/abseil-cpp/tree/255c84dadd029fd8ad25c5efb5933e47beaa00c7/absl/time/internal/cctz)
works on the Gregorian calendar without a time zone. Carbon normalizes
dates, finds weekdays, shifts dates and formats the results. C++ handles
stream I/O. The reference calls the original CCTZ library.

Each record contains eight integers. For example, `2000 2 28 23 59 59 1 1`
starts one second before leap day. The first six fields give the date and
time. The seventh shifts each of six units from year through second by
one step. The last requests the previous and next Tuesday (Monday is 0).
The output includes the normalized time, weekday, day of year and both
requested dates. Each unit adds its shifted date, distance from 1970 and
comparison with the input. To keep the differences in `i64`, the program
accepts the first seven fields from -1,000,000 to 1,000,000. A malformed
record or out-of-range value ends the run with status 2.

From this directory, use Python 3.10 or later and the checkout linked above.

```sh
python3 -B civil_time_test.py --carbon /path/to/carbon \
  --abseil /path/to/abseil-cpp
```

The driver checks the source hashes, builds in a temporary directory
and compares output and status in all three optimization modes. It covers
the examples, invalid inputs and every day from 1800 through 2199. With
Valgrind on PATH, add `--memcheck` to repeat the examples and invalid inputs
under Memcheck. The driver needs no network access.
