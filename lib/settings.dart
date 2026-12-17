import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';

import 'agent.dart';
import 'badge.dart';
import 'openrouter.dart';

const providers = {
  'Gemini': 'https://generativelanguage.googleapis.com/v1beta/openai',
  'Claude': 'https://api.anthropic.com/v1',
  'ChatGPT': 'https://api.openai.com/v1',
  'Groq': 'https://api.groq.com/openai/v1',
  'xAI': 'https://api.x.ai/v1',
  'Meta': 'https://api.meta.ai/v1',
  'DeepSeek': 'https://api.deepseek.com',
  'Mistral': 'https://api.mistral.ai/v1',
  'OpenRouter': 'https://openrouter.ai/api/v1',
  'Autre': '',
};

const _secure = FlutterSecureStorage();

class Settings {
  Settings(this.provider, this.baseUrl, this.model, this.key);
  final String provider, baseUrl, model, key;

  bool get ready => baseUrl.isNotEmpty && model.isNotEmpty;

  static Future<Settings> load([String? provider]) async {
    final p = await SharedPreferences.getInstance();
    final name = provider ?? p.getString('provider') ?? 'Gemini';
    String key = '';
    try {
      key = await _secure.read(key: 'key_$name') ?? '';
    } catch (_) {}
    return Settings(name, p.getString('url_$name') ?? providers[name] ?? '',
        p.getString('model_$name') ?? '', key);
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('provider', provider);
    await p.setString('url_$provider', baseUrl);
    await p.setString('model_$provider', model);
    await _secure.write(key: 'key_$provider', value: key);
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final url = TextEditingController();
  final model = TextEditingController();
  final apiKey = TextEditingController();
  String provider = 'Gemini';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([String? name]) async {
    final s = await Settings.load(name);
    if (!mounted) return;
    setState(() {
      provider = s.provider;
      url.text = s.baseUrl;
      model.text = s.model;
      apiKey.text = s.key;
    });
  }

  Settings get _current => Settings(
      provider, url.text.trim(), model.text.trim(), apiKey.text.trim());

  void _say(String m) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    }
  }

  bool _validUrl() {
    final u = Uri.tryParse(url.text.trim());
    final ok = u != null &&
        u.host.isNotEmpty &&
        (u.scheme == 'https' ||
            (u.scheme == 'http' && ['localhost', '127.0.0.1'].contains(u.host)));
    if (!ok) _say('URL invalide : elle doit commencer par https://');
    return ok;
  }

  Future<void> _pickModel() async {
    if (!_validUrl()) return;
    setState(() => busy = true);
    try {
      final models = await listModels(_current);
      if (!mounted) return;
      final choice = await showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(
          title: const Text('Choisir un modèle'),
          children: [
            for (final m in models)
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, m), child: Text(m)),
          ],
        ),
      );
      if (choice != null) model.text = choice;
    } catch (e) {
      _say('$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save() async {
    if (!_validUrl()) return;
    if (model.text.trim().isEmpty) return _say('Choisis un modèle.');
    try {
      await _current.save();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _say('Enregistrement impossible : $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Réglages')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Card(
                color: C.card,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                child: ListTile(
                  leading: const ProviderBadge('OpenRouter'),
                  title: const Text('Configuration automatique'),
                  subtitle: const Text('Connecte-toi à OpenRouter : clé et '
                      'modèle gratuit réglés pour toi.'),
                  onTap: () async {
                    final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const OpenRouterConnect()));
                    if (ok == true) await _load('OpenRouter');
                  },
                ),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final name in providers.keys)
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: ProviderBadge(name, size: 22),
                    label: Text(name),
                    selected: provider == name,
                    onSelected: (_) => _load(name),
                  ),
              ]),
              const SizedBox(height: 16),
              TextField(
                  controller: url,
                  decoration: const InputDecoration(labelText: 'URL de base')),
              const SizedBox(height: 12),
              TextField(
                  controller: apiKey,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clé API')),
              const SizedBox(height: 12),
              TextField(
                controller: model,
                decoration: InputDecoration(
                  labelText: 'Modèle',
                  suffixIcon: IconButton(
                    tooltip: 'Charger les modèles',
                    onPressed: busy ? null : _pickModel,
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.list),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                  onPressed: _save,
                  child: const Text('Enregistrer les réglages')),
            ]),
          ),
        ),
      );
}
