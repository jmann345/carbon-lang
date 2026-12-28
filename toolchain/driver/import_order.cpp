// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/import_order.h"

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

// Appends the files of `pending` to `order`. `needs` has the files that should
// come before each file, and `imports` those of them that must.
static auto AppendInOrder(llvm::ArrayRef<FileSet> imports,
                          llvm::ArrayRef<FileSet> needs, FileSet pending,
                          llvm::SmallVector<int>& order) -> void {
  llvm::SmallVector<FileSet> reachable(needs.size());
  for (int file : pending.set_bits()) {
    reachable[file] = GetReachable(needs, file, pending);
  }

  while (pending.any()) {
    // Find the first file that needs only files that need it too.
    auto is_next = [&](int file) {
      return llvm::all_of(pending.set_bits(), [&](int other) {
        return !reachable[file][other] || reachable[other][file];
      });
    };
    int next = *llvm::find_if(pending.set_bits(), is_next);
    FileSet cycle = reachable[next];
    cycle &= pending;
    pending.reset(cycle);

    // Imports have no cycles, so one of the files imports none of the others.
    // It is first, and that can leave an order for the others.
    int first = *llvm::find_if(cycle.set_bits(), [&](int file) {
      return !imports[file].anyCommon(cycle);
    });
    order.push_back(first);
    cycle.reset(first);
    if (cycle.any()) {
      AppendInOrder(imports, needs, std::move(cycle), order);
    }
  }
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

  llvm::SmallVector<int> order;
  AppendInOrder(imports, needs, std::move(all), order);
  CARBON_CHECK(static_cast<int>(order.size()) == size);
  return order;
}

}  // namespace Carbon
