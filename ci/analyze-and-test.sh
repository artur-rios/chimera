#!/usr/bin/env bash
# The analyze-and-test check (GitHub: ci.yml's "Analyze and test"): formatting, analysis, the dependency
# boundaries, the Dart and contract tests, and the Dart coverage report. The test logs and the coverage
# are the check's archive (yggdrasil.yml), as they were the workflow's test-and-coverage-evidence.
#
# The suites use what the GitHub runner had installed: the .NET 10 SDK (the scaffold tests evaluate and build
# real projects), Node (a compiled-JavaScript boundary test) and Python with PyYAML (the Yggdrasil contract test).
# The image is the .NET SDK's; the others are fetched, checksum-pinned, by the scripts sourced below.
#
# The package and CLI suites below include every test file the build-contract, cleanup-contract,
# evaluate-projects, generated-library, minimal-library and version-contract checks run. ReportGenerator is
# installed as build-contract installs it, so its real-coverage integration test runs here instead of skipping,
# and the generated NuGet library is restored, built, tested and packed as generated-library does: with that,
# those six checks only repeat this one.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# shellcheck source=ci/python.sh
source ci/python.sh
ensure_python3
# shellcheck source=ci/pyyaml.sh
source ci/pyyaml.sh
ensure_pyyaml
# shellcheck source=ci/node.sh
source ci/node.sh
ensure_node
# shellcheck source=ci/flutter-env.sh
source ci/flutter-env.sh

# dart test runs half the host's processors at once by default; the check's own share when the agent sets one.
concurrency=()
if [ -n "${YGG_CPUS:-}" ]; then
  concurrency=(--concurrency="$YGG_CPUS")
fi

flutter pub get
dart format --output=none --set-exit-if-changed apps packages test tests tool
dart analyze --fatal-infos
dart run tool/check_boundaries.dart

mkdir -p evidence
# The unit evidence is the repository's own tests, then the package and CLI suites, which run once, with coverage:
# melos's test:unit ran them here a second time, without it. (chimera_gui is Flutter's: accessibility-performance.)
dart test "${concurrency[@]}" test 2>&1 | tee evidence/unit-tests.txt
dart run melos run test:deployment 2>&1 | tee evidence/deployment-tests.txt

# ReportGenerator on PATH, as build-contract installs it: without it the package suites' real-coverage test
# (dotnet_test_integration_test.dart) skips.
# renovate: datasource=nuget depName=dotnet-reportgenerator-globaltool
REPORTGENERATOR_VERSION=5.6.1
if [ ! -x .dotnet-test-tools/reportgenerator ]; then
  dotnet tool install dotnet-reportgenerator-globaltool --version "$REPORTGENERATOR_VERSION" \
    --tool-path .dotnet-test-tools
fi
export PATH="$PWD/.dotnet-test-tools:$PATH"

# --concurrency=2 is what dart test chose on the GitHub runner (half of its 4 vCPUs). On a larger agent the default
# runs so many suites at once that gathering their coverage overloads the VM service: on a 32-core machine the step
# lost its service connection once and stalled for over 30 minutes the next time, and took 197 s at 2.
dart test --concurrency=2 --coverage=coverage/dart \
  packages/chimera_core/test \
  packages/chimera_l10n/test \
  packages/chimera_platform/test \
  packages/chimera_utilities/test \
  apps/chimera_cli/test 2>&1 | tee -a evidence/unit-tests.txt
dart run coverage:format_coverage \
  --packages=.dart_tool/package_config.json \
  --report-on=packages \
  --in=coverage/dart \
  --lcov \
  --out=coverage/dart/lcov.info

# The generated NuGet library, built with the real SDK (generated-library's last step).
dart run tool/verify_dotnet_library.dart
