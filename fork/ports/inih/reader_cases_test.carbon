// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Inih library "reader";
import Cpp library "reader_storage.h";

// Both the map entry and the local fallback expire before the caller checks
// the result. Use long strings so a borrowed heap allocation cannot suffice.
fn ReadValue(name: str) -> Core.StringBuf {
  var reader: Inih.Reader = Inih.Reader.Read("reader-cases.ini");
  var fallback: Core.StringBuf = Core.StringBuf.Make("a local default value");
  return reader.Get("mixed", name, fallback);
}

fn Run() -> i32 {
  var found: Core.StringBuf = ReadValue("NaMe");
  if (found != "Alpha\nBeta\nGammaDeltaEpsilon") { return 1; }
  var missing: Core.StringBuf = ReadValue("unknown");
  if (missing != "a local default value") { return 2; }

  var reader: Inih.Reader = Inih.Reader.Read("reader-cases.ini");
  if (reader.ParseError() != 11) { return 3; }
  if (not reader.HasSection("MIXED")) { return 4; }
  if (reader.HasSection("mix") or reader.HasSection("header")) { return 5; }
  if (not reader.HasValue("mixed", "BLANK")) { return 6; }
  if (reader.Get("mixed", "blank", "default") != "") { return 7; }
  if (reader.GetString("mixed", "blank", "default") != "default") { return 8; }
  if (reader.GetString("mixed", "absent", "default") != "default") { return 9; }
  if (reader.HasValue("mixed", "absent")) { return 10; }
  if (reader.GetString("mixed", "", "default") != "unnamed") { return 11; }
  if (reader.Get("mixed2", "saved", "") != "after first error") { return 12; }

  var missing_file: Inih.Reader = Inih.Reader.Read("absent.ini");
  if (missing_file.ParseError() != -1) { return 13; }
  // Linux opens a directory for reading, then fails the first read.
  var directory: Inih.Reader = Inih.Reader.Read(".");
  if (directory.ParseError() != -3) { return 14; }
  if (directory.ParseErrorMessage() != "unable to read file") { return 15; }

  // Check all eight spellings with a fallback opposite to the expected
  // value. The example alone cannot distinguish true from its fallback.
  if (not reader.GetBoolean("typed", "truth", false)) { return 16; }
  if (not reader.GetBoolean("typed", "yes", false)) { return 17; }
  if (not reader.GetBoolean("typed", "on", false)) { return 18; }
  if (not reader.GetBoolean("typed", "one", false)) { return 19; }
  if (reader.GetBoolean("typed", "falsehood", true)) { return 20; }
  if (reader.GetBoolean("typed", "no", true)) { return 21; }
  if (reader.GetBoolean("typed", "off", true)) { return 22; }
  if (reader.GetBoolean("typed", "zero", true)) { return 23; }
  if (reader.GetBoolean("typed", "almost", false)) { return 24; }
  if (not reader.GetBoolean("typed", "almost", true)) { return 25; }
  if (reader.GetBoolean("typed", "missing", false)) { return 26; }

  // Exercise distinct defaults after both syntax errors. A parsed zero is
  // independent of the fallback, even with no characters following it.
  if (reader.GetInteger("typed", "zero", -7) != 0) { return 27; }
  if (reader.GetInteger("typed", "invalid", -7) != -7) { return 28; }
  if (reader.GetUnsigned("typed", "missing", 8) != 8) { return 29; }
  if (reader.GetInteger64("typed", "missing", -9) != -9) { return 30; }
  if (reader.GetUnsigned64("typed", "blank", 10) != 10) { return 31; }
  if (reader.GetReal("typed", "invalid", -1.5) != -1.5) { return 32; }
  return 0;
}
