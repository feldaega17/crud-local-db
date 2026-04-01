// models/note_database.dart
import 'package:crud/models/note.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NoteDatabase extends ChangeNotifier {
  static late Isar isar;
  static bool _useMemoryStore = false;
  static int _nextWebId = 1;
  static final List<Note> _webNotes = [];
  static const String _webNotesKey = 'web_notes_v1';
  static const String _webNextIdKey = 'web_notes_next_id_v1';

  // INIT
  static Future<void> initialize() async {
    if (kIsWeb) {
      // Isar 3.x in this project does not support web yet, so use memory store.
      _useMemoryStore = true;
      await _loadWebNotes();
      return;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      isar = await Isar.open([NoteSchema], directory: dir.path);
    }
  }

  static Future<void> _loadWebNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webNotesKey);
    final nextId = prefs.getInt(_webNextIdKey);

    _webNotes.clear();

    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final id = item['id'];
            final text = item['text'];
            if (id is int && text is String) {
              final note = Note()
                ..id = id
                ..text = text;
              _webNotes.add(note);
            }
          } else if (item is Map) {
            final id = item['id'];
            final text = item['text'];
            if (id is int && text is String) {
              final note = Note()
                ..id = id
                ..text = text;
              _webNotes.add(note);
            }
          }
        }
      }
    }

    if (nextId != null && nextId > 0) {
      _nextWebId = nextId;
    } else {
      final maxId = _webNotes.isEmpty
          ? 0
          : _webNotes
                .map((note) => note.id)
                .reduce((value, element) => value > element ? value : element);
      _nextWebId = maxId + 1;
    }
  }

  static Future<void> _persistWebNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = _webNotes
        .map((note) => <String, dynamic>{'id': note.id, 'text': note.text})
        .toList();

    await prefs.setString(_webNotesKey, jsonEncode(payload));
    await prefs.setInt(_webNextIdKey, _nextWebId);
  }

  // list
  final List<Note> currentNotes = [];

  // create
  Future<void> addNote(String textFromUser) async {
    if (_useMemoryStore) {
      final newNote = Note()
        ..id = _nextWebId++
        ..text = textFromUser;
      _webNotes.add(newNote);
      await _persistWebNotes();
      await fetchNotes();
      return;
    }

    // create a new object
    final newNote = Note()..text = textFromUser;

    // save to db
    await isar.writeTxn(() => isar.notes.put(newNote));

    // re-read from db
    fetchNotes();
  }

  // read
  Future<void> fetchNotes() async {
    List<Note> fetchedNotes;

    if (_useMemoryStore) {
      fetchedNotes = List<Note>.from(_webNotes);
    } else {
      fetchedNotes = await isar.notes.where().findAll();
    }

    currentNotes.clear();
    currentNotes.addAll(fetchedNotes);
    notifyListeners();
  }

  // update
  Future<void> updateNote(int id, String newText) async {
    if (_useMemoryStore) {
      final index = _webNotes.indexWhere((note) => note.id == id);
      if (index != -1) {
        _webNotes[index].text = newText;
      }
      await _persistWebNotes();
      await fetchNotes();
      return;
    }

    final existingNote = await isar.notes.get(id);
    if (existingNote != null) {
      existingNote.text = newText;
      await isar.writeTxn(() => isar.notes.put(existingNote));
      await fetchNotes();
    }
  }

  // delete
  Future<void> deleteNote(int id) async {
    if (_useMemoryStore) {
      _webNotes.removeWhere((note) => note.id == id);
      await _persistWebNotes();
      await fetchNotes();
      return;
    }

    await isar.writeTxn(() => isar.notes.delete(id));
    await fetchNotes();
  }
}
