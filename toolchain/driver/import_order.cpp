// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/import_order.h"

#include "llvm/ADT/BitVector.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/Sequence.h"

namespace Carbon {

// Returns `from` and what it reaches.
static auto GetReachable(llvm::ArrayRef<llvm::BitVector> edges, int from)
    -> llvm::BitVector {
  llvm::BitVector reachable(edges.size());
  reachable.set(from);
  llvm::SmallVector<int> worklist = {from};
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

auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int> {
  int size = files.size();
  llvm::DenseMap<const SemIR::File*, int> indices;
  for (auto [i, file] : llvm::enumerate(files)) {
    indices.insert({file, i});
  }

  // A library has the index of its API file.
  llvm::SmallVector<int> libraries;
  for (auto [i, file] : llvm::enumerate(files)) {
    const auto* api =
        file->import_irs().Get(SemIR::ImportIRId::ApiForImpl).sem_ir;
    auto it = indices.find(api);
    libraries.push_back(it == indices.end() ? i : it->second);
  }

  // For each library, itself and those that one of its files imports, directly
  // or not.
  llvm::SmallVector<llvm::BitVector> imports(size, llvm::BitVector(size));
  for (auto [i, file] : llvm::enumerate(files)) {
    for (const auto& import_ir : file->import_irs().values()) {
      if (auto it = indices.find(import_ir.sem_ir); it != indices.end()) {
        imports[libraries[i]].set(libraries[it->second]);
      }
    }
  }
  llvm::SmallVector<llvm::BitVector> needs;
  for (int library : llvm::seq(size)) {
    needs.push_back(GetReachable(imports, library));
  }

  llvm::SmallVector<int> order;
  llvm::BitVector pending(size, true);
  while (pending.any()) {
    // Find the first file whose library needs only libraries that are in the
    // order, or that need it too.
    int next = *llvm::find_if(pending.set_bits(), [&](int file) {
      int library = libraries[file];
      return llvm::all_of(pending.set_bits(), [&](int other) {
        return !needs[library][libraries[other]] ||
               needs[libraries[other]][library];
      });
    });
    // Add all files of these libraries.
    for (int file : llvm::seq(size)) {
      if (pending[file] && needs[libraries[next]][libraries[file]]) {
        order.push_back(file);
        pending.reset(file);
      }
    }
  }
  return order;
}

}  // namespace Carbon
