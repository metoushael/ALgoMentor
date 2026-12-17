import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'settings.dart';
import 'theme.dart';

class FreeModel {
  FreeModel(this.id, this.name, this.context, this.image, this.created);
  final String id, name;
  final int context, created;
  final bool image;
}

/// Modèles gratuits d'OpenRouter, du plus récent au plus ancien.
Future<List<FreeModel>> freeModels() async {
  final r = await http
      .get(Uri.https('openrouter.ai', '/api/v1/models'))
      .timeout(const Duration(seconds: 40));
  if (r.statusCode != 200) {
    throw Exception('Liste des modèles indisponible (code ${r.statusCode}).');
  }
  final out = <FreeModel>[];
  for (final m in jsonDecode(utf8.decode(r.bodyBytes))['data'] as List) {
    final price = m['pricing'] as Map?;
    final free = price != null &&
        double.tryParse('${price['prompt']}') == 0 &&
        double.tryParse('${price['completion']}') == 0;
    final arch = m['architecture'] as Map?;
    final outputs = (arch?['output_modalities'] as List?) ?? ['text'];
    final ctx = (m['context_length'] as num?)?.toInt() ?? 0;
    if (!free || !outputs.contains('text') || ctx < 32000) continue;
    final inputs = (arch?['input_modalities'] as List?) ?? [];
    out.add(FreeModel(m['id'] as String, (m['name'] ?? m['id']) as String,
        ctx, inputs.contains('image'), (m['created'] as num?)?.toInt() ?? 0));
  }
  out.sort((a, b) => b.created.compareTo(a.created));
  return out;
}

String _verifier() {
  const chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
  final r = Random.secure();
  return List.generate(64, (_) => chars[r.nextInt(chars.length)]).join();
}

class OpenRouterConnect extends StatefulWidget {
  const OpenRouterConnect({super.key});
  @override
  State<OpenRouterConnect> createState() => _OpenRouterConnectState();
}

class _OpenRouterConnectState extends State<OpenRouterConnect> {
  final code = TextEditingController();
  bool busy = false;
  String? message, key, chosen;
  List<FreeModel> models = [];

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() => message = null);
    final verifier = _verifier();
    final p = await SharedPreferences.getInstance();
    await p.setString('or_verifier', verifier);
    final hash = await Sha256().hash(utf8.encode(verifier));
    final challenge = base64Url.encode(hash.bytes).replaceAll('=', '');
    final ok = await launchUrl(
        Uri.https('openrouter.ai', '/auth', {
          'code_challenge': challenge,
          'code_challenge_method': 'S256',
          'key_label': 'AlgoMentor',
        }),
        mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => message = 'Impossible d\'ouvrir le navigateur.');
    }
  }

  Future<void> _finish() async {
    final value = code.text.trim();
    if (value.isEmpty) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final p = await SharedPreferences.getInstance();
      final verifier = p.getString('or_verifier');
      if (verifier == null) {
        throw Exception('Recommence : clique d\'abord sur « Ouvrir OpenRouter ».');
      }
      final r = await http
          .post(Uri.https('openrouter.ai', '/api/v1/auth/keys'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'code': value,
                'code_verifier': verifier,
                'code_challenge_method': 'S256',
              }))
          .timeout(const Duration(seconds: 40));
      if (r.statusCode != 200) {
        throw Exception(r.statusCode == 403
            ? 'Code invalide ou expiré (10 minutes). Recommence.'
            : 'Échec de la connexion (code ${r.statusCode}).');
      }
      final k = jsonDecode(utf8.decode(r.bodyBytes))['key'] as String?;
      if (k == null || k.isEmpty) throw Exception('Aucune clé reçue.');
      final list = await freeModels();
      if (list.isEmpty) throw Exception('Aucun modèle gratuit trouvé.');
      await p.remove('or_verifier');
      if (!mounted) return;
      setState(() {
        key = k;
        models = list;
        chosen = list.first.id;
      });
    } catch (e) {
      if (mounted) {
        setState(() => message = '$e'.replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    await Settings('OpenRouter', providers['OpenRouter']!, chosen!, key!)
        .save();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Connexion OpenRouter')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.all(20), children: [
              if (key == null) ...[
                const Text('1. Ouvre OpenRouter et connecte-toi (compte '
                    'gratuit). Autorise AlgoMentor.\n'
                    '2. Copie le code affiché.\n'
                    '3. Reviens ici et colle-le.'),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: _open, child: const Text('Ouvrir OpenRouter')),
                const SizedBox(height: 24),
                TextField(
                    controller: code,
                    decoration: const InputDecoration(
                        labelText: 'Code copié depuis OpenRouter')),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: busy ? null : _finish,
                  child: busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Terminer la configuration'),
                ),
                if (message != null)
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: C.errorBox,
                        borderRadius: BorderRadius.circular(14)),
                    child: Text(message!),
                  ),
              ] else ...[
                Text('Connecté. Modèle gratuit le plus récent choisi pour toi :',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                RadioGroup<String>(
                  groupValue: chosen,
                  onChanged: (v) => setState(() => chosen = v),
                  child: Column(children: [
                    for (final m in models.take(30))
                      RadioListTile<String>(
                        value: m.id,
                        title: Text(m.name),
                        subtitle: Text(
                            '${m.image ? "Accepte les photos · " : ""}'
                            '${m.context ~/ 1000}k de contexte'),
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _save, child: const Text('Utiliser ce modèle')),
              ],
              const SizedBox(height: 16),
              Text(
                  'Les modèles gratuits ont des limites d\'usage fixées par '
                  'OpenRouter, et seuls certains acceptent les photos.',
                  style: TextStyle(color: C.text2, fontSize: 13)),
            ]),
          ),
        ),
      );
}
