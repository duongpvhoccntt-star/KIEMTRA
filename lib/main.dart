import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_config.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'screens/chat_screen.dart';
import 'screens/landing_screen.dart';
import 'services/supabase_service.dart';
import 'ui/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SupabaseClient? supabaseClient;
  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
    );
    supabaseClient = Supabase.instance.client;
  }
  runApp(ScholarBotApp(supabaseClient: supabaseClient));
}

class ScholarBotApp extends StatelessWidget {
  const ScholarBotApp({super.key, this.supabaseClient});

  final SupabaseClient? supabaseClient;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(supabaseClient)),
        ChangeNotifierProxyProvider<AuthProvider, ChatProvider>(
          create: (_) => ChatProvider(
            supabaseService: supabaseClient == null
                ? null
                : SupabaseService(supabaseClient!),
          ),
          update: (_, auth, chat) {
            final provider = chat ?? ChatProvider();
            provider.setUser(auth.user?.id);
            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: 'ScholarBot AI - Tư vấn hướng nghiệp',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AppShell(),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _showChat = false;

  void _openChat() => setState(() => _showChat = true);

  void _openSuggestion(String question) {
    setState(() => _showChat = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ChatProvider>().sendMessage(question);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: _showChat
          ? ChatScreen(
              key: const ValueKey('chat'),
              onBack: () => setState(() => _showChat = false),
            )
          : LandingScreen(
              key: const ValueKey('landing'),
              onStart: _openChat,
              onSuggestion: _openSuggestion,
            ),
    );
  }
}
