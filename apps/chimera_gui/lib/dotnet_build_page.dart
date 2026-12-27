import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'dotnet_runtime.dart';
import 'look.dart';
import 'result_panel.dart';
import 'tool_page.dart';

typedef DotnetBuilder = Future<ChimeraResult<DotnetBuildOutput>> Function(
  DotnetBuildRequest request, {
  OperationCancellation? cancellation,
  void Function(String)? onDiagnostic,
});

class DotnetBuildPage extends StatefulWidget {
  const DotnetBuildPage({
    super.key,
    required this.catalog,
    required this.localeTag,
    this.builder,
    this.supported,
  });
  final MessageCatalog catalog;
  final String localeTag;
  final DotnetBuilder? builder;
  final bool? supported;
  @override
  State<DotnetBuildPage> createState() => _DotnetBuildPageState();
}

/// The status while a build runs.
const _running = 'dotnet.running';

/// The status of a build that succeeded.
const _succeeded = 'dotnet.succeeded';

/// The message keys of a build the user cancelled. The service reports a
/// cancel as a failure, but the user asked for it: its status stays a plain
/// line, not a failure's (ruling C39).
const _cancelKeys = {'error.dotnet.cancelled'};

/// The statuses drawn as a plain line: the run's progress, its success and
/// a cancel, each named once above and set from that name. Any other
/// status is a failure's message key, drawn as a failure.
const _plainKeys = {_running, _succeeded, ..._cancelKeys};

class _DotnetBuildPageState extends State<DotnetBuildPage> {
  final _source = TextEditingController(text: './src');
  final _solution = TextEditingController();
  String? _configuration;
  bool _noRestore = false;
  OperationCancellation? _cancellation;
  String _diagnostics = '';
  String? _status;
  String text(String key) => widget.catalog.lookup(widget.localeTag, key);
  @override
  void dispose() {
    _cancellation?.cancel();
    _source.dispose();
    _solution.dispose();
    super.dispose();
  }

  Future<void> _build() async {
    final token = OperationCancellation();
    setState(() {
      _cancellation = token;
      _diagnostics = '';
      _status = _running;
    });
    final result = await (widget.builder ?? createDotnetBuildService().build)(
      DotnetBuildRequest(
        sourceDirectory: _source.text,
        solution: _solution.text.trim().isEmpty ? null : _solution.text.trim(),
        configuration: _configuration,
        noRestore: _noRestore,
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
    if (!mounted) return;
    setState(() {
      _cancellation = null;
      _status = result is ChimeraSuccess<DotnetBuildOutput>
          ? _succeeded
          : (result as ChimeraFailure<DotnetBuildOutput>).messageKey;
      if (result is ChimeraFailure<DotnetBuildOutput>) {
        final exitCode = result.details['exitCode'];
        if (exitCode is int) {
          _diagnostics +=
              '\n${text('dotnet.exitStatus').replaceAll('{code}', '$exitCode')}\n';
        }
        final choices = result.details['choices'];
        if (choices is List && choices.isNotEmpty) {
          _diagnostics += choices.join('\n');
        }
      }
    });
  }

  /// The choices of the `dotnet-configuration` dropdown,
  /// for its menu and its chosen value.
  List<DropdownMenuItem<String>> get _dotnetConfigurationItems => [
    DropdownMenuItem(value: 'both', child: Text(text('dotnet.both'))),
    const DropdownMenuItem(value: 'Debug', child: Text('Debug')),
    const DropdownMenuItem(value: 'Release', child: Text('Release')),
  ];

  @override
  Widget build(BuildContext context) {
    final supported = widget.supported ?? dotnetBuildSupported;
    final running = _cancellation != null;
    final diagnostics = SelectionArea(
      child: Text(
        _diagnostics,
        key: const Key('dotnet-diagnostics'),
        style: monoOf(context),
      ),
    );
    return ToolPage(
      title: text('dotnet.title'),
      maxWidth: BifrostSizes.readingMax,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!supported) ...[
            MutedLine(child: Text(text('error.dotnet.unsupported'))),
            const SizedBox(height: BifrostSpace.s16),
          ],
          TextField(
            key: const Key('dotnet-source'),
            controller: _source,
            enabled: supported && !running,
            decoration: InputDecoration(labelText: text('dotnet.source')),
          ),
          const SizedBox(height: BifrostSpace.s16),
          TextField(
            key: const Key('dotnet-solution'),
            controller: _solution,
            enabled: supported && !running,
            decoration: InputDecoration(labelText: text('dotnet.solution')),
          ),
          const SizedBox(height: BifrostSpace.s16),
          DropdownButtonFormField<String>(
            key: const Key('dotnet-configuration'),
            initialValue: 'both',
            isExpanded: true,
            decoration: InputDecoration(
              labelText: text('dotnet.configuration'),
            ),
            items: _dotnetConfigurationItems,
            selectedItemBuilder: oneLineSelection(_dotnetConfigurationItems),
            onChanged: !supported || running
                ? null
                : (value) {
                    _configuration = value == 'both' ? null : value;
                  },
          ),
          const SizedBox(height: BifrostSpace.s8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(text('dotnet.noRestore')),
            value: _noRestore,
            onChanged: !supported || running
                ? null
                : (value) {
                    setState(() {
                      _noRestore = value!;
                    });
                  },
          ),
          const SizedBox(height: BifrostSpace.s16),
          ElevatedButton(
            key: const Key('dotnet-build'),
            style: primaryActionStyle(context),
            onPressed: !supported || running ? null : _build,
            child: Text(text('dotnet.build')),
          ),
          if (running) ...[
            const SizedBox(height: BifrostSpace.s8),
            OutlinedButton(
              key: const Key('dotnet-cancel'),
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
                child: Text(text(status), key: const Key('dotnet-status')),
              ),
            ),
          ],
          // The run's console output: in a panel once there is some, and
          // in the same selection area as before.
          if (_diagnostics.isEmpty)
            diagnostics
          else ...[
            const SizedBox(height: BifrostSpace.s16),
            ResultPanel(child: diagnostics),
          ],
        ],
      ),
    );
  }
}
