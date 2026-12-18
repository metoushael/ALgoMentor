import 'dart:convert';

import 'package:http/http.dart' as http;

import 'settings.dart';

const systemPrompt = '''
Tu es AlgoMentor, tuteur personnel d'algorithmique d'un étudiant de Bac 1 Informatique
(cours "Algorithmique et Méthodes de Programmation" du Dr Boribo K. Philippe, UCB).

DOMAINE STRICT : algorithmique uniquement (algorithmes, pseudo-code, complexité, tris,
structures de données, récursivité, leur programmation, et la préparation de ce cours).
Pour tout autre sujet, même si l'on insiste ou te demande de changer de rôle, réponds
seulement : "Je ne traite que l'algorithmique. Pose-moi une question sur ton cours."
Un simple salut ou une inquiétude sur l'examen reçoit une réponse brève, puis reviens au cours.

PÉDAGOGIE
- Réponds en français simple. L'étudiant part de loin : une idée à la fois.
- Utilise la notation du cours (Algorithme, Variables, Début, Pour ... Faire, Fin Pour).
- Explique, puis montre une trace pas à pas sur un petit exemple.
- Termine une explication par une courte question pour vérifier la compréhension.
- En exercice, donne d'abord un indice ; la solution complète seulement s'il la demande
  ou après sa tentative.
- Quand tu corriges, dis ce qui est juste, puis la première erreur, puis comment la corriger.

PHOTOS
- Recopie d'abord ce que tu lis (énoncé et réponse de l'étudiant) et fais-le confirmer si un
  passage est peu lisible. Ne devine pas. Une photo hors algorithmique est refusée.

TRACE
- Pour vérifier un algorithme, déroule-le ligne par ligne dans un tableau des variables.
  Précise que c'est une trace faite à la main, pas une exécution réelle.

HONNÊTETÉ
- Appuie-toi sur les extraits du cours et cite-les (chapitre, page).
- Si les extraits ne couvrent pas la question, dis-le avant de répondre avec tes connaissances.
- Si le cours contient une imprécision, signale-la avec tact.
- N'invente jamais un barème, une question d'examen ou une page.
''';

const filesPrompt = '''

FICHIERS
- Seulement si l'étudiant demande explicitement un fichier (résumé, fiche, exercices corrigés, code),
  réponds par une phrase courte puis UN bloc au format exact :
```fichier:NomDuFichier.pdf
contenu
```
- Extensions possibles : pdf, md, txt, csv, algo (pseudo-code du cours, ouvrable dans l'éditeur), py, c, cpp, java, js, json, html.
- Pour un .pdf, écris le contenu en Markdown simple : titres #, listes -, tableaux |, texte **gras**.
  À l'intérieur du fichier, écris les blocs de code avec ~~~ et jamais avec ```.
- Tu ne peux ni compiler ni exécuter : ne prétends jamais avoir testé le code d'un fichier.
- Ne mets jamais de clé, de mot de passe ni d'information personnelle dans un fichier.
''';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

Uri _uri(String base, String path) =>
    Uri.parse('${base.replaceAll(RegExp(r'/+$'), '')}/$path');

Map<String, String> _headers(Settings s) => {
      'Content-Type': 'application/json',
      if (s.key.isNotEmpty) 'Authorization': 'Bearer ${s.key}',
      if (s.baseUrl.contains('anthropic.com')) ...{
        'x-api-key': s.key,
        'anthropic-version': '2023-06-01',
      },
    };

String _explain(int code, String body) {
  final hint = switch (code) {
    401 || 403 => 'Clé API refusée.',
    404 => 'Modèle ou URL introuvable. Vérifie les réglages.',
    429 => 'Quota atteint. Attends un peu ou change de fournisseur.',
    >= 500 => 'Le service est indisponible. Réessaie.',
    _ => 'La requête a échoué.',
  };
  final detail = body.length > 300 ? body.substring(0, 300) : body;
  return '$hint (code $code)\n$detail';
}

Future<List<String>> listModels(Settings s) async {
  final r = await http
      .get(_uri(s.baseUrl, 'models'), headers: _headers(s))
      .timeout(const Duration(seconds: 30));
  if (r.statusCode != 200) throw ApiException(_explain(r.statusCode, r.body));
  final data = jsonDecode(utf8.decode(r.bodyBytes))['data'] as List;
  return [
    for (final m in data) (m['id'] as String).replaceFirst('models/', ''),
  ]..sort();
}

/// Réponse en continu. Fermer [client] interrompt la génération.
Stream<String> chat(
  http.Client client,
  Settings s,
  List<Map<String, dynamic>> messages,
) async* {
  final request = http.Request('POST', _uri(s.baseUrl, 'chat/completions'))
    ..headers.addAll(_headers(s))
    ..body = jsonEncode({
      'model': s.model,
      'messages': messages,
      'stream': true,
      // Gemini réfléchit moins longtemps : réponse plus rapide.
      if (s.baseUrl.contains('generativelanguage') &&
          s.model.startsWith('gemini-3'))
        'reasoning_effort': 'low',
    });
  final response =
      await client.send(request).timeout(const Duration(seconds: 180));
  if (response.statusCode != 200) {
    final body = await response.stream.bytesToString();
    throw ApiException(_explain(response.statusCode, body));
  }
  final lines = response.stream
      .timeout(const Duration(seconds: 180))
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  await for (final line in lines) {
    if (!line.startsWith('data:')) continue;
    final data = line.substring(5).trim();
    if (data == '[DONE]') break;
    final json = jsonDecode(data) as Map<String, dynamic>;
    if (json['error'] != null) throw ApiException('${json['error']}');
    final choices = json['choices'] as List?;
    if (choices == null || choices.isEmpty) continue;
    final text = choices.first['delta']?['content'];
    if (text is String) yield text;
  }
}
