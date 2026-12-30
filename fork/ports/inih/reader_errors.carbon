// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Port of Ben Hoyt's INIReaderExampleErrors.cpp.
// Copyright (C) 2009-2025, Ben Hoyt. See LICENSE.md for the BSD-3-Clause terms.

import Inih library "reader";
import Cpp library "reader_storage.h";
import Cpp library "<iostream>";

fn Show(label: str, filename: str) {
  var reader: Inih.Reader = Inih.Reader.Read(filename);
  var message: Core.StringBuf = reader.ParseErrorMessage();
  let text: str = message;
  (Cpp.std.cout << label) << " errmsg: \"";
  (Cpp.std.cout << text) << "\"\n";
}

fn Run() {
  Show("reader_file_not_found", "/file_that_does_not_exist.ini");
  Show("reader_parse_error", "../tests/name_only_after_error.ini");
  Show("reader_success", "../tests/normal.ini");
}
