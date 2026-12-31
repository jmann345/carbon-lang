// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_CHECK_REGION_STACK_H_
#define CARBON_TOOLCHAIN_CHECK_REGION_STACK_H_

#include <utility>

#include "common/array_stack.h"
#include "llvm/ADT/STLExtras.h"
#include "toolchain/check/diagnostic_helpers.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::Check {

// Provides a stack of single-entry regions being built.
class RegionStack {
 public:
  // A callback for Context::TODO.
  using TodoFn = std::function<auto(SemIR::LocId, std::string)->void>;

  explicit RegionStack(TodoFn todo_fn) : todo_fn_(std::move(todo_fn)) {}

  // Mark the start of a new single-entry region with the given entry block.
  auto PushRegion(SemIR::InstBlockId entry_block_id) -> void {
    stack_.PushArray();
    stack_.AppendToTop(entry_block_id);
  }

  // Mark the start of a new empty, unreachable region.
  auto PushUnreachableRegion() -> void { stack_.PushArray(); }

  // Add `block_id` to the most recently pushed single-entry region. To preserve
  // the single-entry property, `block_id` must not be directly reachable from
  // any block outside the region. To ensure the region's blocks are in lexical
  // order, this should be called when the first parse node associated with this
  // block is handled, or as close as possible.
  auto AddToRegion(SemIR::InstBlockId block_id, SemIR::LocId loc_id) -> void {
    if (stack_.empty()) {
      todo_fn_(loc_id,
               "Control flow expressions are currently only supported inside "
               "functions.");
      return;
    }
    if (block_id == SemIR::InstBlockId::Unreachable) {
      return;
    }

    stack_.AppendToTop(block_id);
  }

  // Adds multiple blocks at once. The caller is responsible for validating that
  // each block is reachable.
  auto AddToRegion(llvm::ArrayRef<SemIR::InstBlockId> block_ids) -> void {
    stack_.AppendToTop(block_ids);
  }

  // Complete creation of the most recently pushed single-entry region, and
  // return a list of its blocks.
  auto PopRegion() -> llvm::SmallVector<SemIR::InstBlockId> {
    llvm::SmallVector<SemIR::InstBlockId> result(stack_.PeekArray());
    stack_.PopArray();
    return result;
  }

  // Pops a region, and does not return its contents.
  auto PopAndDiscardRegion() -> void { stack_.PopArray(); }

  // Removes the blocks after the first `num_blocks` from the most recently
  // pushed region, and returns them.
  auto TakeBlocksSince(size_t num_blocks)
      -> llvm::SmallVector<SemIR::InstBlockId> {
    auto blocks = PopRegion();
    llvm::SmallVector<SemIR::InstBlockId> taken(
        llvm::drop_begin(blocks, num_blocks));
    blocks.truncate(num_blocks);
    stack_.PushArray();
    stack_.AppendToTop(blocks);
    return taken;
  }

  // Adds blocks after `block_id` in the most recently pushed region.
  auto InsertAfter(SemIR::InstBlockId block_id,
                   llvm::ArrayRef<SemIR::InstBlockId> block_ids) -> void {
    auto blocks = PopRegion();
    auto* it = llvm::find(blocks, block_id);
    CARBON_CHECK(it != blocks.end(), "{0} is not in the region", block_id);
    blocks.insert(it + 1, block_ids.begin(), block_ids.end());
    stack_.PushArray();
    stack_.AppendToTop(blocks);
  }

  // Returns the top-most region.
  auto PeekRegion() -> llvm::ArrayRef<SemIR::InstBlockId> {
    return stack_.PeekArray();
  }

  // Returns the blocks of the region at `index`, counting from the bottom of
  // the stack.
  auto PeekRegionAt(int index) const -> llvm::ArrayRef<SemIR::InstBlockId> {
    return stack_.PeekArrayAt(index);
  }

  // Runs verification that the processing cleanly finished.
  auto VerifyOnFinish() const -> void {
    CARBON_CHECK(stack_.empty(), "region_stack still has {0} entries",
                 stack_.all_values_size());
  }

  // Returns true if any regions have been added.
  auto empty() -> bool { return stack_.empty(); }

  // Returns the number of open regions. A function body being checked is one
  // region (see function.cpp), and every captured expression region — a
  // pattern's type expression, a `match` `case` pattern, or a `case` guard —
  // pushes above it, so a depth greater than 1 inside a function means
  // checking is inside a captured region, except that the body of a statement
  // pack expansion also pushes a region, which is not a captured one
  // (handle_pack_expansion.cpp).
  auto depth() const -> int { return stack_.size(); }

 private:
  TodoFn todo_fn_;

  ArrayStack<SemIR::InstBlockId> stack_;
};

}  // namespace Carbon::Check

#endif  // CARBON_TOOLCHAIN_CHECK_REGION_STACK_H_
