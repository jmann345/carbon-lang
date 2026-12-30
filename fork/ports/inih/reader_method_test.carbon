// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import library "reader_settings_test";

fn Run() -> i32 {
  var error: i32 = -1;
  var found: Core.StringBuf =
      Settings.Read("test.ini", "uSeR", "NaMe", ref error);
  if (error != 0) { return 1; }
  var missing: Core.StringBuf =
      Settings.Read("test.ini", "user", "nose", ref error);
  if (error != 0) { return 2; }

  // A malformed header leaves later entries available. An empty entry
  // still has its own value.
  let path: str = "reader-cases.ini";
  var joined: Core.StringBuf = Settings.Read(path, "mixed", "name", ref error);
  if (error != 11) { return 3; }
  var saved: Core.StringBuf = Settings.Read(path, "mixed2", "saved", ref error);
  if (error != 11) { return 4; }
  var blank: Core.StringBuf = Settings.Read(path, "mixed", "blank", ref error);
  if (error != 11) { return 5; }
  var absent: Core.StringBuf =
      Settings.Read("absent.ini", "user", "name", ref error);
  if (error != -1) { return 6; }

  // Every reader and its local fallback have gone out of scope.
  if (found != "Bob Smith") { return 7; }
  if (missing != "no value configured for this key") { return 8; }
  if (joined != "Alpha\nBeta\nGammaDeltaEpsilon") { return 9; }
  if (saved != "after first error") { return 10; }
  if (blank != "") { return 11; }
  if (absent != "no value configured for this key") { return 12; }
  return 0;
}
