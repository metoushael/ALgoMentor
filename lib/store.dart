import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Chat {
  Chat({required this.id, required this.title, List<Map<String, String>>? m})
      : messages = m ?? [];
  final String id;
  String title;
  final List<Map<String, String>> messages;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        // Les photos ne sont jamais écrites sur le disque.
        'messages': [for (final m in messages) Map.of(m)..remove('image')],
      };

  static Chat fromJson(Map<String, dynamic> j) => Chat(
        id: j['id'] as String,
        title: j['title'] as String,
        m: [
          for (final m in j['messages'] as List)
            Map<String, String>.from(m as Map),
        ],
      );
}

/// Conversations et mémoires, chiffrées en AES-256-GCM. La clé est gardée
/// dans le coffre du système (Keystore Android / Windows).
class Store {
  final chats = <Chat>[];
  final memories = <String>[];
  // Pour reprendre là où l'on s'était arrêté.
  final scores = <String, int>{};
  final lessonChats = <String, Chat>{};
  String? current;
  String draft = '';
  final _aes = AesGcm.with256bits();
  late SecretKey _key;
  late File _file;
  Future<void> _queue = Future.value();

  Future<void> load() async {
    const secure = FlutterSecureStorage();
    final dir = await getApplicationSupportDirectory();
    _file = File('${dir.path}/donnees.bin');
    var saved = await secure.read(key: 'data_key');
    if (saved == null) {
      final fresh = await _aes.newSecretKey();
      saved = base64Encode(await fresh.extractBytes());
      await secure.write(key: 'data_key', value: saved);
    }
    _key = SecretKey(base64Decode(saved));
    if (await _file.exists()) {
      try {
        final box = SecretBox.fromConcatenation(await _file.readAsBytes(),
            nonceLength: 12, macLength: 16);
        final clear = await _aes.decrypt(box, secretKey: _key);
        final j = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
        chats.addAll([
          for (final c in j['chats'] as List)
            Chat.fromJson(c as Map<String, dynamic>),
        ]);
        memories.addAll((j['memories'] as List).cast<String>());
        current = j['current'] as String?;
        draft = j['draft'] as String? ?? '';
        (j['scores'] as Map?)?.forEach((k, v) => scores[k as String] = (v as num).toInt());
        (j['lessons'] as Map?)?.forEach((k, v) => lessonChats[k as String] =
            Chat.fromJson(Map<String, dynamic>.from(v as Map)));
      } catch (_) {
        // Fichier illisible : on le met de côté au lieu de l'écraser.
        await _file.rename('${_file.path}.illisible');
      }
    }
    await _migrate();
  }

  /// Reprend la conversation de l'ancienne version (non chiffrée).
  Future<void> _migrate() async {
    final p = await SharedPreferences.getInstance();
    final old = p.getString('chat');
    if (old == null) return;
    final list = jsonDecode(old) as List;
    if (list.isNotEmpty) {
      chats.insert(
          0,
          Chat(id: 'ancienne', title: 'Ancienne conversation', m: [
            for (final m in list) Map<String, String>.from(m as Map),
          ]));
      await save();
    }
    await p.remove('chat');
  }

  /// Sauvegarde chiffrée par mot de passe (sans les clés API).
  Future<List<int>> export(String password) async {
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final key = await _derive(password, salt);
    final data = jsonEncode({
      'chats': [for (final c in chats) c.toJson()],
      'memories': memories,
      'scores': scores,
      'lessons': {for (final e in lessonChats.entries) e.key: e.value.toJson()},
    });
    final box = await _aes.encrypt(utf8.encode(data), secretKey: key);
    return [...utf8.encode('ALGO1'), ...salt, ...box.concatenation()];
  }

  /// Ajoute les conversations d'une sauvegarde. Retourne le nombre ajouté.
  Future<int> importData(List<int> bytes, String password) async {
    if (bytes.length < 50 ||
        utf8.decode(bytes.sublist(0, 5), allowMalformed: true) != 'ALGO1') {
      throw const FormatException('Fichier non reconnu.');
    }
    final key = await _derive(password, bytes.sublist(5, 21));
    final box = SecretBox.fromConcatenation(bytes.sublist(21),
        nonceLength: 12, macLength: 16);
    final j = jsonDecode(utf8.decode(await _aes.decrypt(box, secretKey: key)))
        as Map<String, dynamic>;
    var added = 0;
    for (final c in j['chats'] as List) {
      final chat = Chat.fromJson(c as Map<String, dynamic>);
      if (!chats.any((x) => x.id == chat.id)) {
        chats.add(chat);
        added++;
      }
    }
    for (final m in (j['memories'] as List).cast<String>()) {
      if (!memories.contains(m)) memories.add(m);
    }
    (j['scores'] as Map?)?.forEach((k, v) {
      final n = (v as num).toInt();
      if (n > (scores[k as String] ?? -1)) scores[k] = n;
    });
    (j['lessons'] as Map?)?.forEach((k, v) => lessonChats.putIfAbsent(
        k as String, () => Chat.fromJson(Map<String, dynamic>.from(v as Map))));
    await save();
    return added;
  }

  Future<SecretKey> _derive(String password, List<int> salt) => Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 100000,
        bits: 256,
      ).deriveKeyFromPassword(password: password, nonce: salt);

  /// Les écritures se font une par une, via un fichier temporaire.
  Future<void> save() {
    final data = jsonEncode({
      'chats': [for (final c in chats) c.toJson()],
      'memories': memories,
      'current': current,
      'draft': draft,
      'scores': scores,
      'lessons': {for (final e in lessonChats.entries) e.key: e.value.toJson()},
    });
    return _queue = _queue.catchError((_) {}).then((_) async {
      final box = await _aes.encrypt(utf8.encode(data), secretKey: _key);
      final tmp = File('${_file.path}.tmp');
      await tmp.writeAsBytes(box.concatenation(), flush: true);
      await tmp.rename(_file.path);
    });
  }
}
