// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// C++17 oracle for project/multi_feature_stress_diff.carbon.

#include <cstdint>
#include <cstdio>
#include <optional>
#include <string>
#include <string_view>
#include <variant>
#include <vector>

struct CppFilter {
  int acc;
  int gain;
  CppFilter(int init, int g) : acc(init), gain(g) {}
  auto Step(int x) -> void { acc = (acc * 3 + x * gain + 7) % 100003; }
  auto State() const -> int { return acc; }
};

template <typename T>
struct CppRingAcc {
  T sum;
  int count;
};

template <typename T>
static auto MakeRingAcc(T init) -> CppRingAcc<T> {
  return {init, 0};
}

template <typename T>
static auto PushRingAcc(CppRingAcc<T>* r, T x) -> void {
  r->sum = r->sum + x;
  r->count = r->count + 1;
}

template <typename T>
static auto ReadRingAcc(const CppRingAcc<T>& r) -> T {
  return r.sum;
}

static auto StepSeed(int s) -> int { return (s * 1103 + 12345) % 65521; }

struct Stage {
  int weight;
  explicit Stage(int w) : weight(w) {}
  virtual ~Stage() = default;
  virtual auto Apply(int x) const -> int { return x + weight; }
};

struct LinearStage : Stage {
  int mult;
  LinearStage(int w, int m) : Stage(w), mult(m) {}
  auto Apply(int x) const -> int override { return x * mult + weight; }
};

struct ModStage : Stage {
  int modulus;
  ModStage(int w, int m) : Stage(w), modulus(m) {}
  auto Apply(int x) const -> int override {
    int shifted = x + weight;
    int abs_v = shifted < 0 ? -shifted : shifted;
    return (abs_v % modulus) + 1;
  }
};

static auto RunStage(const Stage* stage, int x) -> int {
  return stage->Apply(x);
}

struct ScaleCmd {
  int k;
};
struct ShiftCmd {
  int k;
};
struct DropCmd {};
using Cmd = std::variant<ScaleCmd, ShiftCmd, DropCmd>;

static auto MakeCmd(int seed) -> Cmd {
  int tag = seed % 5;
  int arg = (seed % 37) - 10;
  if (tag == 0 || tag == 1) {
    return ScaleCmd{arg};
  } else if (tag == 2 || tag == 3) {
    return ShiftCmd{arg};
  }
  return DropCmd{};
}

static auto EvalCmd(Cmd cmd, int x) -> int {
  if (auto* sc = std::get_if<ScaleCmd>(&cmd)) {
    if (sc->k > 0 && sc->k < 15) {
      return x * sc->k;
    }
    return x + sc->k;
  }
  if (auto* sh = std::get_if<ShiftCmd>(&cmd)) {
    return x + sh->k * 2;
  }
  return 0;
}

static auto ExtractShiftOrZero(Cmd cmd) -> int {
  if (auto* sh = std::get_if<ShiftCmd>(&cmd)) {
    return sh->k;
  }
  return 0;
}

struct Packet {
  int code;
  int tag;
  auto Digest() const -> int { return code * 7 + tag * 13; }
};

template <typename T>
static auto CombineDigest(T a, T b) -> int {
  return a.Digest() + b.Digest() * 3;
}

template <typename T>
static auto SumTwoCpp(T a, T b) -> T {
  CppRingAcc<T> acc = MakeRingAcc(a);
  PushRingAcc(&acc, b);
  return ReadRingAcc(acc);
}

static auto SortSlice(int* data, std::int64_t size) -> void {
  for (std::int64_t i = 1; i < size; ++i) {
    int key = data[i];
    std::int64_t j = i - 1;
    while (j >= 0 && data[j] > key) {
      data[j + 1] = data[j];
      j = j - 1;
    }
    data[j + 1] = key;
  }
}

static auto PositiveOpt(int x) -> std::optional<int> {
  if (x <= 0) {
    return std::nullopt;
  }
  return x;
}

struct Bank {
  int slots[8];
};

static auto FindSlotAbove(Bank* bank, int limit) -> int* {
  for (int i = 0; i < 8; ++i) {
    if (bank->slots[i] > limit) {
      return &bank->slots[i];
    }
  }
  return nullptr;
}

static auto HashStr(std::string_view s) -> int {
  int h = 5381;
  for (std::size_t i = 0; i < s.size(); ++i) {
    h = (h * 33 + static_cast<unsigned char>(s[i])) % 1000003;
  }
  return h;
}

static auto PrintStr(std::string_view s) -> void {
  for (char c : s) {
    std::putchar(static_cast<unsigned char>(c));
  }
  std::putchar('\n');
}

auto main() -> int {
  int state = 8831;
  CppFilter filter(11, 5);
  CppRingAcc<int> ring = MakeRingAcc<int>(0);

  LinearStage lin(9, 3);
  ModStage mod(17, 53);

  std::vector<int> buf(12, 0);
  Bank bank = {{0}};
  std::string log = "run:";

  int opt_sum = 0;
  int shift_sum = 0;
  int digest_acc = 0;

  for (int i = 0; i < 12; ++i) {
    state = StepSeed(state);
    int raw = (state % 61) - 20;
    Cmd cmd = MakeCmd(state);

    int staged = (i % 2 == 0) ? RunStage(&lin, raw) : RunStage(&mod, raw);
    int out = EvalCmd(cmd, staged);
    shift_sum += ExtractShiftOrZero(cmd);

    if (auto* sc = std::get_if<ScaleCmd>(&cmd)) {
      log += "S";
      filter.Step(sc->k + out);
    } else {
      log += "O";
      filter.Step(out);
    }

    std::optional<int> opt_v = PositiveOpt(out);
    if (opt_v.has_value()) {
      opt_sum += *opt_v;
    }

    Packet p1 = {staged, i};
    Packet p2 = {filter.State() % 101, raw};
    digest_acc = (digest_acc + CombineDigest(p1, p2)) % 1000003;

    PushRingAcc(&ring, SumTwoCpp(out, staged));
    buf[i] = out;
    if (i < 8) {
      bank.slots[i] = out < 0 ? -out : out;
    }
  }

  SortSlice(buf.data() + 1, 10);
  int sorted_hash = 13;
  for (int i = 1; i < 11; ++i) {
    sorted_hash = (sorted_hash * 29 + (buf[i] % 997) + 1000) % 1000003;
  }

  int mut_hits = 0;
  for (int step = 0; step < 6; ++step) {
    state = StepSeed(state);
    int* found = FindSlotAbove(&bank, state % 80);
    if (found != nullptr) {
      ++mut_hits;
      *found = (*found) / 2;
    }
  }
  int bank_sum = 0;
  for (int v : bank.slots) {
    bank_sum += v;
  }

  std::printf("%d\n", filter.State());
  std::printf("%d\n", ring.sum);
  std::printf("%d\n", ring.count);
  std::printf("%d\n", opt_sum);
  std::printf("%d\n", shift_sum);
  std::printf("%d\n", digest_acc);
  std::printf("%d\n", sorted_hash);
  std::printf("%d\n", buf[0]);
  std::printf("%d\n", buf[11]);
  std::printf("%d\n", mut_hits);
  std::printf("%d\n", bank_sum);
  std::printf("%d\n", HashStr(log));
  std::printf("%d\n", log > "run:A" ? 1 : 0);
  PrintStr(log);
  return 0;
}
