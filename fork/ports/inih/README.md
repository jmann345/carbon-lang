# inih in Carbon

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

[The parser](parser.carbon) ports the default file parser from
[Ben Hoyt's inih](https://github.com/benhoyt/inih/tree/523093ea012a3591550a676f9d811557a1243ee0)
under the [BSD-3-Clause license](LICENSE.md). Carbon splits lines, tracks
sections and continued values, and reports errors. The C library supplies
file I/O and character classification.

Import `Inih library "parser"` and implement `Inih.Handler`. Each call to
`Handle` borrows the section, name and value. Copy any text you keep beyond
the call. Returning `false` marks that line as an error. Parsing continues,
and `ErrorOnLine` names the first bad line. A file read error takes precedence.
`Parse` opens and closes a file by name. With `ParseFile` the caller owns
the open stream.

The
[conformance program](../../conformance/programs/project/inih_parser/main.carbon)
uses this same library through a relative symlink. It supplies a temporary
stream and prints the callback sequence. The 200-byte line buffer reserves one
byte for the terminator. Section and name buffers each hold 49 bytes of text. A
50-byte key and its continuation therefore reach the handler under the same
truncated name. Earlier inih releases can differ here.

The reference files have these SHA-256 digests with their original LF endings.

```text
817eb7cc6c7854dc0e619c6a9c79ec27e46256aeeba1e279f0b7f647d8ca9aba  ini.c
db3995229183d50d42cb675bf048f04525aed857fe3e4e39a54a1d7dd2f0f2e9  ini.h
9ae3b39e83e9158e44b67733baa3bb2d84e80efdcfb14a5820210a42c7abdf7f  LICENSE.txt
```

The [Fork ports job](/.github/workflows/fork_ports.yaml) checks out the
pinned inih source in CI. It checks all three digests, then compares the
original and three Carbon builds with 33 expected traces. The test prints
the length and bytes of each callback argument, the first error line and
the call count. This catches truncation within a UTF-8 sequence, embedded
zero bytes and errors in continuation lines before a reader joins values.

To run only the Carbon side with a local compiler, use
`python3 -B parser_test.py --carbon /path/to/carbon --carbon-only` in this
directory. The original C implementation runs in CI.

Use `--memcheck` to run each parser invocation under Valgrind. The same
exit status, standard output and empty standard error are required.
The manual **Fork ports** run accepts `memcheck` for all three ports.
It checks every inih trace, the Earcut comparisons and rejections, and
the civil time examples and invalid inputs. The full civil time cycle
still runs outside Valgrind.
