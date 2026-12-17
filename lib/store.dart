import 'dart:convert';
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

  /// Les écritures se font une par une, via un fichier temporaire.
  Future<void> save() {
    final data = jsonEncode({
      'chats': [for (final c in chats) c.toJson()],
      'memories': memories,
      'current': current,
      'draft': draft,
    });
    return _queue = _queue.catchError((_) {}).then((_) async {
      final box = await _aes.encrypt(utf8.encode(data), secretKey: _key);
      final tmp = File('${_file.path}.tmp');
      await tmp.writeAsBytes(box.concatenation(), flush: true);
      await tmp.rename(_file.path);
    });
  }
}
