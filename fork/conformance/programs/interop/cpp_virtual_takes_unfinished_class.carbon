// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL a virtual function with a C++ slot can't have the class around its class as a value parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   86
//   160
//
// The class around it is complete when the function is called, as in C++.

import Core library "io";
import Cpp;

inline Cpp '''c++
template <class T>
struct Handler {
  virtual ~Handler() {}
  virtual int OnPointer(const T* _Nonnull t) { return 0; }
  virtual int OnValue(const T& t) { return 0; }
};
''';

class Server {
  class OnClick {
    extend base: Cpp.Handler(Server);
    var extra: i32;
    override fn OnPointer(self, server: const Server*) -> i32 {
      return server->port + self.extra;
    }
    override fn OnValue(unused self, server: Server) -> i32 {
      return server.port * 2;
    }
  }
  var port: i32;
}

fn Run() {
  var server: Server = {.port = 80};
  var handler: Server.OnClick = {.base = Cpp.Handler(Server).Handler(),
                                 .extra = 6};
  Core.Print(handler.OnPointer(&server));
  Core.Print(handler.OnValue(server));
}
