// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Storage library "write";

fn Write[T: Core.Assign & Core.Copy & Core.Destroy](
    slot: Core.MaybeUnformed(T)*, src: T) {
  (*slot) unsafe as T = src;
}
