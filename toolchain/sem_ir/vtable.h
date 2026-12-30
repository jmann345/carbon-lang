// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_
#define CARBON_TOOLCHAIN_SEM_IR_VTABLE_H_

#include "toolchain/base/value_store.h"
#include "toolchain/sem_ir/ids.h"

namespace Carbon::SemIR {

// Vtable-specific fields.
struct VtableFields {
  // The class this is the vtable for.
  ClassId class_id;

  // One instruction per physical slot. A Carbon virtual with a result
  // bridge has a visible C++ slot followed by a Carbon slot. The current
  // implementation occupies one of them. The other, like destructor slots,
  // contains InstId::None.
  //
  // In a file that imports the vtable, the entries of this block and of
  // `carbon_introducers_id` can be import references that aren't loaded. Check
  // reads them after `LoadClassVtable`, and lowering in the file that defines
  // the class.
  InstBlockId virtual_functions_id;

  // Original signatures in this class's specific. A native slot records its
  // introducer when overridden. A pair in a C++ table always records the
  // introducer on the Carbon slot, even when the visible slot is active.
  InstBlockId carbon_introducers_id = InstBlockId::None;

  // Specifies that this vtable uses Carbon's native vtable layout, rather than
  // an Itanium-compatible vtable layout for C++ interop.
  // TODO: This might change to an enum representing more diverse vtable layouts
  // (eg: Carbon type with a C++ vtable distinct from a C++ type with a C++
  // vtable, maybe other language interop, etc)
  bool carbon_native_vtable = true;
};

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
