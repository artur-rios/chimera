import 'dart:convert';

import 'package:bifrost_ui/bifrost_ui.dart';
import 'package:chimera_core/chimera_core.dart';
import 'package:chimera_l10n/chimera_l10n.dart';
import 'package:chimera_utilities/chimera_utilities.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'result_panel.dart';
import 'tool_page.dart';

typedef TextEscapeFilePicker = Future<String?> Function();
typedef TextEscapeFileSaver = Future<bool> Function(
  String fileName,
  List<int> bytes,
);
typedef TextEscapeClipboardReader = Future<String?> Function();
typedef TextEscapeClipboardWriter = Future<void> Function(String value);

Future<String?> pickTextEscapeFile() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const <String>['txt'],
  );
  return file == null ? null : utf8.decode(await file.readAsBytes());
}

Future<bool> saveTextEscapeFile(String fileName, List<int> bytes) async {
  final uri = await FilePicker.saveFile(
    fileName: fileName,
    bytes: Uint8List.fromList(bytes),
    mimeType: 'text/plain',
  );
  return uri != null;
}

Future<String?> readTextEscapeClipboard() async =>
    (await Clipboard.getData(Clipboard.kTextPlain))?.text;

Future<void> writeTextEscapeClipboard(String value) =>
    Clipboard.setData(ClipboardData(text: value));

final class TextEscapePage extends StatefulWidget {
  const TextEscapePage({
    required this.catalog,
    required this.localeTag,
    required this.service,
    required this.filePicker,
    required this.fileSaver,
    required this.clipboardReader,
    required this.clipboardWriter,
    super.key,
  });

  final MessageCatalog catalog;
  final String localeTag;
  final TextEscapeService service;
  final TextEscapeFilePicker filePicker;
  final TextEscapeFileSaver fileSaver;
  final TextEscapeClipboardReader clipboardReader;
  final TextEscapeClipboardWriter clipboardWriter;

  @override
  State<TextEscapePage> createState() => _TextEscapePageState();
}

final class _TextEscapePageState extends State<TextEscapePage> {
  late final TextEditingController _inputController;
  TextEscapeOutput? _output;
  String? _error;
  String? _notice;
  String _mode = 'json';
  bool _isRunning = false;

  String _message(String key) => widget.catalog.lookup(widget.localeTag, key);

  @override
  void initState() {
    super.initState();
    _inputController = TextEditingController(text: 'Hello, "Chimera"!');
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isRunning) return;
    setState(() {
      _isRunning = true;
      _clearFeedback();
    });
    final result = await widget.service.execute(
      TextEscapeOperationRequest(input: _inputController.text, mode: _mode),
    );
    if (!mounted) return;
    setState(() {
      _isRunning = false;
      result.fold(
        onSuccess: (value) {
          _output = value;
          return null;
        },
        onFailure: (failure) {
          _error = _message(failure.messageKey);
          return null;
        },
      );
    });
  }

  Future<void> _loadFile() =>
      _loadInput(widget.filePicker, errorKey: 'error.textEscape.fileAccess');

  Future<void> _paste() => _loadInput(
    widget.clipboardReader,
    errorKey: 'error.textEscape.clipboardRead',
  );

  Future<void> _loadInput(
    Future<String?> Function() loader, {
    required String errorKey,
  }) async {
    setState(() {
      _isRunning = true;
      _clearFeedback();
    });
    try {
      final value = await loader();
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        if (value != null) _inputController.text = value;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _output = null;
        _error = _message(errorKey);
      });
    }
  }

  Future<void> _copy() async {
    final output = _output;
    if (output == null) return;
    setState(() {
      _isRunning = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.clipboardWriter(output.escaped);
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _notice = _message('textEscape.copiedResult');
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _output = null;
        _error = _message('error.textEscape.clipboardWrite');
      });
    }
  }

  Future<void> _save() async {
    final output = _output;
    if (output == null) return;
    setState(() {
      _isRunning = true;
      _error = null;
      _notice = null;
    });
    try {
      final saved = await widget.fileSaver(
        'chimera-escaped-text.txt',
        utf8.encode(output.escaped),
      );
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        if (saved) _notice = _message('textEscape.savedResult');
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _output = null;
        _error = _message('error.textEscape.outputAccess');
      });
    }
  }

  void _selectMode(String? value) {
    if (value == null) return;
    setState(() {
      _mode = value;
      _clearFeedback();
    });
  }

  void _clearFeedback() {
    _output = null;
    _error = null;
    _notice = null;
  }

  /// The choices of the `text-escape-mode` dropdown,
  /// for its menu and its chosen value.
  List<DropdownMenuItem<String>> get _textEscapeModeItems => TextEscaper
      .supportedModes
      .map(
        (mode) => DropdownMenuItem<String>(
          value: mode,
          child: Text(_message('textEscape.mode.$mode')),
        ),
      )
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: _message('textEscape.pageTitle'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            key: const Key('text-escape-input'),
            controller: _inputController,
            autofocus: true,
            enabled: !_isRunning,
            minLines: 3,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            onChanged: (_) {
              if (!_isRunning) setState(_clearFeedback);
            },
            decoration: InputDecoration(
              labelText: _message('textEscape.inputLabel'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: BifrostSpace.s8),
          Wrap(
            spacing: BifrostSpace.s8,
            runSpacing: BifrostSpace.s8,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('text-escape-file'),
                onPressed: _isRunning ? null : _loadFile,
                icon: const Icon(Icons.file_open),
                label: Text(_message('textEscape.fileAction')),
              ),
              OutlinedButton.icon(
                key: const Key('text-escape-paste'),
                onPressed: _isRunning ? null : _paste,
                icon: const Icon(Icons.content_paste),
                label: Text(_message('textEscape.pasteAction')),
              ),
            ],
          ),
          const SizedBox(height: BifrostSpace.s8),
          DropdownButtonFormField<String>(
            key: const Key('text-escape-mode'),
            initialValue: _mode,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _message('textEscape.modeLabel'),
            ),
            items: _textEscapeModeItems,
            selectedItemBuilder: oneLineSelection(_textEscapeModeItems),
            onChanged: _isRunning ? null : _selectMode,
          ),
          const SizedBox(height: BifrostSpace.s8),
          ElevatedButton(
            key: const Key('text-escape-submit'),
            style: primaryActionStyle(context),
            onPressed: _isRunning ? null : _submit,
            child: Text(_message('textEscape.submitAction')),
          ),
          if (_error case final error?) ...<Widget>[
            const SizedBox(height: BifrostSpace.s24),
            FailureLine(
              child: Semantics(
                liveRegion: true,
                child: Text(error, key: const Key('text-escape-error')),
              ),
            ),
          ],
          if (_notice case final notice?) ...<Widget>[
            const SizedBox(height: BifrostSpace.s16),
            Semantics(liveRegion: true, child: Text(notice)),
          ],
          if (_output case final output?) ...<Widget>[
            const SizedBox(height: BifrostSpace.s24),
            Semantics(
              key: const Key('text-escape-result-semantics'),
              liveRegion: true,
              label: _message('textEscape.resultLabel'),
              value: output.escaped,
              child: ResultPanel(
                child: SelectableText(
                  output.escaped,
                  key: const Key('text-escape-result'),
                  style: monoOf(context),
                ),
              ),
            ),
            const SizedBox(height: BifrostSpace.s8),
            Wrap(
              spacing: BifrostSpace.s8,
              runSpacing: BifrostSpace.s8,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const Key('text-escape-copy'),
                  onPressed: _isRunning ? null : _copy,
                  icon: const Icon(Icons.copy),
                  label: Text(_message('textEscape.copyAction')),
                ),
                OutlinedButton.icon(
                  key: const Key('text-escape-save'),
                  onPressed: _isRunning ? null : _save,
                  icon: const Icon(Icons.save_alt),
                  label: Text(_message('textEscape.saveAction')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
