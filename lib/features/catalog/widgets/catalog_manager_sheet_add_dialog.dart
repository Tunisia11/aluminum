part of 'catalog_manager_sheet.dart';

class _CatalogAddDialog extends StatefulWidget {
  const _CatalogAddDialog();

  @override
  State<_CatalogAddDialog> createState() => _CatalogAddDialogState();
}

class _CatalogAddDialogState extends State<_CatalogAddDialog> {
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();
  final List<ChatAttachment> _attachments = <ChatAttachment>[];

  String _type = 'window';
  bool _saving = false;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Catalog Product'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: 'Code',
                  hintText: 'WIN-2020',
                ),
                textCapitalization: TextCapitalization.characters,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _type,
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'window', child: Text('Window')),
                  DropdownMenuItem(value: 'door', child: Text('Door')),
                  DropdownMenuItem(
                    value: 'curtain_wall',
                    child: Text('Curtain Wall'),
                  ),
                  DropdownMenuItem(value: 'facade', child: Text('Facade Part')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _type = value;
                  });
                },
                decoration: const InputDecoration(labelText: 'Type'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  hintText: 'Sliding Window 2020',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma-separated)',
                  hintText: 'aluminum, sliding, black-frame',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _attachments
                    .map(
                      (item) => InputChip(
                        label: Text('${item.name} • ${item.prettySize}'),
                        onDeleted: _saving
                            ? null
                            : () {
                                setState(() {
                                  _attachments.removeWhere(
                                    (element) => element.id == item.id,
                                  );
                                });
                              },
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saving ? null : _pickFiles,
                icon: const Icon(Icons.attach_file, size: 16),
                label: const Text('Add Product Images/Files'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Upload 2-8 photos per product (front, side, profile details) for better geometry matching.',
                style: TextStyle(fontSize: 11, color: Color(0xFF567285)),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Save Product'),
        ),
      ],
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'File access error: ${error.message ?? 'missing entitlement.'}',
          ),
        ),
      );
      return;
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open file picker.')),
      );
      return;
    }

    if (result == null || result.files.isEmpty) {
      return;
    }

    final added = <ChatAttachment>[];
    for (final file in result.files) {
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        continue;
      }
      final mime = lookupMimeType(file.name, headerBytes: bytes);
      added.add(
        ChatAttachment(
          id: '${DateTime.now().microsecondsSinceEpoch}-${file.name}',
          name: file.name,
          bytes: Uint8List.fromList(bytes),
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

  Future<void> _submit() async {
    final code = _codeController.text.trim().toUpperCase();
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final tags = _tagsController.text
        .split(',')
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);

    if (code.isEmpty || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code and name are required.')),
      );
      return;
    }
    if (_attachments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attach product images/files first.')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });
    Navigator.of(context).pop(
      _CatalogDraft(
        code: code,
        type: _type,
        name: name,
        description: description,
        tags: tags,
        attachments: List<ChatAttachment>.from(_attachments),
      ),
    );
  }
}

class _CatalogDraft {
  const _CatalogDraft({
    required this.code,
    required this.type,
    required this.name,
    required this.description,
    required this.tags,
    required this.attachments,
  });

  final String code;
  final String type;
  final String name;
  final String description;
  final List<String> tags;
  final List<ChatAttachment> attachments;
}
