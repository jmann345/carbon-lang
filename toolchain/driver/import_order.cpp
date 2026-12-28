// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/import_order.h"

#include <utility>

#include "common/check.h"
#include "llvm/ADT/BitVector.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/STLExtras.h"

namespace Carbon {

// A set of files has a bit for the index of each.
using FileSet = llvm::BitVector;

// Returns `file` and what it reaches through the files of `within`.
static auto GetReachable(llvm::ArrayRef<FileSet> edges, int file,
                         const FileSet& within) -> FileSet {
  FileSet reachable(edges.size());
  reachable.set(file);
  llvm::SmallVector<int> worklist = {file};
  while (!worklist.empty()) {
    for (int next : edges[worklist.pop_back_val()].set_bits()) {
      if (within[next] && !reachable[next]) {
        reachable.set(next);
        worklist.push_back(next);
      }
    }
  }
  return reachable;
}

namespace {
// Files that are not in the order yet, although all else that they need is.
struct PendingFiles {
  explicit PendingFiles(llvm::ArrayRef<FileSet> needs, FileSet files)
      : files(std::move(files)), reachable(needs.size()) {
    for (int file : this->files.set_bits()) {
      reachable[file] = GetReachable(needs, file, this->files);
    }
  }

  // Removes and returns the first group of files that need each other and none
  // of the other files.
  auto TakeGroup() -> FileSet {
    auto is_next = [&](int file) {
      return llvm::all_of(files.set_bits(), [&](int other) {
        return !reachable[file][other] || reachable[other][file];
      });
    };
    FileSet group = reachable[*llvm::find_if(files.set_bits(), is_next)];
    group &= files;
    files.reset(group);
    return group;
  }

  FileSet files;
  // For each file, those that it needs, directly or not.
  llvm::SmallVector<FileSet> reachable;
};
}  // namespace

// Returns all files in order. `needs` has the files that should come before
// each file, and `imports` those of them that must.
static auto OrderFiles(llvm::ArrayRef<FileSet> imports,
                       llvm::ArrayRef<FileSet> needs)
    -> llvm::SmallVector<int> {
  llvm::SmallVector<int> order;
  llvm::SmallVector<PendingFiles> stack;
  stack.push_back(PendingFiles(needs, FileSet(needs.size(), true)));
  while (!stack.empty()) {
    if (stack.back().files.none()) {
      stack.pop_back();
      continue;
    }
    FileSet group = stack.back().TakeGroup();
    // Imports have no cycles, so one of the files imports none of the others.
    // It is first, and that can leave an order for the others, which come
    // before the next group.
    int first = *llvm::find_if(group.set_bits(), [&](int file) {
      return !imports[file].anyCommon(group);
    });
    order.push_back(first);
    group.reset(first);
    if (group.any()) {
      stack.push_back(PendingFiles(needs, std::move(group)));
    }
  }
  return order;
}

auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int> {
  int size = files.size();
  llvm::DenseMap<const SemIR::File*, int> indices;
  for (auto [i, file] : llvm::enumerate(files)) {
    indices.insert({file, i});
  }

  llvm::SmallVector<FileSet> direct_imports(size, FileSet(size));
  // For each API file, the implementation files of the library.
  llvm::SmallVector<FileSet> impls(size, FileSet(size));
  for (auto [i, file] : llvm::enumerate(files)) {
    for (const auto& import_ir : file->import_irs().values()) {
      if (auto it = indices.find(import_ir.sem_ir); it != indices.end()) {
        direct_imports[i].set(it->second);
      }
    }
    const auto* api =
        file->import_irs().Get(SemIR::ImportIRId::ApiForImpl).sem_ir;
    if (auto it = indices.find(api); it != indices.end()) {
      impls[it->second].set(i);
    }
  }

  FileSet all(size, true);
  llvm::SmallVector<FileSet> imports;
  llvm::SmallVector<FileSet> needs;
  for (int i = 0; i < size; ++i) {
    imports.push_back(GetReachable(direct_imports, i, all));
    imports[i].reset(i);
    needs.push_back(imports[i]);
    for (int import : imports[i].set_bits()) {
      // The implementation files of one library don't need each other.
      if (!impls[import][i]) {
        needs[i] |= impls[import];
      }
    }
  }

  llvm::SmallVector<int> order = OrderFiles(imports, needs);
  CARBON_CHECK(static_cast<int>(order.size()) == size);
  return order;
}

}  // namespace Carbon
