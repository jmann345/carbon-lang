// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_
#define CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_

#include "llvm/ADT/StringRef.h"
#include "toolchain/base/value_store.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::SemIR {

class File;

// Vtable-specific fields.
struct VtableFields {
  // The class this is the vtable for.
  ClassId class_id;

  // A block containing all the virtual functions in this class and
  // non-overriden functions in base classes, forming the complete vtable for
  // the class. Each has the index of its entry in the vtable, which has the
  // layout of C++ in both cases of `carbon_native_vtable`.
  //
  // The other entries are InstId::None. That is the one before each function of
  // a class with a Carbon root, through which C++ calls it, and in a vtable
  // that Clang defines also those for the destructor and unused ones.
  //
  // In a file that imports the vtable, the entries of this block and of
  // `carbon_introducers_id` can be import references that aren't loaded. Check
  // reads them after `LoadClassVtable`, and lowering in the file that defines
  // the class.
  InstBlockId virtual_functions_id;

  // Optional parallel block for overridden virtuals on native tables.
  // Each occupied entry is the original slot signature in this class's
  // specific. Slots still using their own declaration contain InstId::None.
  InstBlockId carbon_introducers_id = InstBlockId::None;

  // Specifies that Carbon defines this vtable, because the class and all of its
  // base classes are Carbon classes. Otherwise, Clang defines it.
  bool carbon_native_vtable = true;

  // Returns the original declaration of the function whose implementation has
  // the given index.
  auto GetIntroducerId(const File& sem_ir, size_t index) const -> InstId;
};

// The ends of the names of the two entries for a virtual function that a class
// with a Carbon root introduces. The names start with that of the function.
inline constexpr llvm::StringLiteral CppVtableEntrySuffix = ":cpp_entry";
inline constexpr llvm::StringLiteral CarbonVtableEntrySuffix = ":carbon_entry";

struct Vtable : public VtableFields, public Printable<Vtable> {
  auto Print(llvm::raw_ostream& out) const -> void {
    out << "{class: " << class_id << ", {";
    virtual_functions_id.Print(out);
    out << "}}";
  }
};

using VtableStore = ValueStore<VtableId, Vtable, Tag<CheckIRId>>;

}  // namespace Carbon::SemIR

namespace Carbon {
extern template class ValueStore<SemIR::VtableId, SemIR::Vtable,
                                 Tag<SemIR::CheckIRId>>;
}  // namespace Carbon

#endif  // CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_
