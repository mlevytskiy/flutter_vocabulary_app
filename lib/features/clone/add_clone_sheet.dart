import 'package:flutter/material.dart';

import '../../core/clone/clone_maker.dart';
import '../../core/clone/page_snapshot.dart';
import '../../core/models/collection_name.dart';
import '../../core/models/collection_folder.dart';
import '../../core/models/word_collection.dart';
import '../../core/services/collection_store.dart';
import '../collections/name_dialog.dart';

/// Makes and files the clone under [name], making it the current
/// collection when [makeCurrent]; null when it could not be stored.
typedef AddCloneCall = Future<WordCollection?> Function(
    String? folderId, String? newFolderName, String name, bool makeCurrent);

/// "Add to my collections" (clone-shared-collection SCR-08, AC-09 to AC-11):
/// the copy's name (the page's, editable), its word count, and where to
/// file it, and whether it becomes the current collection (on by default).
/// [add] is called on Add; [onAdded] after it stored the clone as the
/// current one and the sheet closed. A copy not made current only shows
/// "Added …".
Future<void> showAddCloneSheet(
  BuildContext context, {
  required PageSnapshot page,
  required Future<CollectionStore> Function() store,
  required AddCloneCall add,
  required VoidCallback onAdded,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final added = await showModalBottomSheet<({String name, bool current})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _AddCloneSheet(page: page, store: store, add: add),
  );
  if (added == null) return;
  if (added.current) {
    onAdded();
  } else {
    messenger?.showSnackBar(SnackBar(content: Text('Added "${added.name}"')));
  }
}

class _AddCloneSheet extends StatefulWidget {
  const _AddCloneSheet(
      {required this.page, required this.store, required this.add});

  final PageSnapshot page;
  final Future<CollectionStore> Function() store;
  final AddCloneCall add;

  @override
  State<_AddCloneSheet> createState() => _AddCloneSheetState();
}

class _AddCloneSheetState extends State<_AddCloneSheet> {
  String? _folderId;
  String? _folderName;
  String? _newName;
  bool _adding = false;
  bool _makeCurrent = true;
  late final TextEditingController _name =
      TextEditingController(text: defaultCloneName(widget.page));
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _subtitle => _newName != null
      ? '$_newName (new)'
      : _folderName ?? 'Collections (top level)';

  Future<void> _pickFolder() async {
    final store = await widget.store();
    final folders = await store.openFolders();
    if (!mounted) return;
    final picked = await showModalBottomSheet<({String? id, String? name})>(
      context: context,
      useSafeArea: true,
      builder: (context) => _FolderList(
          folders: folders, selected: _newName != null ? null : _folderId),
    );
    if (picked == null) return;
    setState(() {
      _folderId = picked.id;
      _folderName = picked.name;
      _newName = null;
    });
  }

  Future<void> _newFolder() async {
    final name = await showNameDialog(context, mode: NameDialogMode.newFolder);
    if (name == null) return;
    setState(() {
      _newName = name;
      _folderId = null;
      _folderName = null;
    });
  }

  Future<void> _add() async {
    final name = _name.text.trim();
    if (collectionNameProblem(name) != null) {
      setState(() => _nameError = nameProblemMessage);
      return;
    }
    setState(() {
      _nameError = null;
      _adding = true;
    });
    final clone = await widget.add(_folderId, _newName, name, _makeCurrent);
    if (!mounted) return;
    if (clone == null) {
      setState(() => _adding = false);
      return;
    }
    Navigator.pop(context, (name: clone.name, current: _makeCurrent));
  }

  @override
  Widget build(BuildContext context) {
    final words =
        widget.page.rows.where((r) => r.word.trim().isNotEmpty).length;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add to my collections',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('clone-name'),
                  controller: _name,
                  enabled: !_adding,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    errorText: _nameError,
                    errorMaxLines: 2,
                  ),
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                const SizedBox(height: 8),
                Text('$words ${words == 1 ? 'word' : 'words'}'),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.folder),
            title: const Text('Folder'),
            subtitle: Text(_subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: _adding ? null : _pickFolder,
          ),
          ListTile(
            leading: const Icon(Icons.create_new_folder),
            title: const Text('New folder'),
            onTap: _adding ? null : _newFolder,
          ),
          CheckboxListTile(
            key: const Key('clone-make-current'),
            value: _makeCurrent,
            onChanged: _adding
                ? null
                : (v) => setState(() => _makeCurrent = v ?? true),
            title: const Text('This collection will be current'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _adding ? null : _add,
                child: const Text('Add'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FolderList extends StatelessWidget {
  const _FolderList({required this.folders, required this.selected});

  final List<CollectionFolder> folders;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: RadioGroup<String?>(
          groupValue: selected,
          onChanged: (id) => Navigator.pop(context, (
            id: id,
            name: id == null
                ? null
                : folders.firstWhere((f) => f.folderId == id).name,
          )),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RadioListTile<String?>(
                  value: null, title: Text('Collections (top level)')),
              for (final f in folders)
                RadioListTile<String?>(value: f.folderId, title: Text(f.name)),
            ],
          ),
        ),
      ),
    );
  }
}
