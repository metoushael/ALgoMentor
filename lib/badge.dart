import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

// Nom : (couleur de secours, site officiel).
const _brands = {
  'Gemini': (Color(0xFF3B6FD8), 'gemini.google.com'),
  'Claude': (Color(0xFFB5603F), 'claude.ai'),
  'ChatGPT': (Color(0xFF1F7A62), 'chatgpt.com'),
  'Groq': (Color(0xFFD2452F), 'groq.com'),
  'xAI': (Color(0xFF222222), 'x.ai'),
  'Meta': (Color(0xFF1565C0), 'meta.ai'),
  'DeepSeek': (Color(0xFF4655C9), 'deepseek.com'),
  'Mistral': (Color(0xFFE06A00), 'mistral.ai'),
  'OpenRouter': (Color(0xFF6B4FB3), 'openrouter.ai'),
};

final _cache = <String, Future<File?>>{};

/// Icône du site, téléchargée une fois puis gardée sur l'appareil.
Future<File?> _logo(String name) async {
  final site = _brands[name]?.$2;
  if (site == null) return null;
  try {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/logo_${name.toLowerCase()}.png');
    if (await file.exists()) return file;
    final r = await http
        .get(Uri.https('www.google.com', '/s2/favicons',
            {'domain': site, 'sz': '128'}))
        .timeout(const Duration(seconds: 30));
    if (r.statusCode == 200 &&
        (r.headers['content-type'] ?? '').startsWith('image/')) {
      return file.writeAsBytes(r.bodyBytes, flush: true);
    }
  } catch (_) {}
  _cache.remove(name); // hors ligne : on réessaiera plus tard
  return null;
}

class ProviderBadge extends StatelessWidget {
  const ProviderBadge(this.name, {super.key, this.size = 28});
  final String name;
  final double size;

  Widget _letter() => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: _brands[name]?.$1 ?? const Color(0xFF7C766C),
        child: Text(name.substring(0, 1),
            style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.5,
                fontWeight: FontWeight.w700)),
      );

  Widget _downloaded() => FutureBuilder<File?>(
        future: _cache.putIfAbsent(name, () => _logo(name)),
        builder: (_, s) => s.data == null
            ? _letter()
            : Container(
                width: size,
                height: size,
                color: Colors.white,
                child: Image.file(s.data!,
                    errorBuilder: (_, __, ___) => _letter()),
              ),
      );

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size / 4),
        child: Image.asset(
          'assets/providers/${name.toLowerCase()}.png',
          width: size,
          height: size,
          errorBuilder: (_, __, ___) => _downloaded(),
        ),
      );
}
