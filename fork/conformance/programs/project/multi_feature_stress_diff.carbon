// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation
// EXPECT-EXIT: 0
//
// Differential pair: multi_feature_stress_diff.diff.cpp is the equivalent
// C++17 program. Composes 0.1 Carbon language features and C++ interop end to
// end in a single runtime-driven workload:
//   - `import Cpp inline` struct (ctor, mutating and const methods) and C++
//     class/function templates
//   - `base class` single inheritance + `virtual`/`override` dynamic dispatch
//   - `choice` sum type consumed via guarded `match`, `if (let ...)`, and
//     `let ... else`
//   - Checked generic interface + witness dispatch over a `Core.Copy` class
//   - `Core.Buf(i32)` + `Core.Slice(i32)` subslice write-through sort
//   - `Core.Optional(i32)` pipeline + `Core.Optional(i32*)` pointer niche
//   - `Core.StringBuf` audit log with `+=`, `str` indexing, and comparisons

import Core library "io";

import Cpp inline '''
struct CppFilter {
  int acc;
  int gain;
  CppFilter(int init, int g) : acc(init), gain(g) {}
  void Step(int x) { acc = (acc * 3 + x * gain + 7) % 100003; }
  int State() const { return acc; }
};

template <typename T>
struct CppRingAcc {
  T sum;
  int count;
};

template <typename T>
inline CppRingAcc<T> MakeRingAcc(T init) {
  CppRingAcc<T> r;
  r.sum = init;
  r.count = 0;
  return r;
}

template <typename T>
inline void PushRingAcc(CppRingAcc<T>* r, T x) {
  r->sum = r->sum + x;
  r->count = r->count + 1;
}

template <typename T>
inline T ReadRingAcc(const CppRingAcc<T>& r) {
  return r.sum;
}
''';

fn StepSeed(s: i32) -> i32 {
  return (s * 1103 + 12345) % 65521;
}

// 1. Single inheritance + virtual dispatch.
base class Stage {
  var weight: i32;
  virtual fn Apply(self, x: i32) -> i32 {
    return x + self.weight;
  }
}

class LinearStage {
  extend base: Stage;
  var mult: i32;

  override fn Apply(self, x: i32) -> i32 {
    return x * self.mult + self.base.weight;
  }
}

class ModStage {
  extend base: Stage;
  var modulus: i32;

  override fn Apply(self, x: i32) -> i32 {
    let shifted: i32 = x + self.base.weight;
    let abs_v: i32 = if shifted < 0 then -shifted else shifted;
    return (abs_v % self.modulus) + 1;
  }
}

fn RunStage(stage: Stage*, x: i32) -> i32 {
  return stage->Apply(x);
}

// 2. Choice sum type + guarded match + if-let / let-else.
choice Cmd {
  Scale(k: i32),
  Shift(k: i32),
  Drop
}

fn MakeCmd(seed: i32) -> Cmd {
  let tag: i32 = seed % 5;
  let arg: i32 = (seed % 37) - 10;
  if (tag == 0 or tag == 1) {
    return Cmd.Scale(arg);
  } else if (tag == 2 or tag == 3) {
    return Cmd.Shift(arg);
  }
  return Cmd.Drop;
}

fn EvalCmd(cmd: Cmd, x: i32) -> i32 {
  match (cmd) {
    case .Scale(k: i32) if (k > 0 and k < 15) => { return x * k; }
    case .Scale(k: i32) => { return x + k; }
    case .Shift(k: i32) => { return x + k * 2; }
    case .Drop => { return 0; }
  }
  return -1;
}

fn ExtractShiftOrZero(cmd: Cmd) -> i32 {
  let .Shift(k: i32) = cmd else {
    return 0;
  }
  return k;
}

// 3. Checked generics + custom interface + Core.Copy class.
interface Digestible {
  fn Digest(self) -> i32;
}

class Packet {
  var code: i32;
  var tag: i32;

  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.code = self.code, .tag = self.tag};
    }
  }
}

impl Packet as Digestible {
  fn Digest(self) -> i32 {
    return self.code * 7 + self.tag * 13;
  }
}

fn CombineDigest[T: Core.Copy & Core.Destroy & Digestible](
    a: T, b: T) -> i32 {
  return a.(Digestible.Digest)() + b.(Digestible.Digest)() * 3;
}

// 4. Generic C++ template instantiation + Slice write-through sort.
fn SumTwoCpp[T: type](a: T, b: T) -> T {
  var acc: Cpp.CppRingAcc(T) = Cpp.MakeRingAcc(a);
  Cpp.PushRingAcc(&acc, b);
  return Cpp.ReadRingAcc(acc);
}

fn SortSlice(s: Core.Slice(i32)) {
  var i: i64 = 1;
  while (i < s.Size()) {
    let key: i32 = s[i];
    var j: i64 = i - 1;
    while (j >= 0 and s[j] > key) {
      s[j + 1] = s[j];
      j = j - 1;
    }
    s[j + 1] = key;
    ++i;
  }
}

// 5. Optional + pointer niche helpers.
fn PositiveOpt(x: i32) -> Core.Optional(i32) {
  if (x <= 0) {
    return Core.Optional(i32).None();
  }
  return x;
}

class Bank {
  var slots: array(i32, 8);
}

fn FindSlotAbove(bank: Bank*, limit: i32) -> Core.Optional(i32*) {
  var i: i32 = 0;
  while (i < 8) {
    if (bank->slots[i] > limit) {
      return Core.Optional(i32*).Some(&bank->slots[i]);
    }
    ++i;
  }
  return Core.Optional(i32*).None();
}

// 6. String hashing & printing.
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

fn Run() -> i32 {
  var state: i32 = 8831;
  var filter: Cpp.CppFilter = Cpp.CppFilter.CppFilter(11, 5);
  var ring: Cpp.CppRingAcc(i32) = Cpp.MakeRingAcc(0 as i32);

  var lin: LinearStage = {.base = {.weight = 9}, .mult = 3};
  var mod: ModStage = {.base = {.weight = 17}, .modulus = 53};

  var buf: Core.Buf(i32) = Core.Buf(i32).Make(12, 0);
  var bank: Bank = {.slots = (0, 0, 0, 0, 0, 0, 0, 0)};
  var log: Core.StringBuf = Core.StringBuf.Make("run:");

  var opt_sum: i32 = 0;
  var shift_sum: i32 = 0;
  var digest_acc: i32 = 0;

  var i: i32 = 0;
  while (i < 12) {
    state = StepSeed(state);
    let raw: i32 = (state % 61) - 20;
    let cmd: Cmd = MakeCmd(state);

    let staged: i32 = if i % 2 == 0 then RunStage(&lin, raw)
                                    else RunStage(&mod, raw);
    let out: i32 = EvalCmd(cmd, staged);
    shift_sum += ExtractShiftOrZero(cmd);

    if (let .Scale(k: i32) = cmd) {
      log += "S";
      filter.Step(k + out);
    } else {
      log += "O";
      filter.Step(out);
    }

    let opt_v: Core.Optional(i32) = PositiveOpt(out);
    if (opt_v.HasValue()) {
      opt_sum += opt_v.Get();
    }

    let p1: Packet = {.code = staged, .tag = i};
    let p2: Packet = {.code = filter.State() % 101, .tag = raw};
    digest_acc = (digest_acc + CombineDigest(p1, p2)) % 1000003;

    Cpp.PushRingAcc(&ring, SumTwoCpp(out, staged));
    buf[i as i64] = out;
    if (i < 8) {
      bank.slots[i] = if out < 0 then -out else out;
    }
    ++i;
  }

  // Sort interior subslice of Core.Buf in place and verify checksum.
  let sub: Core.Slice(i32) = buf.AsSlice().Subslice(1, 11);
  SortSlice(sub);
  var sorted_hash: i32 = 13;
  for (v: i32 in sub) {
    sorted_hash = (sorted_hash * 29 + (v % 997) + 1000) % 1000003;
  }

  // Pointer-niche Optional mutation on bank slots.
  var mut_hits: i32 = 0;
  var step: i32 = 0;
  while (step < 6) {
    state = StepSeed(state);
    let found: Core.Optional(i32*) = FindSlotAbove(&bank, state % 80);
    if (found.HasValue()) {
      ++mut_hits;
      *found.Get() = (*found.Get()) / 2;
    }
    ++step;
  }
  var bank_sum: i32 = 0;
  for (v: i32 in bank.slots) {
    bank_sum += v;
  }

  Core.Print(filter.State());
  Core.Print(ring.sum);
  Core.Print(ring.count);
  Core.Print(opt_sum);
  Core.Print(shift_sum);
  Core.Print(digest_acc);
  Core.Print(sorted_hash);
  Core.Print(buf[0]);
  Core.Print(buf[11]);
  Core.Print(mut_hits);
  Core.Print(bank_sum);
  Core.Print(HashStr(log));
  Core.Print(if log > "run:A" then 1 else 0);
  PrintStr(log);
  return 0;
}
