// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/import_order.h"

#include "common/check.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/Sequence.h"
#include "llvm/ADT/SetVector.h"

namespace Carbon {

namespace {
// The files that have to come before a file, by index.
struct Dependencies {
  // Those that it imports, directly or not.
  llvm::SetVector<int> imports;
  // The implementation files of those.
  llvm::SetVector<int> impls;
};
}  // namespace

// Returns true if `from` can't come before `to` does, given that the files in
// `done` are placed.
static auto Needs(llvm::ArrayRef<Dependencies> dependencies,
                  llvm::ArrayRef<bool> done, int from, int to) -> bool {
  llvm::SetVector<int> reached;
  reached.insert(from);
  for (int i = 0; i < static_cast<int>(reached.size()); ++i) {
    const auto& [imports, impls] = dependencies[reached[i]];
    for (int next : llvm::concat<const int>(imports, impls)) {
      if (next == to) {
        return true;
      }
      if (!done[next]) {
        reached.insert(next);
      }
    }
  }
  return false;
}

auto GetImportOrder(llvm::ArrayRef<const SemIR::File*> files)
    -> llvm::SmallVector<int> {
  int size = files.size();
  llvm::DenseMap<const SemIR::File*, int> indices;
  for (auto [i, file] : llvm::enumerate(files)) {
    indices.insert({file, i});
  }

  llvm::SmallVector<llvm::SmallVector<int>> impls(size);
  llvm::SmallVector<int> apis(size, -1);
  for (auto [i, file] : llvm::enumerate(files)) {
    const auto* api =
        file->import_irs().Get(SemIR::ImportIRId::ApiForImpl).sem_ir;
    if (auto it = indices.find(api); it != indices.end()) {
      impls[it->second].push_back(i);
      apis[i] = it->second;
    }
  }

  llvm::SmallVector<Dependencies> dependencies(size);
  auto add_imports = [&](int i, llvm::SetVector<int>& imports) {
    for (const auto& import_ir : files[i]->import_irs().values()) {
      if (auto it = indices.find(import_ir.sem_ir); it != indices.end()) {
        imports.insert(it->second);
      }
    }
  };
  for (int i : llvm::seq(size)) {
    auto& [file_imports, file_impls] = dependencies[i];
    add_imports(i, file_imports);
    // The set grows while this visits it.
    for (int k = 0; k < static_cast<int>(file_imports.size()); ++k) {
      int import = file_imports[k];
      add_imports(import, file_imports);
      if (import != apis[i]) {
        file_impls.insert_range(impls[import]);
      }
    }
    file_imports.remove(i);
    file_impls.remove(i);
  }

  llvm::SmallVector<int> order;
  llvm::SmallVector<bool> done(size, false);
  auto is_done = [&](int i) { return done[i]; };
  auto is_ready = [&](int i) {
    return !done[i] && llvm::all_of(dependencies[i].imports, is_done) &&
           llvm::all_of(dependencies[i].impls, is_done);
  };
  // In a cycle, a file that waits only for files that wait for it is next.
  // Imports have no cycles, so one such file has all its imports.
  auto is_next_in_cycle = [&](int i) {
    return !done[i] && llvm::all_of(dependencies[i].imports, is_done) &&
           llvm::all_of(dependencies[i].impls, [&](int impl) {
             return done[impl] || Needs(dependencies, done, impl, i);
           });
  };
  while (static_cast<int>(order.size()) < size) {
    auto all = llvm::seq(size);
    auto next = llvm::find_if(all, is_ready);
    if (next == all.end()) {
      next = llvm::find_if(all, is_next_in_cycle);
    }
    CARBON_CHECK(next != all.end(), "Imports have a cycle");
    order.push_back(*next);
    done[*next] = true;
  }
  return order;
}

}  // namespace Carbon
