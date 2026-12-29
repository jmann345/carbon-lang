# Civil time in Carbon

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

This port of
[CCTZ in Abseil 20260107.1](https://github.com/abseil/abseil-cpp/tree/255c84dadd029fd8ad25c5efb5933e47beaa00c7/absl/time/internal/cctz)
uses Carbon for Gregorian arithmetic and formatting, C++ for stream I/O.
It has no time zones. The reference calls the original CCTZ library.

In `2000 2 28 23 59 59 1 1`, the first six fields give the second before
leap day. The seventh shifts each of six units from year through second
by one. The last requests the previous and next Tuesday (Monday is 0).
Each row reports the normalized time, weekday, day of year, both Tuesdays
and each shift with its distance from 1970 and comparison with the input.
Both drivers limit the first seven fields to ±1,000,000 to keep differences
within `i64`. The weekday must be between 0 and 6. Invalid records end the
run with status 2.

Build and run the original CCTZ source only in CI. The advisory
`Fork ports` workflow runs on non-draft pull requests to trunk that change
`fork/ports` or the workflow. It can also run manually. Check the
`Compare civil time with CCTZ` step separately from the merge gate.

The [driver](civil_time_test.py) checks [eight hashes](civil.sha256)
before compiling. It compares output and exit status in the default,
none and speed modes on examples, invalid inputs and every day from
1800 through 2199. The workflow omits the optional Memcheck run.
