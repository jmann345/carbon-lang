// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstdio>

struct Ticket {
  explicit Ticket(bool is_original) {
    if (is_original) {
      original = this;
      Log("original");
    } else {
      argument = this;
      Log("factory");
    }
  }
  Ticket(const Ticket&) {
    argument = this;
    Log("copy");
  }
  ~Ticket() {
    Log("drop");
    if (this == argument) {
      argument = nullptr;
    }
  }

  void Log(const char* event) const {
    std::printf("%s %d %d\n", event, this == original, this == argument);
  }

  inline static Ticket* original;
  inline static Ticket* argument;
};

static Ticket Make() { return Ticket(false); }
static Ticket Factory() { return Make(); }
static void Take(Ticket t) { t.Log("take"); }

int main() {
  Ticket original(true);
  Take(Factory());
  Take(Ticket(original));
}
