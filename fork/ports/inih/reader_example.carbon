// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Port of Ben Hoyt's INIReaderExample.cpp.
// Copyright (C) 2009-2025, Ben Hoyt. See LICENSE.md for the BSD-3-Clause terms.

import Inih library "reader";
import Cpp library "reader_storage.h";
import Cpp library "<iostream>";

fn List(names: Cpp.inih.Names) {
  var i: u64 = 0;
  while (i < names.size()) {
    let name: str = Cpp.inih.View(names[i]);
    ((Cpp.std.cout << "- ") << name) << "\n";
    ++i;
  }
}

fn Run() -> i32 {
  var reader: Inih.Reader = Inih.Reader.Read("../examples/test.ini");
  if (reader.ParseError() < 0) {
    Cpp.std.cout << "Can't load 'test.ini'\n";
    return 1;
  }

  // The example passes -1 to both unsigned getters. On LP64 that is u64 max.
  let missing: u64 = 0xFFFFFFFFFFFFFFFF;
  Cpp.std.cout << "Config loaded from 'test.ini': version=";
  Cpp.std.cout << reader.GetInteger("protocol", "version", -1);
  Cpp.std.cout << ", unsigned version=";
  Cpp.std.cout << reader.GetUnsigned("protocol", "version", missing);
  Cpp.std.cout << ", trillion=";
  Cpp.std.cout << reader.GetInteger64("user", "trillion", -1);
  Cpp.std.cout << ", unsigned trillion=";
  Cpp.std.cout << reader.GetUnsigned64("user", "trillion", missing);
  var name: Core.StringBuf = reader.Get("user", "name", "UNKNOWN");
  var email: Core.StringBuf = reader.Get("user", "email", "UNKNOWN");
  let name_text: str = name;
  let email_text: str = email;
  (Cpp.std.cout << ", name=") << name_text;
  (Cpp.std.cout << ", email=") << email_text;
  (Cpp.std.cout << ", pi=") << reader.GetReal("user", "pi", -1.0);
  (Cpp.std.cout << ", active=") << reader.GetBoolean("user", "active", true);
  Cpp.std.cout << "\n";

  Cpp.std.cout << "Has values: user.name=";
  Cpp.std.cout << reader.HasValue("user", "name");
  (Cpp.std.cout << ", user.nose=") << reader.HasValue("user", "nose");
  Cpp.std.cout << "\nHas sections: user=";
  Cpp.std.cout << reader.HasSection("user");
  (Cpp.std.cout << ", fizz=") << reader.HasSection("fizz");
  Cpp.std.cout << "\nSections:\n";
  let sections: Cpp.inih.Names = reader.Sections();
  List(sections);
  var i: u64 = 0;
  while (i < sections.size()) {
    let section: str = Cpp.inih.View(sections[i]);
    ((Cpp.std.cout << "Keys in section [") << section) << "]:\n";
    let keys: Cpp.inih.Names = reader.Keys(section);
    List(keys);
    ++i;
  }
  return 0;
}
