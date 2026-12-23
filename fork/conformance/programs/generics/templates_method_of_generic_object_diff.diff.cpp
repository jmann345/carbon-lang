// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// C++ oracle for templates_method_of_generic_object_diff.carbon.

#include <cstdint>
#include <cstdio>

static std::int32_t Bump(std::int32_t& self, std::int32_t n) {
  return self += n;
}

static std::int32_t Bump(bool& self, std::int32_t n) {
  self = !self;
  return n;
}

template <typename T>
struct Total {
  template <typename U>
  std::int32_t Add(U x) {
    total += x;
    return total;
  }
  template <typename U>
  std::int32_t With(U x) const {
    return total + x;
  }

  T last;
  std::int32_t total;
};

template <typename T>
struct Named : Total<T> {
  std::int32_t id;
};

template <typename T>
struct Owner {
  template <typename U>
  std::int32_t Field(U x) {
    std::int32_t first = sum.Add(x);
    return first * 100 + sum.With(x);
  }
  template <typename U>
  std::int32_t Local(U x) const {
    Total<T> local = {sum.last, 10};
    std::int32_t first = local.Add(x);
    return first * 100 + local.With(x);
  }
  template <typename U>
  std::int32_t Pointer(U x) {
    Total<T>* p = &sum;
    return p->Add(p->Add(x));
  }
  template <typename U>
  std::int32_t Temporary(U x) const {
    return Total<T>{sum.last, 20}.Add(x);
  }
  template <typename U>
  std::int32_t Elements(U x) const {
    Total<T> elements[2] = {{sum.last, 1}, {sum.last, 2}};
    std::int32_t result = 0;
    for (Total<T>& element : elements) {
      result = result * 100 + element.Add(x);
    }
    return result;
  }
  template <typename U>
  std::int32_t Base(U x) const {
    Named<T> named = {{sum.last, 3}, 5};
    std::int32_t first = named.Add(x);
    return first * 100 + named.With(named.id);
  }
  template <typename U>
  std::int32_t Interface(U x) {
    return Bump(sum.last, x);
  }

  Total<T> sum;
};

static void Print(std::int32_t n) { std::printf("%d\n", n); }

template <typename T>
static void CallAll(T last, std::int32_t x) {
  Owner<T> owner = {{last, x}};
  Print(owner.Field(x));
  Print(owner.Local(x));
  Print(owner.Pointer(x));
  Print(owner.Temporary(x));
  Print(owner.Elements(x));
  Print(owner.Base(x));
  Print(owner.Interface(x));
  Print(owner.sum.total);
}

int main() {
  CallAll<std::int32_t>(40, 7);
  CallAll<bool>(true, 8);
  return 0;
}
