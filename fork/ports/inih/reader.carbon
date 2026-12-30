// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// File loading, error reporting and value lookups from INIReader.cpp and
// INIReader.h. Copyright (C) 2009-2025, Ben Hoyt. See LICENSE.md for the
// original BSD-3-Clause terms.

package Inih library "reader";

import library "parser";
import Cpp library "<cctype>";
import Cpp library "<cstdio>";
import Cpp library "<cstdlib>";
import Cpp library "reader_storage.h";

private fn AppendLower(ref key: Cpp.std.string, text: str) {
  var i: i64 = 0;
  while (i < text.Size()) {
    // Carbon char holds an unsigned byte, as required by tolower.
    let lower: i32 = Cpp.tolower(text[i] as i32);
    key.push_back((lower as u8) as char);
    ++i;
  }
}

private fn MakeKey(section: str, name: str) -> Cpp.std.string {
  returned var key: Cpp.std.string = Cpp.std.string.basic_string("");
  AppendLower(ref key, section);
  key.push_back('=' as char);
  AppendLower(ref key, name);
  return var;
}

private fn ErrorCode(status: ParseStatus) -> i32 {
  match (status) {
    case .Ok => { return 0; }
    case .ErrorOnLine(line: i32) => { return line; }
    case .CannotOpen => { return -1; }
    case .CannotRead => { return -3; }
  }
}

// Read a file once. The reader owns its entries, including any read after
// the first bad line. Each string returned to the caller owns its bytes.
class Reader {
  fn Read(filename: str) -> Reader {
    returned var reader: Reader = {.values = Cpp.inih.Empty(), .error = 0};
    let path: Cpp.std.string = Cpp.std.string.basic_string(filename);
    let status: ParseStatus = Parse(path, &reader);
    reader.error = ErrorCode(status);
    return var;
  }

  fn ParseError(self) -> i32 { return self.error; }

  fn ParseErrorMessage(self) -> Core.StringBuf {
    if (self.error == 0) { return Core.StringBuf.Make(""); }
    if (self.error == -1) { return Core.StringBuf.Make("unable to open file"); }
    if (self.error == -3) { return Core.StringBuf.Make("unable to read file"); }
    let line: Cpp.std.string = Cpp.std.to_string(self.error);
    let number: str = Cpp.inih.View(line);
    return "parse error on line " + number + "; missing ']' or '='?";
  }

  fn HasValue(self, section: str, name: str) -> bool {
    let key: Cpp.std.string = MakeKey(section, name);
    return self.values.count(key) != 0;
  }

  // Only sections with at least one entry exist. Include the separator in
  // the prefix so that a search for "user" cannot match "users".
  fn HasSection(self, section: str) -> bool {
    let prefix: Cpp.std.string = MakeKey(section, "");
    let pos: Cpp.inih.Position = self.values.lower_bound(prefix);
    if (Cpp.inih.AtEnd(self.values, pos)) { return false; }
    return pos->first.compare(0, prefix.size(), prefix) == 0;
  }

  // A view of the stored bytes or the caller's fallback. Keep this private
  // so neither view escapes through a public getter.
  private fn Lookup(self, section: str, name: str, fallback: str) -> str {
    let key: Cpp.std.string = MakeKey(section, name);
    let pos: Cpp.inih.Position = self.values.find(key);
    if (Cpp.inih.AtEnd(self.values, pos)) { return fallback; }
    return Cpp.inih.View(pos->second);
  }

  // Use the fallback only for an absent key. An empty value is present.
  fn Get(self, section: str, name: str, fallback: str) -> Core.StringBuf {
    return Core.StringBuf.Make(self.Lookup(section, name, fallback));
  }

  // Use the fallback for an absent key or an empty value.
  fn GetString(self, section: str, name: str, fallback: str)
      -> Core.StringBuf {
    returned var text: Core.StringBuf = self.Get(section, name, "");
    if (text.Size() == 0) { text += fallback; }
    return var;
  }

  // The C conversions need a null terminator. They set end to the start on
  // failure and past the parsed prefix on success. Like INIReader, keep the
  // converted value even for overflow or trailing text. Base zero recognizes
  // octal and hexadecimal in addition to decimal.
  private fn NumberText(self, section: str, name: str) -> Cpp.std.string {
    let text: str = self.Lookup(section, name, "");
    return Cpp.std.string.basic_string(text);
  }

  fn GetInteger(self, section: str, name: str, fallback: i64) -> i64 {
    var text: Cpp.std.string = self.NumberText(section, name);
    let start: Core.Optional(char*) = text.data();
    var end: Core.Optional(char*) = Core.Optional(char*).None();
    let value: i64 = Cpp.strtol(text.c_str(), &end, 0);
    return if end != start then value else fallback;
  }

  fn GetInteger64(self, section: str, name: str, fallback: i64) -> i64 {
    var text: Cpp.std.string = self.NumberText(section, name);
    let start: Core.Optional(char*) = text.data();
    var end: Core.Optional(char*) = Core.Optional(char*).None();
    let value: i64 = Cpp.strtoll(text.c_str(), &end, 0) as i64;
    return if end != start then value else fallback;
  }

  fn GetUnsigned(self, section: str, name: str, fallback: u64) -> u64 {
    var text: Cpp.std.string = self.NumberText(section, name);
    let start: Core.Optional(char*) = text.data();
    var end: Core.Optional(char*) = Core.Optional(char*).None();
    let value: u64 = Cpp.strtoul(text.c_str(), &end, 0);
    return if end != start then value else fallback;
  }

  fn GetUnsigned64(self, section: str, name: str, fallback: u64) -> u64 {
    var text: Cpp.std.string = self.NumberText(section, name);
    let start: Core.Optional(char*) = text.data();
    var end: Core.Optional(char*) = Core.Optional(char*).None();
    let value: u64 = Cpp.strtoull(text.c_str(), &end, 0) as u64;
    return if end != start then value else fallback;
  }

  fn GetReal(self, section: str, name: str, fallback: f64) -> f64 {
    var text: Cpp.std.string = self.NumberText(section, name);
    let start: Core.Optional(char*) = text.data();
    var end: Core.Optional(char*) = Core.Optional(char*).None();
    let value: f64 = Cpp.strtod(text.c_str(), &end);
    return if end != start then value else fallback;
  }

  fn GetBoolean(self, section: str, name: str, fallback: bool) -> bool {
    var lower: Cpp.std.string = Cpp.std.string.basic_string("");
    AppendLower(ref lower, self.Lookup(section, name, ""));
    let text: str = Cpp.inih.View(lower);
    if (text == "true" or text == "yes" or text == "on" or text == "1") {
      return true;
    }
    if (text == "false" or text == "no" or text == "off" or text == "0") {
      return false;
    }
    return fallback;
  }

  // A set of section names sorts differently from the combined map keys.
  // For example, "user" precedes "user2" but "user2=" precedes "user=".
  fn Sections(self) -> Cpp.inih.Names {
    var sections: Cpp.inih.NameSet = Cpp.inih.EmptySet();
    var pos: Cpp.inih.Position = self.values.cbegin();
    while (not Cpp.inih.AtEnd(self.values, pos)) {
      // MakeKey always supplies a separator. Split at the first one.
      let end: u64 = pos->first.find('=' as char, 0);
      let section: Cpp.std.string = pos->first.substr(0, end);
      sections.insert(section);
      ++pos;
    }
    return Cpp.inih.CopyNames(sections);
  }

  // The entries starting with "section=" are contiguous and in key order.
  fn Keys(self, section: str) -> Cpp.inih.Names {
    returned var names: Cpp.inih.Names = Cpp.inih.EmptyNames();
    let prefix: Cpp.std.string = MakeKey(section, "");
    var pos: Cpp.inih.Position = self.values.lower_bound(prefix);
    while (not Cpp.inih.AtEnd(self.values, pos)) {
      if (pos->first.compare(0, prefix.size(), prefix) != 0) { break; }
      let size: u64 = pos->first.size() - prefix.size();
      let name: Cpp.std.string = pos->first.substr(prefix.size(), size);
      names.push_back(name);
      ++pos;
    }
    return var;
  }

  impl as Handler {
    fn Handle(ref self, section: str, name: str, value: str) -> bool {
      let key: Cpp.std.string = MakeKey(section, name);
      let text: Cpp.std.string = Cpp.std.string.basic_string(value);
      // Subscript creates the entry even when the first value is empty.
      if (not self.values[key].empty()) {
        let newline: Cpp.std.string = Cpp.std.string.basic_string("\n");
        self.values[key] += newline;
      }
      self.values[key] += text;
      return true;
    }
  }

  private var values: Cpp.inih.Values;
  private var error: i32;
}
