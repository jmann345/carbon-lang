// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include "toolchain/driver/carbon_runtimes.h"

#include <gmock/gmock.h>
#include <gtest/gtest.h>

#include <filesystem>
#include <memory>
#include <string>
#include <string_view>
#include <utility>

#include "common/check.h"
#include "common/error.h"
#include "common/filesystem.h"
#include "common/ostream.h"
#include "common/raw_string_ostream.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/Object/Archive.h"
#include "llvm/Support/Error.h"
#include "llvm/Support/FormatVariadic.h"
#include "llvm/Support/MemoryBuffer.h"
#include "llvm/Support/ThreadPool.h"
#include "llvm/Support/Threading.h"
#include "llvm/Support/VirtualFileSystem.h"
#include "llvm/TargetParser/Host.h"
#include "llvm/TargetParser/Triple.h"
#include "testing/base/capture_std_streams.h"
#include "testing/base/global_exe_path.h"
#include "toolchain/base/install_paths.h"
#include "toolchain/base/llvm_tools.h"
#include "toolchain/diagnostics/consumer.h"
#include "toolchain/driver/codegen_options.h"
#include "toolchain/driver/driver_env.h"
#include "toolchain/driver/llvm_runner.h"
#include "toolchain/driver/runtimes_cache.h"
#include "tools/cpp/runfiles/runfiles.h"

namespace Carbon {
namespace {

using ::bazel::tools::cpp::runfiles::Runfiles;
using ::testing::Contains;
using ::testing::Each;
using ::testing::Eq;
using ::testing::HasSubstr;

// NOLINTNEXTLINE(modernize-use-trailing-return-type): Macro based function.
MATCHER(IsBasename, "") {
  std::filesystem::path path = arg;
  return path == path.filename();
}

class CarbonRuntimesTest : public ::testing::Test {
 public:
  CarbonRuntimesTest() {
    std::string error;
    test_runfiles_.reset(Runfiles::Create(exe_path_, &error));
    CARBON_CHECK(test_runfiles_ != nullptr, "{0}", error);
    codegen_options_.target = target_;
    driver_env_.thread_pool = &threads_;
  }

  auto NmListDefinedSymbols(const std::filesystem::path& archive)
      -> std::string {
    LLVMRunner llvm_runner(&install_paths_, &err_stream_);
    std::string out;
    std::string err;
    bool result = Testing::CallWithCapturedOutput(out, err, [&] {
      return llvm_runner.Run(
          LLVMTool::Nm, {"--format=just-symbols", "--defined-only", "--quiet",
                         archive.native()});
    });
    CARBON_CHECK(result, "Unable to run `llvm-nm`:\n{0}", err);
    return "\n" + out;
  }

  auto ExpectSymbol(llvm::StringRef nm_list, llvm::StringRef symbol) -> void {
    std::string symbol_substr = llvm::formatv(
        target_triple_.isMacOSX() ? "\n_{0}\n" : "\n{0}\n", symbol);
    EXPECT_THAT(nm_list, HasSubstr(symbol_substr));
  }

  auto ListArchiveMemberNames(const std::filesystem::path& archive_path)
      -> llvm::SmallVector<std::string> {
    llvm::SmallVector<std::string> result;
    auto archive_buffer_result =
        llvm::MemoryBuffer::getFile(archive_path.native());
    CARBON_CHECK(!archive_buffer_result.getError(), "Unable to open {0}: {1}",
                 archive_path, archive_buffer_result.getError().message());
    auto archive = llvm::cantFail(llvm::object::Archive::create(
        archive_buffer_result.get()->getMemBufferRef()));

    llvm::Error error = llvm::Error::success();
    for (const auto& child : archive->children(error)) {
      result.push_back(llvm::cantFail(child.getName()).str());
    }
    CARBON_CHECK(!error, "Error reading members of archive {0}: {1}",
                 archive_path, error);
    return result;
  }

  auto TestCoreArchive(const std::filesystem::path& archive_path) -> void {
    ASSERT_TRUE(std::filesystem::is_regular_file(archive_path));

    auto members = ListArchiveMemberNames(archive_path);
    EXPECT_THAT(members, Each(IsBasename()));
    EXPECT_THAT(members, Contains("prelude.o"));
    EXPECT_THAT(members, Contains("io.o"));
    EXPECT_THAT(members, Contains("io.impl.o"));

    std::string symbols = NmListDefinedSymbols(archive_path);
    // Prelude function symbol.
    ExpectSymbol(symbols, "_CRange.Core");
    // Core library impl function symbols (core/io.impl.carbon).
    ExpectSymbol(symbols, "_CEOF.Core");
    ExpectSymbol(symbols, "_CPrintStr.Core");
  }

  std::string exe_path_ = Testing::GetExePath().str();
  std::unique_ptr<Runfiles> test_runfiles_;
  InstallPaths install_paths_ = InstallPaths::MakeForBazelRunfiles(exe_path_);
  std::string target_ = llvm::sys::getDefaultTargetTriple();
  llvm::Triple target_triple_{target_};
  CodegenOptions codegen_options_;

  RawStringOstream out_stream_;
  RawStringOstream err_stream_;
  Diagnostics::StreamConsumer consumer_{&err_stream_};
  llvm::DefaultThreadPool threads_{llvm::optimal_concurrency()};
  DriverEnv driver_env_{llvm::vfs::getRealFileSystem(),
                        &install_paths_,
                        /*input_stream=*/nullptr,
                        &out_stream_,
                        &err_stream_,
                        /*fuzzing=*/false,
                        /*enable_leaking=*/false,
                        &consumer_};

  Filesystem::RemovingDir tmp_cache_dir_ = *Filesystem::MakeTmpDir();
  Runtimes::Cache runtimes_cache_ =
      *Runtimes::Cache::MakeCustom(install_paths_, tmp_cache_dir_.path());
  Runtimes runtimes_ = *runtimes_cache_.Lookup({.target = target_});
};

TEST_F(CarbonRuntimesTest, BuildAndCacheCoreArchive) {
  CarbonCoreBuilder core_builder(&driver_env_, &runtimes_, &codegen_options_);
  auto build_result = std::move(core_builder).Build();
  ASSERT_TRUE(build_result.ok()) << build_result.error();

  // Staging object directory should be cleaned up prior to commit.
  EXPECT_FALSE(std::filesystem::exists(*build_result / "objs"));

  TestCoreArchive(*build_result /
                  std::string_view(CarbonCoreBuilder::ArchiveRelativePath));

  // A second build against the same runtimes entry should reuse the cache.
  CarbonCoreBuilder cached_builder(&driver_env_, &runtimes_, &codegen_options_);
  auto cached_result = std::move(cached_builder).Build();
  ASSERT_TRUE(cached_result.ok()) << cached_result.error();
  EXPECT_THAT(*cached_result, Eq(*build_result));
}

TEST_F(CarbonRuntimesTest, PrebuiltCoreArchive) {
  std::filesystem::path prebuilt_runtimes_path = test_runfiles_->Rlocation(
      "carbon/toolchain/install/carbon_stage1_runtimes_build");
  TestCoreArchive(prebuilt_runtimes_path / "core" /
                  std::string_view(CarbonCoreBuilder::ArchiveRelativePath));
}

}  // namespace
}  // namespace Carbon
