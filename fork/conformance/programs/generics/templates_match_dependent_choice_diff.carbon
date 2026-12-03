// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   41
//   7
//   19
//   13
//   1
//   2
//   24
//   0
//   5
//   1
//   0
//   2
//   1
//   0
//   12
//   2
//   1
//   40
//   2
//   0
//
// Differential runtime oracle for refutable pattern matching (`match`,
// `let ... else`, `if let`, `while let`) on template-dependent `choice`,
// `const choice`, `Core.Int(N)`, and `Core.UInt(N)` scrutinees.

import Core library "io";

choice Opt(T: type) {
  Some(value: T),
  None
}

choice Shape(T: type) {
  Circle(r: T),
  Rect(w: i32, h: T),
  Empty
}

choice V(N: i32) {
  A,
  B
}

fn Count[template T: type](s: Opt(T), unused tag: T) -> i32 {
  match (s) {
    case .None => { return 0; }
    case .Some(_: T) => { return 1; }
  }
  return -1;
}

fn Unwrap[template T: type](s: Opt(T), d: T) -> T {
  let .Some(n: T) = s else { return d; }
  return n;
}

fn ReadConst[template T: type](s: const Opt(T), d: T) -> T {
  match (s) {
    case .Some(n: T) => { return n; }
    case .None => { return d; }
  }
  return d;
}

fn Big[template T: type](t: T) -> i32 {
  let s: Opt(T) = Opt(T).Some(t);
  match (s) {
    case .Some(n: T) if (n > 2) => { return 1; }
    case .Some(_: T) => { return 2; }
    case .None => { return 0; }
  }
  return -1;
}

fn Drain[template T: type](s: Opt(T), unused tag: T) -> i32 {
  var total: i32 = 0;
  var cur: Opt(T) = s;
  if (let .Some(n: T) = cur) {
    total += n as i32;
  }
  while (let .Some(m: T) = cur) {
    total += m as i32;
    cur = Opt(T).None;
  }
  return total;
}

fn Width[template T: type](s: Shape(T), unused tag: T) -> i32 {
  match (s) {
    case .Empty => { return 0; }
    case .Circle(_: T) => { return 1; }
    case .Rect(w: i32, _: T) => { return w; }
  }
  return -1;
}

fn Kind(template N: i32) -> i32 {
  let v: V(N) = V(N).B;
  match (v) {
    case .A => { return 1; }
    case .B => { return 2; }
  }
  return -1;
}

class Box(template T: type) {
  choice State {
    Full(v: T),
    Empty
  }

  fn Fill(t: T, full: bool) -> i32 {
    var s: State = State.Empty;
    if (full) {
      s = State.Full(t);
    }
    match (s) {
      case .Empty => { return 0; }
      case .Full(_: T) => { return 1; }
    }
    return -1;
  }
}

fn SmallSigned(template N: Core.IntLiteral, x: Core.Int(N)) -> i32 {
  match (x) {
    case 1 => { return 1; }
    case -1 => { return 2; }
    case n: Core.Int(N) => { return (n as i32) + 10; }
  }
  return 0;
}

fn SmallUnsigned(template N: Core.IntLiteral, x: Core.UInt(N)) -> i32 {
  if (let 4 = x) {
    return 40;
  }
  match (x) {
    case 2 => { return 2; }
    default => { return 0; }
  }
}

fn Run() -> i32 {
  let zero_i32: i32 = 0;
  let zero_i64: i64 = 0;
  let a: i32 = 41;
  let b: i64 = 7;

  let none_i32: Opt(i32) = Opt(i32).None;
  let some_i64: Opt(i64) = Opt(i64).Some(b);
  Core.Print(Count(none_i32, zero_i32));
  Core.Print(Count(some_i64, zero_i64));

  let some_i32: Opt(i32) = Opt(i32).Some(a);
  let none_i64: Opt(i64) = Opt(i64).None;
  Core.Print(Unwrap(some_i32, zero_i32));
  Core.Print(Unwrap(none_i64, b) as i32);

  let const_some: const Opt(i32) = Opt(i32).Some(19);
  let const_none: const Opt(i64) = Opt(i64).None;
  let thirteen: i64 = 13;
  Core.Print(ReadConst(const_some, zero_i32));
  Core.Print(ReadConst(const_none, thirteen) as i32);

  let five_i32: i32 = 5;
  Core.Print(Big(five_i32));
  Core.Print(Big(zero_i64));

  let twelve_i32: Opt(i32) = Opt(i32).Some(12);
  Core.Print(Drain(twelve_i32, zero_i32));
  Core.Print(Drain(none_i64, zero_i64));

  let two_i64: i64 = 2;
  let rect: Shape(i64) = Shape(i64).Rect(5, two_i64);
  let circle: Shape(i32) = Shape(i32).Circle(3);
  let empty: Shape(i32) = Shape(i32).Empty;
  Core.Print(Width(rect, zero_i64));
  Core.Print(Width(circle, zero_i32));
  Core.Print(Width(empty, zero_i32));

  Core.Print(Kind(3));

  Core.Print(Box(i32).Fill(a, true));
  Core.Print(Box(i64).Fill(b, false));

  let val_i8: i8 = 2;
  let neg_i64: i64 = -1;
  let one_i32: i32 = 1;
  Core.Print(SmallSigned(8, val_i8));
  Core.Print(SmallSigned(64, neg_i64));
  Core.Print(SmallSigned(32, one_i32));

  let four_u8: u8 = 4;
  let two_u32: u32 = 2;
  let nine_u32: u32 = 9;
  Core.Print(SmallUnsigned(8, four_u8));
  Core.Print(SmallUnsigned(32, two_u32));
  Core.Print(SmallUnsigned(32, nine_u32));

  return 0;
}
