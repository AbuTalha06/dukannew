import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/chat_provider.dart';
import 'screens/chat_screen.dart';
import 'services/voice_service.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const DukaanSaathiApp());
}

class DukaanSaathiApp extends StatelessWidget {
  const DukaanSaathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(voiceService: VoiceService()),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Dukaan Saathi',
        theme: AppTheme.darkTheme,
        home: const ChatScreen(),
      ),
    );
  }
}
