// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Bounded Carbon adaptation of Abseil 20260107.1 CCTZ civil_time_detail.h
// and civil_time_detail.cc. Original copyright 2016 Google Inc.
// All Rights Reserved. Licensed under the Apache License, Version 2.0.
// https://www.apache.org/licenses/LICENSE-2.0

library "civil";

import Cpp inline '''c++
#include <cstdint>
#include <iostream>
#include <string_view>

inline auto AtEndOfInput() -> bool {
  std::cin >> std::ws;
  return std::cin.eof() && !std::cin.bad();
}

inline auto ReadInteger(std::int64_t* value) -> bool {
  return static_cast<bool>(std::cin >> *value);
}

inline auto WriteInteger(std::int64_t value) -> void { std::cout << value; }
inline auto WriteText(std::string_view text) -> void { std::cout << text; }
inline auto FlushOutput() -> bool {
  return static_cast<bool>(std::cout.flush());
}
''';

// The input fields and step are each in [-1000000, 1000000]. This leaves
// room for a whole date difference in seconds and every intermediate in i64.
class Civil {
  var year: i64;
  var month: i64;
  var day: i64;
  var hour: i64;
  var minute: i64;
  var second: i64;

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.year = self.year, .month = self.month, .day = self.day,
              .hour = self.hour, .minute = self.minute, .second = self.second};
    }
  }
}

// Carbon truncates toward zero. Calendar carries need a nonnegative remainder.
private fn CivilFloorDiv(value: i64, divisor: i64) -> i64 {
  let q: i64 = value / divisor;
  return if (value % divisor) < 0 then q - 1 else q;
}

// Count days from March 1 of year zero. A March-based year ends with
// February, so a leap day never changes the offsets of later months.
// Both month and day can be outside their usual ranges.
private fn CivilDays(year: i64, month: i64, day: i64) -> i64 {
  let carry: i64 = CivilFloorDiv(month - 3, 12);
  let m: i64 = month - 3 - carry * 12;
  let y: i64 = year + carry;
  let era: i64 = CivilFloorDiv(y, 400);
  let in_era: i64 = y - era * 400;
  let before_year: i64 = in_era * 365 + in_era / 4 - in_era / 100;
  let before_month: i64 = (153 * m + 2) / 5;
  return era * 146097 + before_year + before_month + day - 1;
}

fn Normalize(c: Civil) -> Civil {
  let seconds: i64 = c.hour * 3600 + c.minute * 60 + c.second;
  let carry: i64 = CivilFloorDiv(seconds, 86400);
  let time: i64 = seconds - carry * 86400;
  let days: i64 = CivilDays(c.year, c.month, c.day) + carry;
  let era: i64 = CivilFloorDiv(days, 146097);
  let d: i64 = days - era * 146097;

  // Invert the year offset within one era. The last correction keeps
  // its final leap day in year 399 instead of starting a new era.
  let y: i64 = (d - d / 1460 + d / 36524 - d / 146096) / 365;
  let day_in_year: i64 = d - (y * 365 + y / 4 - y / 100);
  let m: i64 = (5 * day_in_year + 2) / 153;
  let year: i64 = era * 400 + y;
  return {.year = if m < 10 then year else year + 1,
          .month = if m < 10 then m + 3 else m - 9,
          .day = day_in_year - (153 * m + 2) / 5 + 1,
          .hour = time / 3600,
          .minute = (time / 60) % 60,
          .second = time % 60};
}

// Units in order are year, month, day, hour, minute and second (0 to 5).
// Normalize before dropping fields so their carries reach the selected unit.
fn Align(c: Civil, unit: i64) -> Civil {
  var result: Civil = Normalize(c);
  if (unit < 1) { result.month = 1; }
  if (unit < 2) { result.day = 1; }
  if (unit < 3) { result.hour = 0; }
  if (unit < 4) { result.minute = 0; }
  if (unit < 5) { result.second = 0; }
  return result;
}

fn Shift(c: Civil, unit: i64, step: i64) -> Civil {
  var shifted: Civil = Align(c, unit);
  if (unit == 0) {
    shifted.year += step;
  } else if (unit == 1) {
    shifted.month += step;
  } else if (unit == 2) {
    shifted.day += step;
  } else if (unit == 3) {
    shifted.hour += step;
  } else if (unit == 4) {
    shifted.minute += step;
  } else {
    shifted.second += step;
  }
  return Normalize(shifted);
}

fn Difference(a: Civil, b: Civil, unit: i64) -> i64 {
  let lhs: Civil = Normalize(a);
  let rhs: Civil = Normalize(b);
  let years: i64 = lhs.year - rhs.year;
  if (unit == 0) { return years; }
  if (unit == 1) { return years * 12 + lhs.month - rhs.month; }
  let days: i64 = CivilDays(lhs.year, lhs.month, lhs.day) -
                  CivilDays(rhs.year, rhs.month, rhs.day);
  if (unit == 2) { return days; }
  let hours: i64 = days * 24 + lhs.hour - rhs.hour;
  if (unit == 3) { return hours; }
  let minutes: i64 = hours * 60 + lhs.minute - rhs.minute;
  if (unit == 4) { return minutes; }
  return minutes * 60 + lhs.second - rhs.second;
}

fn Compare(a: Civil, b: Civil) -> i64 {
  let delta: i64 = Difference(a, b, 5);
  if (delta < 0) { return -1; }
  if (delta > 0) { return 1; }
  return 0;
}

fn Weekday(c: Civil) -> i64 {
  // March 1 of year zero was Wednesday, two days after Monday.
  let date: Civil = Normalize(c);
  let days: i64 = CivilDays(date.year, date.month, date.day) + 2;
  return days - 7 * CivilFloorDiv(days, 7);
}

fn Yearday(c: Civil) -> i64 {
  let date: Civil = Normalize(c);
  return CivilDays(date.year, date.month, date.day) -
         CivilDays(date.year, 1, 1) + 1;
}

// Targets run from Monday (0) to Sunday (6). A match today moves a week.
fn Prev(c: Civil, target: i64) -> Civil {
  let distance: i64 = 1 + ((Weekday(c) - target + 6) % 7);
  return Shift(c, 2, -distance);
}

fn Next(c: Civil, target: i64) -> Civil {
  let distance: i64 = 1 + ((target - Weekday(c) + 6) % 7);
  return Shift(c, 2, distance);
}

// Match CCTZ's stream format. The signed year is unpadded. The remaining
// fields have two digits each and stop at the alignment of the value.
private fn WriteTwoDigits(value: i64) {
  if (value < 10) { Cpp.WriteText("0"); }
  Cpp.WriteInteger(value);
}

private fn WriteCivil(c: Civil, unit: i64) {
  Cpp.WriteInteger(c.year);
  if (unit >= 1) {
    Cpp.WriteText("-");
    WriteTwoDigits(c.month);
  }
  if (unit >= 2) {
    Cpp.WriteText("-");
    WriteTwoDigits(c.day);
  }
  if (unit >= 3) {
    Cpp.WriteText("T");
    WriteTwoDigits(c.hour);
  }
  if (unit >= 4) {
    Cpp.WriteText(":");
    WriteTwoDigits(c.minute);
  }
  if (unit >= 5) {
    Cpp.WriteText(":");
    WriteTwoDigits(c.second);
  }
}

private fn WeekdayName(day: i64) -> str {
  if (day == 0) { return "Monday"; }
  if (day == 1) { return "Tuesday"; }
  if (day == 2) { return "Wednesday"; }
  if (day == 3) { return "Thursday"; }
  if (day == 4) { return "Friday"; }
  if (day == 5) { return "Saturday"; }
  if (day == 6) { return "Sunday"; }
  return "";
}

private fn WriteRow(start: Civil, step: i64, target: i64) -> bool {
  let date: Civil = Align(start, 2);
  WriteCivil(start, 5);
  Cpp.WriteText(" ");
  Cpp.WriteText(WeekdayName(Weekday(start)));
  Cpp.WriteText(" ");
  Cpp.WriteInteger(Yearday(start));
  Cpp.WriteText(" ");
  WriteCivil(Prev(date, target), 2);
  Cpp.WriteText(" ");
  WriteCivil(Next(date, target), 2);

  // Midnight on January 1 is already aligned to all six units.
  let epoch: Civil = {.year = 1970, .month = 1, .day = 1,
                      .hour = 0, .minute = 0, .second = 0};
  var unit: i64 = 0;
  while (unit < 6) {
    let aligned: Civil = Align(start, unit);
    let shifted: Civil = Shift(aligned, unit, step);
    if (Difference(shifted, aligned, unit) != step) { return false; }
    if (Compare(Shift(shifted, unit, -step), aligned) != 0) { return false; }

    Cpp.WriteText(" ");
    WriteCivil(shifted, unit);
    Cpp.WriteText(" ");
    Cpp.WriteInteger(Difference(shifted, epoch, unit));
    Cpp.WriteText(" ");
    Cpp.WriteInteger(Compare(shifted, start));
    unit += 1;
  }
  Cpp.WriteText("\n");
  return true;
}

fn CivilTime() -> i32 {
  while (not Cpp.AtEndOfInput()) {
    var fields: array(i64, 8) = (0, 0, 0, 0, 0, 0, 0, 0);
    var i: i32 = 0;
    while (i < 8) {
      if (not Cpp.ReadInteger(&fields[i])) { return 2; }
      if ((fields[i] < -1000000) or (fields[i] > 1000000)) { return 2; }
      i += 1;
    }
    let target: i64 = fields[7];
    if ((target < 0) or (target > 6)) { return 2; }

    let raw: Civil = {.year = fields[0], .month = fields[1],
                      .day = fields[2], .hour = fields[3],
                      .minute = fields[4], .second = fields[5]};
    if (not WriteRow(Normalize(raw), fields[6], target)) { return 3; }
  }
  return if Cpp.FlushOutput() then 0 else 3;
}
