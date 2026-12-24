// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The equivalent C++17 program for for_destroys_diff.carbon. Each loop is
// written as docs/design/control_flow/loops.md desugars it, and an exception
// takes the place of a failing `?`.

#include <cstdio>

namespace {

struct Object {
  int id;
  explicit Object(int object_id) : id(object_id) { std::printf("%d\n", id); }
  Object(const Object& other) : Object(other.id + 100) {}
  auto operator=(const Object&) -> Object& = delete;
  ~Object() { std::printf("%d\n", -id); }
};

template <typename T>
struct Optional {
  bool has_value = false;
  union {
    T value;
  };
  Optional() {}
  explicit Optional(const T& some) : has_value(true), value(some) {}
  Optional(const Optional&) = delete;
  auto operator=(const Optional&) -> Optional& = delete;
  ~Optional() {
    if (has_value) {
      value.~T();
    }
  }
  auto Get() const -> T { return value; }
};

struct Cursor {
  int at;
  Object object;
};

struct Objects {
  int size;
  Object object;
  auto NewCursor() const -> Cursor { return {0, Object(20)}; }
  auto Next(Cursor& cursor) const -> Optional<Object> {
    if (cursor.at == size) {
      return Optional<Object>();
    }
    ++cursor.at;
    return Optional<Object>(Object(cursor.at));
  }
};
auto MakeObjects(int size) -> Objects { return {size, Object(10)}; }

struct Pair {
  Object x;
  Object y;
};
struct Pairs {
  int size;
  auto NewCursor() const -> int { return 0; }
  auto Next(int& cursor) const -> Optional<Pair> {
    if (cursor == size) {
      return Optional<Pair>();
    }
    ++cursor;
    return Optional<Pair>(Pair{Object(cursor), Object(cursor + 50)});
  }
};

struct ObjectArray {
  Object objects[2];
  auto NewCursor() const -> int { return 0; }
  auto Next(int& cursor) const -> Optional<Object> {
    if (cursor == 2) {
      return Optional<Object>();
    }
    return Optional<Object>(objects[cursor++]);
  }
};

struct Failure {};

auto Find(int id) -> void {
  if (id == 4) {
    throw Failure();
  }
}

auto Loop(const Objects& range, int way) -> void {
  {
    Cursor cursor = range.NewCursor();
    int pass = 0;
    while (true) {
      const auto& element = range.Next(cursor);
      if (!element.has_value) {
        break;
      }
      Object object = element.Get();
      ++pass;
      if (pass == 2) {
        if (way == 1) {
          break;
        }
        if (way == 2) {
          continue;
        }
        if (way == 3) {
          return;
        }
        Find(way);
      }
      std::printf("1000\n");
    }
  }
  std::printf("1001\n");
}

// The range is a temporary of the `for`, so it is destroyed when the loop ends.
auto TemporaryRange(int size, int way) -> void {
  {
    const Objects& range = MakeObjects(size);
    Cursor cursor = range.NewCursor();
    while (true) {
      const auto& element = range.Next(cursor);
      if (!element.has_value) {
        break;
      }
      Object object = element.Get();
      if (object.id == 202) {
        if (way == 1) {
          break;
        }
        if (way == 2) {
          continue;
        }
        if (way == 3) {
          return;
        }
        Find(way);
      }
      std::printf("1000\n");
    }
  }
  std::printf("1001\n");
}

auto InnerLoop(int way) -> bool {
  Pairs range = {2};
  int cursor = range.NewCursor();
  while (true) {
    const auto& element = range.Next(cursor);
    if (!element.has_value) {
      break;
    }
    Pair pair = element.Get();
    Object x = pair.x;
    Object y = pair.y;
    if (x.id == 302) {
      if (way == 1) {
        break;
      }
      if (way == 2) {
        continue;
      }
      if (way == 3) {
        return false;
      }
      Find(way);
    }
    std::printf("1000\n");
  }
  return true;
}

auto Nested(int way) -> void {
  const Objects& range = MakeObjects(2);
  Cursor cursor = range.NewCursor();
  while (true) {
    const auto& element = range.Next(cursor);
    if (!element.has_value) {
      break;
    }
    Object outer = element.Get();
    if (!InnerLoop(way)) {
      return;
    }
    std::printf("1001\n");
  }
}

auto Array() -> void {
  ObjectArray objects = {{Object(1), Object(2)}};
  int cursor = objects.NewCursor();
  while (true) {
    const auto& element = objects.Next(cursor);
    if (!element.has_value) {
      break;
    }
    Object object = element.Get();
    std::printf("1000\n");
  }
}

template <typename Function>
auto Try(Function function) -> void {
  try {
    function();
  } catch (const Failure&) {
  }
}

}  // namespace

auto main() -> int {
  for (int way = 0; way <= 4; ++way) {
    for (int kind = 2000; kind <= 4000; kind += 1000) {
      std::printf("%d\n", kind + way);
      Try([&] { TemporaryRange(3, way); });
    }
    std::printf("%d\n", 5000 + way);
    Try([&] { Loop(MakeObjects(3), way); });
    std::printf("%d\n", 6000 + way);
    Try([&] { Nested(way); });
  }
  std::printf("7000\n");
  for (int i = 0; i < 3; ++i) {
    TemporaryRange(0, 0);
  }
  Loop(MakeObjects(0), 0);
  Array();
  // The object that the Carbon version uses for its type.
  std::printf("0\n");
  return 0;
}
