import 'package:flutter/material.dart';

import 'settings.dart';
import 'theme.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen(
      {super.key,
      required this.memories,
      required this.deleteAll,
      required this.exportData,
      required this.importData});
  final VoidCallback memories;
  final Future<void> Function() deleteAll;
  final Future<void> Function() exportData, importData;

  Future<void> _set(Prefs p) async {
    prefs.value = p;
    await p.save();
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Future<void> _confirm(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer toutes les conversations ?'),
        content: const Text('Cette action est définitive.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (yes == true) await deleteAll();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Prefs>(
        valueListenable: prefs,
        builder: (context, p, _) => Scaffold(
          appBar: AppBar(title: const Text('Réglages')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.all(16), children: [
                _title('Thème'),
                Wrap(spacing: 8, children: [
                  for (final m in ['Système', 'Clair', 'Sombre'])
                    ChoiceChip(
                        label: Text(m),
                        selected: p.mode == m,
                        onSelected: (_) => _set(p.copy(mode: m))),
                ]),
                _title('Couleur'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final a in accents.entries)
                    ChoiceChip(
                        showCheckmark: false,
                        avatar: CircleAvatar(backgroundColor: a.value.$1),
                        label: Text(a.key),
                        selected: p.accent == a.key,
                        onSelected: (_) => _set(p.copy(accent: a.key))),
                ]),
                _title('Effets visuels'),
                Wrap(spacing: 8, children: [
                  for (final m in ['Complets', 'Légers', 'Aucun'])
                    ChoiceChip(
                        label: Text(m),
                        selected: p.effects == m,
                        onSelected: (_) => _set(p.copy(effects: m))),
                ]),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                      'Complets : flou et fond animé. Légers : fond animé. '
                      'Aucun : économise la batterie.',
                      style: TextStyle(color: C.text2, fontSize: 13)),
                ),
                _title('Taille du texte'),
                Slider(
                    value: p.scale,
                    min: 0.85,
                    max: 1.3,
                    divisions: 9,
                    label: '${(p.scale * 100).round()} %',
                    onChanged: (v) => _set(p.copy(scale: v))),
                _title('Vitesse de lecture vocale'),
                Slider(
                    value: p.rate,
                    min: 0.3,
                    max: 0.8,
                    divisions: 10,
                    onChanged: (v) => _set(p.copy(rate: v))),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: const Text('Fournisseurs et modèles IA'),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen())),
                ),
                ListTile(
                  leading: const Icon(Icons.psychology_outlined),
                  title: const Text('Mémoire'),
                  onTap: memories,
                ),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Exporter mes données'),
                  subtitle: const Text('Fichier chiffré, à ouvrir sur un autre appareil'),
                  onTap: exportData,
                ),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Importer une sauvegarde'),
                  onTap: importData,
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Supprimer toutes les conversations'),
                  onTap: () => _confirm(context),
                ),
              ]),
            ),
          ),
        ),
      );
}
