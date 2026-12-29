// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Capture callback order and bytes before any case folding or joining.
#include "ini.h"

#include <stdio.h>
#include <string.h>

static void field(const char* text) {
  printf("%zu:", strlen(text));
  fputs(text, stdout);
}

static int capture(void* count, const char* section, const char* name,
                   const char* value) {
  ++*(int*)count;
  field(section);
  field(name);
  field(value);
  putchar('\n');
  return strcmp(name, "reject") != 0 && strcmp(value, "deny") != 0;
}

int main(void) {
  int count = 0;
  int status = ini_parse_file(stdin, capture, &count);
  printf("#%d/%d\n", status, count);
  return 0;
}
