import 'dart:convert';
import 'dart:ui' show SemanticsRole;

import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'empty_file_save.dart';
import 'look.dart';
import 'result_panel.dart';
import 'tool_page.dart';

typedef HtmlDecodeOperationService =
    OperationService<HtmlDecodeOperationRequest, HtmlDecodeOutput>;
typedef HtmlDecodeFilePicker = Future<List<int>?> Function();
typedef HtmlDecodeClipboardReader = Future<String?> Function();
typedef HtmlDecodeClipboardWriter = Future<void> Function(String value);
typedef HtmlDecodeFileSaver = Future<bool> Function(
  String fileName,
  Uint8List bytes,
  String mimeType,
);
typedef HtmlDecodeOutputEncoder = Uint8List Function(String value);

Future<List<int>?> pickHtmlDecodeFile() async {
  final file = await FilePicker.pickFile();
  return await file?.readAsBytes();
}

Future<String?> readHtmlDecodeClipboard() async =>
    (await Clipboard.getData(Clipboard.kTextPlain))?.text;

Future<void> writeHtmlDecodeClipboard(String value) =>
    Clipboard.setData(ClipboardData(text: value));

Uint8List encodeHtmlDecodeOutput(String value) => utf8.encode(value);

Future<bool> saveHtmlDecodeFile(
  String name,
  Uint8List bytes,
  String mimeType,
) async {
  final emptyWebSave = await trySaveEmptyFile(name, bytes, mimeType);
  if (emptyWebSave != null) return emptyWebSave;
  final result = await FilePicker.saveFile(
    fileName: name,
    bytes: bytes,
    mimeType: mimeType,
  );
  return kIsWeb || result != null;
}

final class HtmlDecodePage extends StatefulWidget {
  const HtmlDecodePage({
    required this.catalog,
    required this.localeTag,
    required this.service,
    required this.filePicker,
    required this.clipboardReader,
    required this.clipboardWriter,
    required this.fileSaver,
    required this.outputEncoder,
    super.key,
  });

  final MessageCatalog catalog;
  final String localeTag;
  final HtmlDecodeOperationService service;
  final HtmlDecodeFilePicker filePicker;
  final HtmlDecodeClipboardReader clipboardReader;
  final HtmlDecodeClipboardWriter clipboardWriter;
  final HtmlDecodeFileSaver fileSaver;
  final HtmlDecodeOutputEncoder outputEncoder;

  @override
  State<HtmlDecodePage> createState() => _HtmlDecodePageState();
}

final class _HtmlDecodePageState extends State<HtmlDecodePage> {
  final _inputController = TextEditingController();
  final _inputFocus = FocusNode(debugLabel: 'HTML decoding input');
  final _resultFocus = FocusNode(debugLabel: 'HTML decoding result');
  List<int>? _fileBytes;
  HtmlDecodeOutput? _output;
  String? _error;
  String? _notice;
  int _editorGeneration = 0;
  int _generation = 0;
  bool _busy = false;

  String _label(String key) =>
      widget.catalog.lookup(widget.localeTag, 'htmlDecode.$key');

  void _clearSource() {
    _fileBytes = null;
    _inputController.clear();
    _editorGeneration++;
  }

  void _clearResult() {
    _generation++;
    _output = null;
    _error = null;
    _notice = null;
  }

  bool _current(int generation) => mounted && generation == _generation;

  int _begin({bool preserveResult = false}) {
    setState(() {
      if (preserveResult) {
        _generation++;
        _error = null;
        _notice = null;
      } else {
        _clearResult();
      }
      _busy = true;
    });
    return _generation;
  }

  void _fail(int generation, String key) {
    if (!_current(generation)) return;
    setState(() {
      _clearResult();
      _clearSource();
      _busy = false;
      _error = widget.catalog.lookup(widget.localeTag, 'error.htmlDecode.$key');
    });
  }

  @override
  void dispose() {
    _generation++;
    _clearSource();
    _output = null;
    _inputController.dispose();
    _inputFocus.dispose();
    _resultFocus.dispose();
    super.dispose();
  }

  Future<void> _decode() async {
    if (_busy) return;
    final generation = _begin();
    try {
      final bytes = _fileBytes;
      final request = bytes == null
          ? HtmlDecodeOperationRequest.text(_inputController.text)
          : HtmlDecodeOperationRequest.utf8Bytes(bytes);
      _fileBytes = null;
      final result = await widget.service.execute(request);
      if (!_current(generation)) return;
      result.fold(
        onSuccess: (output) {
          setState(() {
            _clearSource();
            _output = output;
            _busy = false;
          });
          _resultFocus.requestFocus();
        },
        onFailure: (failure) => _fail(generation, switch (failure.kind) {
          FailureKind.resource => 'resource',
          FailureKind.validation || FailureKind.range => 'validation',
          _ => 'interactiveInputAccess',
        }),
      );
    } on OutOfMemoryError {
      _fail(generation, 'resource');
    } on Object {
      _fail(generation, 'interactiveInputAccess');
    }
  }

  Future<void> _loadFile() async {
    if (_busy) return;
    final generation = _begin(preserveResult: true);
    try {
      final bytes = await widget.filePicker();
      if (!_current(generation)) return;
      setState(() {
        if (bytes != null) {
          _clearResult();
          _clearSource();
          _fileBytes = bytes;
        }
        _busy = false;
      });
    } on OutOfMemoryError {
      _fail(generation, 'resource');
    } on Object {
      _fail(generation, 'fileAccess');
    }
  }

  Future<void> _paste() async {
    if (_busy) return;
    final generation = _begin(preserveResult: true);
    try {
      final text = await widget.clipboardReader();
      if (!_current(generation)) return;
      if (text != null && !_isScalarText(text)) {
        _fail(generation, 'validation');
        return;
      }
      setState(() {
        if (text != null) {
          _clearResult();
          _clearSource();
          _inputController.text = text;
        }
        _busy = false;
      });
    } on OutOfMemoryError {
      _fail(generation, 'resource');
    } on Object {
      _fail(generation, 'clipboardRead');
    }
  }

  Future<void> _copy() async {
    final output = _output;
    if (_busy || output == null) return;
    final generation = _begin(preserveResult: true);
    try {
      await widget.clipboardWriter(output.decoded);
      if (!_current(generation)) return;
      setState(() {
        _busy = false;
        _notice = _label('copiedResult');
      });
    } on OutOfMemoryError {
      _fail(generation, 'resource');
    } on Object {
      _fail(generation, 'clipboardWrite');
    }
  }

  Future<void> _save() async {
    final output = _output;
    if (_busy || output == null) return;
    final generation = _begin(preserveResult: true);
    try {
      final saved = await widget.fileSaver(
        'chimera-html-decoded.txt',
        widget.outputEncoder(output.decoded),
        'text/plain; charset=utf-8',
      );
      if (!_current(generation)) return;
      setState(() {
        _busy = false;
        if (saved) _notice = _label('fileSaved');
      });
    } on OutOfMemoryError {
      _fail(generation, 'resource');
    } on Object {
      _fail(generation, 'outputAccess');
    }
  }

  void _textChanged(String _) => setState(() {
    _fileBytes = null;
    _busy = false;
    _clearResult();
  });

  bool _isScalarText(String text) {
    for (var index = 0; index < text.length; index++) {
      final unit = text.codeUnitAt(index);
      if (unit >= 0xd800 && unit <= 0xdbff) {
        if (++index == text.length) return false;
        final next = text.codeUnitAt(index);
        if (next < 0xdc00 || next > 0xdfff) return false;
      } else if (unit >= 0xdc00 && unit <= 0xdfff) {
        return false;
      }
    }
    return true;
  }

  Widget _ordered(double order, Widget child) =>
      FocusTraversalOrder(order: NumericFocusOrder(order), child: child);

  @override
  Widget build(BuildContext context) => ToolPage(
    title: _label('pageTitle'),
    child: FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ordered(
            1,
            KeyedSubtree(
              key: ValueKey(_editorGeneration),
              child: TextField(
                key: const Key('html-decode-input'),
                controller: _inputController,
                focusNode: _inputFocus,
                autofocus: _editorGeneration == 0,
                enabled: !_busy,
                minLines: 3,
                maxLines: 8,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                onChanged: _textChanged,
                decoration: InputDecoration(
                  labelText: _label('inputLabel'),
                  alignLabelWithHint: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: BifrostSpace.s8),
          Wrap(
            spacing: BifrostSpace.s8,
            runSpacing: BifrostSpace.s8,
            children: [
              _ordered(
                2,
                OutlinedButton.icon(
                  key: const Key('html-decode-file'),
                  onPressed: _busy ? null : _loadFile,
                  icon: const Icon(Icons.file_open),
                  label: Text(_label('fileAction')),
                ),
              ),
              _ordered(
                3,
                OutlinedButton.icon(
                  key: const Key('html-decode-paste'),
                  onPressed: _busy ? null : _paste,
                  icon: const Icon(Icons.content_paste),
                  label: Text(_label('pasteAction')),
                ),
              ),
            ],
          ),
          const SizedBox(height: BifrostSpace.s8),
          _ordered(
            4,
            ElevatedButton(
              key: const Key('html-decode-submit'),
              style: primaryActionStyle(context),
              onPressed: _busy ? null : _decode,
              child: Text(_label('submitAction')),
            ),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: BifrostSpace.s24),
            FailureLine(
              child: Semantics(
                liveRegion: true,
                child: Text(error, key: const Key('html-decode-error')),
              ),
            ),
          ],
          if (_notice case final notice?) ...[
            const SizedBox(height: BifrostSpace.s12),
            Semantics(
              liveRegion: true,
              child: Text(notice, key: const Key('html-decode-notice')),
            ),
          ],
          if (_output case final output?) ...[
            const SizedBox(height: BifrostSpace.s24),
            _ordered(
              5,
              Focus(
                focusNode: _resultFocus,
                child: Semantics(
                  key: const Key('html-decode-result'),
                  container: true,
                  focusable: true,
                  liveRegion: true,
                  excludeSemantics: true,
                  role: SemanticsRole.region,
                  label: _label('outputLabel'),
                  value: _label('resultSuccess'),
                  child: ResultPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _label('outputLabel'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: BifrostSpace.s8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 240),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              output.decoded,
                              key: const Key('html-decode-output'),
                              style: monoOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: BifrostSpace.s8),
            _ordered(
              6,
              OutlinedButton.icon(
                key: const Key('html-decode-copy'),
                onPressed: _busy ? null : _copy,
                icon: const Icon(Icons.copy),
                label: Text(_label('copyAction')),
              ),
            ),
            const SizedBox(height: BifrostSpace.s8),
            _ordered(
              7,
              OutlinedButton.icon(
                key: const Key('html-decode-save'),
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_alt),
                label: Text(_label('saveAction')),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
