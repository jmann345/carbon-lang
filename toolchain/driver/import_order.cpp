// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/import_order.h"

#include <string>

#include "llvm/ADT/BitVector.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/Sequence.h"
#include "llvm/ADT/StringMap.h"

namespace Carbon {

// Returns a name for the library `library_id` in the package of `file` that is
// the same in all files.
static auto GetLibraryKey(const SemIR::File& file,
                          SemIR::LibraryNameId library_id) -> std::string {
  std::string key;
  if (auto package_id = file.package_id(); package_id.has_value()) {
    auto identifier_id = package_id.AsIdentifierId();
    key = identifier_id.has_value() ? file.identifiers().Get(identifier_id)
                                    : package_id.AsSpecialName();
  }
  if (library_id != SemIR::LibraryNameId::Default) {
    key += "//";
    key +=
        file.string_literal_values().Get(library_id.AsStringLiteralValueId());
  }
  return key;
}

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

  llvm::StringMap<int> api_files;
  for (auto [i, file] : llvm::enumerate(files)) {
    if (libraries[i] == static_cast<int>(i) && file->library_id().has_value()) {
      api_files.insert({GetLibraryKey(*file, file->library_id()), i});
    }
  }

  // For each library, those with functions that one of its files can call.
  llvm::SmallVector<llvm::BitVector> uses(size, llvm::BitVector(size));
  for (auto [i, file] : llvm::enumerate(files)) {
    for (const auto& import_ir : file->import_irs().values()) {
      if (auto it = indices.find(import_ir.sem_ir); it != indices.end()) {
        uses[libraries[i]].set(libraries[it->second]);
      }
    }
    // `extern library "owner" fn F();` declares a function of a library that
    // isn't imported here. An imported declaration is a use where it is
    // written.
    for (const auto& function : file->functions().values()) {
      if (function.extern_library_id.has_value() &&
          !file->insts()
               .GetImportSource(function.first_decl_id())
               .has_value()) {
        if (auto it = api_files.find(
                GetLibraryKey(*file, function.extern_library_id));
            it != api_files.end()) {
          uses[libraries[i]].set(it->second);
        }
      }
    }
  }
  llvm::SmallVector<llvm::BitVector> needs;
  for (int library : llvm::seq(size)) {
    needs.push_back(GetReachable(uses, library));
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
