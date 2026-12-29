import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'dotnet_clean_runtime.dart';
import 'look.dart';
import 'result_panel.dart';
import 'tool_page.dart';

final class DotnetCleanPage extends StatefulWidget {
  const DotnetCleanPage({
    required this.catalog,
    required this.localeTag,
    this.service,
    this.supported = true,
    super.key,
  });
  final MessageCatalog catalog;
  final String localeTag;
  final DotnetCleanService? service;
  final bool supported;
  @override
  State<DotnetCleanPage> createState() => _DotnetCleanPageState();
}

final class _DotnetCleanPageState extends State<DotnetCleanPage> {
  final _root = TextEditingController();
  late final DotnetCleanService? _service = widget.supported
      ? widget.service ?? createDotnetCleaner()
      : null;
  DotnetCleanPreview? _preview;
  String? _status;
  bool _busy = false;
  String _message(String key) =>
      widget.catalog.lookup(widget.localeTag, 'dotnetClean.$key');
  @override
  void dispose() {
    _root.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final service = _service;
    if (service == null) return;
    setState(() {
      _busy = true;
      _status = null;
      _preview = null;
    });
    final result = await service.preview(
      root: _root.text.isEmpty ? null : _root.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result case ChimeraSuccess<DotnetCleanPreview>(:final value)) {
        _preview = value;
        if (value.paths.isEmpty) {
          _status = _message('removed').replaceAll('{count}', '0');
        }
      } else {
        _status = widget.catalog.lookup(
          widget.localeTag,
          (result as ChimeraFailure<DotnetCleanPreview>).messageKey,
        );
      }
    });
  }

  Future<void> _confirm() async {
    final preview = _preview;
    final service = _service;
    if (preview == null || service == null || _busy) return;
    // Bifrost's confirmation: a centred dialog from a medium window up, a
    // bottom sheet in a compact one, its body scrolling between the title
    // and the actions. Below 600 px it is a sheet, which the platform
    // announces as "Dialog".
    final approved = await showBifrostDialog<bool>(
      context: context,
      size: BifrostDialogSize.confirmation,
      title: _message('confirm'),
      // The paths in the mono, as the preview panel shows them.
      content: (context) => SelectableText(
        '${_message('scope')}: ${preview.root}\n${preview.paths.join('\n')}',
        style: monoOf(context),
      ),
      actions: (context) => [
        TextButton(
          key: const Key('dotnet-clean-cancel'),
          onPressed: () => Navigator.pop(context, false),
          child: Text(_message('cancel')),
        ),
        FilledButton(
          key: const Key('dotnet-clean-confirm'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(_message('confirm')),
        ),
      ],
    );
    if (approved != true || !mounted || !identical(preview, _preview)) return;
    setState(() {
      _busy = true;
      _preview = null;
    });
    final result = await service.clean(preview, confirmed: true);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result case ChimeraSuccess<DotnetCleanReport>(:final value)) {
        _status = _message('removed')
            .replaceAll('{count}', '${value.removed.length}');
        for (final path in value.retained.keys) {
          _status = '$_status\n${_message('retained')}: $path';
        }
      } else {
        _status = widget.catalog.lookup(
          widget.localeTag,
          (result as ChimeraFailure<DotnetCleanReport>).messageKey,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Whether the follow-up (delete) shows: one primary action per view, so
    // the first turns tonal once it does.
    final deletable = _preview?.paths.isNotEmpty ?? false;

    return ToolPage(
      title: _message('title'),
      maxWidth: 800,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_service == null)
            MutedLine(child: Text(_message('unsupported')))
          else ...[
            TextField(
              key: const Key('dotnet-clean-root'),
              controller: _root,
              enabled: !_busy,
              decoration: InputDecoration(labelText: _message('root')),
              onChanged: (_) => setState(() {
                _preview = null;
                _status = null;
              }),
            ),
            const SizedBox(height: BifrostSpace.s16),
            FilledButton(
              key: const Key('dotnet-clean-preview'),
              // One primary action per view: the primary while it is
              // the only action, the theme's tonal one once delete shows.
              style: deletable ? tonalActionStyle(context) : null,
              onPressed: _busy ? null : _scan,
              child: Text(_message('preview')),
            ),
            if (_preview case final preview?) ...[
              const SizedBox(height: BifrostSpace.s16),
              ResultPanel(
                child: SelectableText(
                  '${_message('scope')}: ${preview.root}\n${preview.paths.join('\n')}',
                  style: monoOf(context),
                ),
              ),
              if (deletable) ...[
                const SizedBox(height: BifrostSpace.s8),
                FilledButton(
                  key: const Key('dotnet-clean-delete'),
                  onPressed: _busy ? null : _confirm,
                  child: Text(_message('confirm')),
                ),
              ],
            ],
            if (_busy) ...[
              const SizedBox(height: BifrostSpace.s8),
              const LinearProgressIndicator(),
            ],
            if (_status != null) ...[
              const SizedBox(height: BifrostSpace.s8),
              Semantics(
                liveRegion: true,
                child: SelectionArea(child: Text(_status!)),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
