import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mime/mime.dart';

class ChatComposer extends StatefulWidget {
  const ChatComposer({required this.isBusy, required this.onSubmit, super.key});

  final bool isBusy;
  final Future<void> Function(String prompt, List<ChatAttachment> attachments)
  onSubmit;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final TextEditingController _controller = TextEditingController();
  final List<ChatAttachment> _attachments = <ChatAttachment>[];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCADBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_attachments.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _attachments
                  .map(
                    (attachment) => InputChip(
                      label: Text(
                        '${attachment.name} • ${attachment.prettySize}',
                        overflow: TextOverflow.ellipsis,
                      ),
                      onDeleted: widget.isBusy
                          ? null
                          : () => _removeAttachment(attachment.id),
                    ),
                  )
                  .toList(growable: false),
            ),
          if (_attachments.isNotEmpty) const SizedBox(height: 8),
          Row(
            children: <Widget>[
              IconButton(
                onPressed: widget.isBusy ? null : _pickFiles,
                icon: const Icon(Icons.attach_file),
                tooltip: 'Attach files',
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: !widget.isBusy,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    hintText: 'Describe the project and design goals...',
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: widget.isBusy ? null : _submit,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Supports images, PDFs, and project files as context.',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: const Color(0xFF4D6D82)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickFiles() async {
    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: true,
        type: FileType.any,
      );
    } on PlatformException catch (error) {
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            'File access error: ${error.message ?? 'missing macOS entitlement.'}',
          ),
        ),
      );
      return;
    } catch (_) {
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Could not open file picker. Please try again.'),
        ),
      );
      return;
    }

    if (result == null || result.files.isEmpty) {
      return;
    }

    final added = <ChatAttachment>[];

    for (final file in result.files) {
      final Uint8List? bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        continue;
      }

      final mime = lookupMimeType(file.name, headerBytes: bytes);
      added.add(
        ChatAttachment(
          id: '${DateTime.now().microsecondsSinceEpoch}-${file.name}',
          name: file.name,
          bytes: bytes,
          sizeBytes: bytes.length,
          mimeType: mime,
          extension: file.extension,
        ),
      );
    }

    if (added.isEmpty || !mounted) {
      return;
    }

    setState(() {
      _attachments.addAll(added);
    });
  }

  void _removeAttachment(String id) {
    setState(() {
      _attachments.removeWhere((attachment) => attachment.id == id);
    });
  }

  Future<void> _submit() async {
    final prompt = _controller.text.trim();
    if (prompt.isEmpty) {
      return;
    }

    final attachments = List<ChatAttachment>.from(_attachments);

    _controller.clear();
    setState(() {
      _attachments.clear();
    });

    await widget.onSubmit(prompt, attachments);
  }
}
