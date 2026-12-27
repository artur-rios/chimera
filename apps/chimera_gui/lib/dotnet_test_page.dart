import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'dotnet_runtime.dart';
import 'look.dart';
import 'result_panel.dart';
import 'tool_page.dart';

typedef DotnetTester = Future<ChimeraResult<DotnetTestOutput>> Function(
  DotnetTestRequest request, {
  OperationCancellation? cancellation,
  void Function(String)? onDiagnostic,
});

class DotnetTestPage extends StatefulWidget {
  const DotnetTestPage({
    super.key,
    required this.catalog,
    required this.localeTag,
    this.tester,
    this.supported,
  });
  final MessageCatalog catalog;
  final String localeTag;
  final DotnetTester? tester;
  final bool? supported;
  @override
  State<DotnetTestPage> createState() => _DotnetTestPageState();
}

/// The status while the tests run.
const _testing = 'dotnet.testing';

/// The status of a run that found no tests.
const _noTests = 'dotnet.noTests';

/// The status of a run whose tests passed.
const _testSucceeded = 'dotnet.testSucceeded';

/// The message keys of a test run the user cancelled. The service reports a
/// cancel as a failure, but the user asked for it: its status stays a plain
/// line, not a failure's (ruling C39).
const _cancelKeys = {'error.dotnet.testCancelled'};

/// The statuses drawn as a plain line: the run's progress, its two
/// successes and a cancel, each named once above and set from that name.
/// Any other status is a failure's message key, drawn as a failure.
const _plainKeys = {_testing, _noTests, _testSucceeded, ..._cancelKeys};

class _DotnetTestPageState extends State<DotnetTestPage> {
  final _base = TextEditingController();
  OperationCancellation? _cancellation;
  String _diagnostics = '';
  String? _status;
  String? _paths;
  String text(String key) => widget.catalog.lookup(widget.localeTag, key);
  @override
  void dispose() {
    _cancellation?.cancel();
    _base.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final token = OperationCancellation();
    setState(() {
      _cancellation = token;
      _diagnostics = '';
      _paths = null;
      _status = _testing;
    });
    final result = await (widget.tester ?? createDotnetTestService().test)(
      DotnetTestRequest(
        baseDirectory: _base.text.trim().isEmpty ? null : _base.text,
      ),
      cancellation: token,
      onDiagnostic: (line) {
        if (mounted) {
          setState(() {
            _diagnostics += line;
          });
        }
      },
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _cancellation = null;
      if (result is ChimeraSuccess<DotnetTestOutput>) {
        _status = result.value.noTests ? _noTests : _testSucceeded;
        _paths =
            '${result.value.resultsDirectory}\n${result.value.reportDirectory}';
      } else {
        final failure = result as ChimeraFailure<DotnetTestOutput>;
        _status = failure.messageKey;
        final code = failure.details['exitCode'];
        if (code is int) {
          _diagnostics +=
              '\n${text('dotnet.exitStatus').replaceAll('{code}', '$code')}\n';
        }
        final results = failure.details['resultsDirectory'];
        final report = failure.details['reportDirectory'];
        if (results is String && report is String) {
          _paths = '$results\n$report';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final supported = widget.supported ?? dotnetBuildSupported;
    final running = _cancellation != null;
    final diagnostics = SelectionArea(
      child: Text(
        _diagnostics,
        key: const Key('dotnet-test-diagnostics'),
        style: monoOf(context),
      ),
    );
    return ToolPage(
      title: text('dotnet.testTitle'),
      maxWidth: BifrostSizes.readingMax,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(text('dotnet.testDescription')),
          const SizedBox(height: BifrostSpace.s16),
          if (!supported) ...[
            MutedLine(child: Text(text('error.dotnet.testUnsupported'))),
            const SizedBox(height: BifrostSpace.s16),
          ],
          TextField(
            key: const Key('dotnet-test-base'),
            controller: _base,
            enabled: supported && !running,
            decoration: InputDecoration(labelText: text('dotnet.testBase')),
          ),
          const SizedBox(height: BifrostSpace.s16),
          ElevatedButton(
            key: const Key('dotnet-test'),
            style: primaryActionStyle(context),
            onPressed: !supported || running ? null : _test,
            child: Text(text('dotnet.testAction')),
          ),
          if (running) ...[
            const SizedBox(height: BifrostSpace.s8),
            OutlinedButton(
              key: const Key('dotnet-test-cancel'),
              onPressed: _cancellation!.cancel,
              child: Text(text('dotnet.cancel')),
            ),
          ],
          if (_status case final status?) ...[
            const SizedBox(height: BifrostSpace.s8),
            // One line whatever the status, so that its live region keeps
            // its node when a run ends in a failure (ruling C40).
            StatusLine(
              kind: _plainKeys.contains(status)
                  ? StatusKind.plain
                  : StatusKind.failure,
              child: Semantics(
                liveRegion: true,
                child: Text(text(status), key: const Key('dotnet-test-status')),
              ),
            ),
          ],
          // The report's paths and the run's console output: in one panel
          // once there is either, each in the same selection area as before.
          if (_paths == null && _diagnostics.isEmpty)
            diagnostics
          else ...[
            const SizedBox(height: BifrostSpace.s16),
            ResultPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_paths case final paths?) ...[
                    SelectionArea(
                      child: Text(
                        paths,
                        key: const Key('dotnet-test-paths'),
                        style: monoOf(context),
                      ),
                    ),
                    if (_diagnostics.isNotEmpty)
                      const SizedBox(height: BifrostSpace.s8),
                  ],
                  diagnostics,
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
