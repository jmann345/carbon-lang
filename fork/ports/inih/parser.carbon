// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The BSD-3-Clause terms for the original parser are in LICENSE.md.
// A port of ini.c and ini.h: reads an INI file line by line and gives each
// name and value to a handler.
//
// inih, copyright (C) 2009-2025, Ben Hoyt, New BSD license.

package Inih library "parser";

import Cpp library "<cctype>";
import Cpp library "<cstdio>";
import Cpp library "<cstring>";
import Cpp library "<string>";

// How reading a file ended.
choice ParseStatus {
  Ok,
  // The first line that is wrong. The parser reads the lines after it too.
  ErrorOnLine(line: i32),
  CannotOpen,
  CannotRead
}

// Gets each name and value. Returns false if it does not accept them, which
// makes the line an error.
interface Handler {
  fn Handle(ref self, section: str, name: str, value: str) -> bool;
}

// The sizes include the 0 at the end, as in ini.h. The first two are functions
// because a `let` can not be the bound of an array.
private eval fn MaxLine() -> Core.IntLiteral { return 200; }
private eval fn AbyssSize() -> Core.IntLiteral { return 16; }
let MaxSection: i64 = 50;
let MaxName: i64 = 50;

private fn IsSpace(c: char) -> bool { return Cpp.isspace(c as i32) != 0; }

private fn Contains(chars: str, c: char) -> bool {
  var i: i64 = 0;
  while (i < chars.Size()) {
    if (chars[i] == c) { return true; }
    ++i;
  }
  return false;
}

private fn AsStr(text: Core.Slice(char)) -> str {
  return Core.String.UnsafeMake(text.Data(), text.Size());
}

private fn SkipSpace(text: Core.Slice(char)) -> Core.Slice(char) {
  var start: i64 = 0;
  while (start < text.Size() and IsSpace(text[start])) { ++start; }
  return text.Subslice(start, text.Size());
}

private fn StripEnd(text: Core.Slice(char)) -> Core.Slice(char) {
  var end: i64 = text.Size();
  while (end > 0 and IsSpace(text[end - 1])) { --end; }
  return text.Subslice(0, end);
}

// Returns the index of the first of `chars` or of an inline comment, or the
// size if there is neither. Only a `;` after a space starts a comment.
private fn FindCharsOrComment(text: Core.Slice(char), chars: str) -> i64 {
  var was_space: bool = false;
  var i: i64 = 0;
  while (i < text.Size()) {
    let c: char = text[i];
    if (Contains(chars, c) or (was_space and c == ';')) { return i; }
    was_space = IsSpace(c);
    ++i;
  }
  return i;
}

private fn WithoutComment(text: Core.Slice(char)) -> Core.Slice(char) {
  return text.Subslice(0, FindCharsOrComment(text, ""));
}

// Returns at most `size - 1` characters.
private fn Truncate(text: Core.Slice(char), size: i64) -> Core.Slice(char) {
  if (text.Size() < size) { return text; }
  return text.Subslice(0, size - 1);
}

// The state of the parser between two lines.
class Parser {
  fn Make() -> Parser {
    return {.section = Core.StringBuf.Make(""),
            .previous_name = Core.StringBuf.Make("")};
  }

  // Handles one line. Returns false if it is wrong.
  fn ParseLine[H: Handler](ref self, line: Core.Slice(char), handler: H*)
      -> bool {
    let start: Core.Slice(char) = StripEnd(SkipSpace(line));
    if (start.Size() == 0 or Contains(";#", start[0])) { return true; }

    let is_indented: bool = start.Data() != line.Data();
    if (is_indented and self.previous_name.Size() > 0) {
      // It continues the value of the previous name.
      return handler->Handle(self.section, self.previous_name,
                             AsStr(StripEnd(WithoutComment(start))));
    }

    if (start[0] == '[') {
      let rest: Core.Slice(char) = start.Subslice(1, start.Size());
      let end: i64 = FindCharsOrComment(rest, "]");
      if (end == rest.Size() or rest[end] != ']') { return false; }
      self.section = Core.StringBuf.Make(
          AsStr(Truncate(rest.Subslice(0, end), MaxSection)));
      self.previous_name = Core.StringBuf.Make("");
      return true;
    }

    let end: i64 = FindCharsOrComment(start, "=:");
    if (end == start.Size() or not Contains("=:", start[end])) { return false; }
    self.previous_name = Core.StringBuf.Make(
        AsStr(Truncate(StripEnd(start.Subslice(0, end)), MaxName)));
    let value: Core.Slice(char) =
        WithoutComment(start.Subslice(end + 1, start.Size()));
    return handler->Handle(self.section, self.previous_name,
                           AsStr(StripEnd(SkipSpace(value))));
  }

  private var section: Core.StringBuf;
  private var previous_name: Core.StringBuf;
}

private fn HasByteOrderMark(line: Core.Slice(char)) -> bool {
  return line.Size() >= 3 and
         AsStr(line.Subslice(0, 3)) == "\xEF\xBB\xBF";
}

// These call C++ for the two generic functions below: another library that uses
// a generic function which calls C++ itself does not link.
private fn OpenFile(filename: Cpp.std.string) -> Core.Optional(Cpp.FILE*) {
  let mode: Cpp.std.string = Cpp.std.string.basic_string("r");
  return Cpp.fopen(filename.c_str(), mode.c_str());
}
private fn CloseFile(file: Cpp.FILE*) { Cpp.fclose(file); }

// Reads at most `buffer.Size() - 1` characters of a line. Returns the part of
// the buffer that has them, or nothing at the end of the file.
private fn ReadLine(buffer: Core.Slice(char), file: Cpp.FILE*)
    -> Core.Optional(Core.Slice(char)) {
  if (not Cpp.fgets(buffer.Data(), buffer.Size() as i32, file).HasValue()) {
    return Core.Optional(Core.Slice(char)).None();
  }
  return Core.Optional(Core.Slice(char)).Some(
      buffer.Subslice(0, Cpp.strlen(buffer.Data()) as i64));
}

// Reads the rest of a line and drops it. Returns false if there is none.
private fn SkipLine(file: Cpp.FILE*) -> bool {
  var abyss: array(char, AbyssSize());
  var skipped: bool = false;
  while (true) {
    let part: Core.Optional(Core.Slice(char)) =
        ReadLine(Core.Slice(char).FromArray(&abyss), file);
    if (not part.HasValue()) { return skipped; }
    skipped = true;
    let text: Core.Slice(char) = part.Get();
    if (text.Size() > 0 and text[text.Size() - 1] == '\n') { return true; }
  }
}

// Parses an open file. Does not close it.
fn ParseFile[H: Handler](file: Cpp.FILE*, handler: H*) -> ParseStatus {
  var buffer: array(char, MaxLine());
  var parser: Parser = Parser.Make();
  var line_number: i32 = 0;
  var error_line: i32 = 0;

  while (true) {
    let read: Core.Optional(Core.Slice(char)) =
        ReadLine(Core.Slice(char).FromArray(&buffer), file);
    if (not read.HasValue()) { break; }
    ++line_number;
    var line: Core.Slice(char) = read.Get();

    // A line that is too long is an error, and its rest is dropped.
    if (line.Size() == MaxLine() - 1 and line[line.Size() - 1] != '\n' and
        SkipLine(file) and error_line == 0) {
      error_line = line_number;
    }

    if (line_number == 1 and HasByteOrderMark(line)) {
      line = line.Subslice(3, line.Size());
    }
    if (not parser.ParseLine(line, handler) and error_line == 0) {
      error_line = line_number;
    }
  }

  if (Cpp.ferror(file) != 0) { return ParseStatus.CannotRead; }
  if (error_line > 0) { return ParseStatus.ErrorOnLine(error_line); }
  return ParseStatus.Ok;
}

// Opens and parses the file.
fn Parse[H: Handler](filename: Cpp.std.string, handler: H*) -> ParseStatus {
  let file: Core.Optional(Cpp.FILE*) = OpenFile(filename);
  if (not file.HasValue()) { return ParseStatus.CannotOpen; }
  let status: ParseStatus = ParseFile(file.Get(), handler);
  CloseFile(file.Get());
  return status;
}
