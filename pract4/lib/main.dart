import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => CRUDModelProvider(),
      child: const MyApp(),
    ),
  );
}

class Note {
  Note(this.text);

  String text;
  bool isImportant = false;
}

class CRUDModelProvider extends ChangeNotifier {
  final List<Note> notes = [];

  void add(String text) {
    notes.add(Note(text));
    notifyListeners();
  }

  void remove(Note note) {
    notes.remove(note);
    notifyListeners();
  }

  void update(Note note, String text) {
    note.text = text;
    notifyListeners();
  }

  void setImportant(Note note, bool value) {
    if (note.isImportant == value) return;
    note.isImportant = value;
    notifyListeners();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        brightness: Brightness.light,
        colorSchemeSeed: Colors.blue,
      ),
      home: const NotesPage(),
    );
  }
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Note? _editingNote;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _resetEditor() {
    setState(() => _editingNote = null);
    _controller.clear();
    _focusNode.unfocus();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final model = context.read<CRUDModelProvider>();
    final note = _editingNote;
    if (note == null) {
      model.add(text);
    } else {
      model.update(note, text);
    }
    _resetEditor();
  }

  void _edit(Note note) {
    setState(() => _editingNote = note);
    _controller.value = TextEditingValue(
      text: note.text,
      selection: TextSelection.collapsed(offset: note.text.length),
    );
    _focusNode.requestFocus();
  }

  void _delete(Note note) {
    if (_editingNote == note) _resetEditor();
    context.read<CRUDModelProvider>().remove(note);
  }

  void _open(Note note) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Заметка'),
        scrollable: true,
        content: SelectableText(note.text),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CRUDModelProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Заметки')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Текст заметки',
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _save,
              child: Text(_editingNote == null ? 'Сохранить' : 'Обновить'),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: model.notes.length,
                itemBuilder: (context, index) {
                  final note = model.notes[index];

                  return Dismissible(
                    key: ObjectKey(note),
                    direction: DismissDirection.horizontal,
                    background: Container(
                      color: Colors.blue.shade100,
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: const Icon(Icons.star_border),
                    ),
                    secondaryBackground: Container(
                      color: Colors.red.shade100,
                      alignment: AlignmentDirectional.centerEnd,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: const Icon(Icons.delete_outline),
                    ),
                    confirmDismiss: (direction) async {
                      if (direction == DismissDirection.startToEnd) {
                        model.setImportant(note, false);
                        return false;
                      }
                      return direction == DismissDirection.endToStart;
                    },
                    onDismissed: (_) => _delete(note),
                    child: Card(
                      color: note.isImportant ? Colors.amber.shade100 : null,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _open(note),
                        onDoubleTap: () => model.setImportant(note, true),
                        onLongPress: () => _edit(note),
                        child: ListTile(
                          leading: note.isImportant
                              ? const Icon(Icons.star, color: Colors.orange)
                              : null,
                          title: Text(
                            note.text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Редактировать',
                                icon: const Icon(Icons.edit),
                                onPressed: () => _edit(note),
                              ),
                              IconButton(
                                tooltip: 'Удалить',
                                icon: const Icon(Icons.delete),
                                onPressed: () => _delete(note),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
