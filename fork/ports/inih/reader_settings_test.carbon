// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "reader_settings_test";

import Inih library "reader";
import Cpp library "reader_storage.h";

// Keep the map in the file that imports its C++ declaration. The caller
// gets the parse status and an owned value even after a syntax error.
class Settings {
  fn Read(path: str, section: str, name: str, ref error: i32)
      -> Core.StringBuf {
    var reader: Inih.Reader = Inih.Reader.Read(path);
    error = reader.ParseError();
    var fallback: Core.StringBuf =
        Core.StringBuf.Make("no value configured for this key");
    return reader.Get(section, name, fallback);
  }
}
