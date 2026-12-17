import 'package:flutter/material.dart';

const _colors = {
  'Gemini': Color(0xFF3B6FD8),
  'Claude': Color(0xFFB5603F),
  'ChatGPT': Color(0xFF1F7A62),
  'Groq': Color(0xFFD2452F),
  'xAI': Color(0xFF222222),
  'Meta': Color(0xFF1565C0),
  'DeepSeek': Color(0xFF4655C9),
  'Mistral': Color(0xFFE06A00),
  'OpenRouter': Color(0xFF6B4FB3),
};

/// Logo du fournisseur s'il est dans assets/providers/, sinon son initiale.
class ProviderBadge extends StatelessWidget {
  const ProviderBadge(this.name, {super.key, this.size = 28});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: Image.asset(
          'assets/providers/${name.toLowerCase()}.png',
          width: size,
          height: size,
          errorBuilder: (_, __, ___) => Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            color: _colors[name] ?? const Color(0xFF7C766C),
            child: Text(name.substring(0, 1),
                style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.5,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      );
}
