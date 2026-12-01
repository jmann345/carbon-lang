// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: String and string-literal types
// EXPECT-EXIT: 0
//
// Differential pair: string_builder_diff.diff.cpp is the equivalent C++17
// program. Exercises runtime `Core.StringBuf` building with `+=` and
// self-append, `+` concatenation, implicit `StringBuf -> str` view
// conversion, `i64` and `u8` byte indexing, byte-wise unsigned hashing, and
// lexicographic unsigned-byte comparisons including non-ASCII UTF-8 bytes.

import Core library "io";

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

fn BoolBit(b: bool) -> i32 {
  return if b then 1 else 0;
}

fn HashStr(s: str) -> i32 {
  var h: i32 = 5381;
  var i: i64 = 0;
  while (i < s.Size()) {
    h = (h * 33 + (s[i] as i32)) % 1000003;
    ++i;
  }
  return h;
}

fn PrintStr(s: str) {
  var i: i64 = 0;
  while (i < s.Size()) {
    Core.PrintChar(s[i]);
    ++i;
  }
  Core.PrintChar('\n');
}

fn ByteAtU8(s: str, idx: u8) -> i32 {
  return s[idx] as i32;
}

fn Run() -> i32 {
  let tokens: array(str, 6) = ("ca", "rb", "on", "01", "Z_", "\xC3\xA9");
  var state: i32 = 4099;

  var buf_a: Core.StringBuf = Core.StringBuf.Make("");
  var buf_b: Core.StringBuf = Core.StringBuf.Make("");
  var i: i32 = 0;
  while (i < 10) {
    state = StepSeed(state);
    buf_a += tokens[state % 6];
    state = StepSeed(state);
    buf_b += tokens[state % 6];
    ++i;
  }

  let view_a: str = buf_a;
  let view_b: str = buf_b;
  Core.Print(buf_a.Size() as i32);
  Core.Print(buf_b.Size() as i32);
  Core.Print(HashStr(view_a));
  Core.Print(HashStr(view_b));

  // Lexicographic unsigned-byte comparisons on runtime-built strings.
  Core.Print(BoolBit(buf_a == buf_b));
  Core.Print(BoolBit(buf_a != buf_b));
  Core.Print(BoolBit(buf_a < buf_b));
  Core.Print(BoolBit(buf_a <= view_a));
  Core.Print(BoolBit(view_a > buf_b));
  Core.Print(BoolBit(buf_b >= view_b));

  // Self-append and chained `+` concatenation.
  var printable: Core.StringBuf = Core.StringBuf.Make("xy");
  var k: i32 = 0;
  while (k < 4) {
    state = StepSeed(state);
    let ascii_toks: array(str, 4) = ("ab", "CD", "78", "-+");
    printable += ascii_toks[state % 4];
    ++k;
  }
  printable += printable;
  PrintStr(printable);

  var wrapped: Core.StringBuf = "[" + printable + "]";
  Core.Print(wrapped.Size() as i32);
  Core.Print(HashStr(wrapped));

  // High u8 index (> 127) check on a runtime-built buffer.
  var long_buf: Core.StringBuf = Core.StringBuf.Make("");
  var rep: i32 = 0;
  while (rep < 20) {
    long_buf += "0123456789";
    ++rep;
  }
  long_buf += "Q";
  let hi_idx: u8 = 200;
  Core.Print(ByteAtU8(long_buf, hi_idx));
  Core.Print(ByteAtU8(long_buf, 199 as u8));
  return 0;
}
