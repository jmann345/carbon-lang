// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Compare every getter on the same input, including cases where the
// defaults in the normal example would hide an incorrect conversion.
import Inih library "reader";
import Cpp library "reader_storage.h";
import Cpp library "<iostream>";

fn Field(value: str) {
  ((Cpp.std.cout << value.Size()) << ":") << value;
}

fn Query(reader: Inih.Reader, section: str, name: str) {
  Field(section);
  Field(name);
  (Cpp.std.cout << " ") << reader.HasSection(section);
  (Cpp.std.cout << reader.HasValue(section, name)) << " ";

  var value: Core.StringBuf = reader.Get(section, name, "missing");
  var text: Core.StringBuf =
      reader.GetString(section, name, "empty or missing");
  Field(value);
  Field(text);
  (Cpp.std.cout << " ") << reader.GetInteger(section, name, -17);
  (Cpp.std.cout << " ") << reader.GetUnsigned(section, name, 19);
  (Cpp.std.cout << " ") << reader.GetInteger64(section, name, -23);
  (Cpp.std.cout << " ") << reader.GetUnsigned64(section, name, 29);
  (Cpp.std.cout << " ") << reader.GetReal(section, name, -0.625);
  (Cpp.std.cout << " ") << reader.GetBoolean(section, name, false);
  Cpp.std.cout << reader.GetBoolean(section, name, true);
  (Cpp.std.cout << " ") << reader.HasSection(section);
  (Cpp.std.cout << reader.HasValue(section, name)) << "\n";
}

fn Run() -> i32 {
  var reader: Inih.Reader = Inih.Reader.Read("queries.ini");
  if (reader.ParseError() < 0) { return 1; }
  // Round-trip precision for f64 distinguishes adjacent finite values.
  Cpp.std.cout.precision(17);
  (Cpp.std.cout << reader.ParseError()) << " ";
  var message: Core.StringBuf = reader.ParseErrorMessage();
  Field(message);
  Cpp.std.cout << "\n";

  Query(reader, "", "");
  let names: array(str, 14) = (
      "YES", "false", "Duplicate", "blank", "near", "tiny", "exponent",
      "signedzero", "invalid", "hex", "max", "negative", "nan", "absent");
  for (name: str in names) { Query(reader, "mIxEd", name); }
  Query(reader, "Mixed2", "");
  Query(reader, "box=tail", "k");
  Query(reader, "BOX", "Tail=K");
  Query(reader, "header", "absent");
  Query(reader, "mix", "Duplicate");
  return 0;
}
