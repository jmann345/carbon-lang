// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/import_order.h"

#include "llvm/ADT/BitVector.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/STLExtras.h"

namespace Carbon {

// A set of files has a bit for the index of each.
using FileSet = llvm::BitVector;

// Returns `file` and what it reaches.
static auto GetReachable(llvm::ArrayRef<FileSet> edges, int file) -> FileSet {
  FileSet reachable(edges.size());
  reachable.set(file);
  llvm::SmallVector<int> worklist = {file};
  while (!worklist.empty()) {
    for (int next : edges[worklist.pop_back_val()].set_bits()) {
      if (!reachable[next]) {
        reachable.set(next);
        worklist.push_back(next);
      }
    }
  }
  return reachable;
}

// Returns, for each file, itself and the files that should come before it.
static auto GetNeeds(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<FileSet> {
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

  llvm::SmallVector<FileSet> direct_needs;
  for (int i = 0; i < size; ++i) {
    FileSet imports = GetReachable(direct_imports, i);
    imports.reset(i);
    direct_needs.push_back(imports);
    for (int import : imports.set_bits()) {
      // The implementation files of one library don't need each other.
      if (!impls[import][i]) {
        direct_needs[i] |= impls[import];
      }
    }
  }

  llvm::SmallVector<FileSet> needs;
  for (int i = 0; i < size; ++i) {
    needs.push_back(GetReachable(direct_needs, i));
  }
  return needs;
}

auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int> {
  llvm::SmallVector<FileSet> needs = GetNeeds(files);
  llvm::SmallVector<int> order;
  FileSet pending(files.size(), true);
  while (pending.any()) {
    // Find the first file that needs only files that need it too. They are a
    // group, and everything else that they need is in the order.
    int next = *llvm::find_if(pending.set_bits(), [&](int file) {
      return llvm::all_of(pending.set_bits(), [&](int other) {
        return !needs[file][other] || needs[other][file];
      });
    });
    FileSet group = needs[next];
    group &= pending;
    llvm::append_range(order, group.set_bits());
    pending.reset(group);
  }
  return order;
}

}  // namespace Carbon
