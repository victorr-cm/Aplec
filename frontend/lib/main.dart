import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aplec/screens/login_screen.dart';
import 'package:aplec/screens/register_screen.dart';
import 'package:aplec/screens/main_screen.dart';
import 'package:aplec/screens/location_permission_screen.dart';
import 'package:aplec/screens/swipe_feed/swipe_feed_screen.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/providers/notification_provider.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'package:aplec/providers/chat_provider.dart';
import 'package:aplec/utils/constants.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  //inicializar firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  //solicitar permisos de notificaciones y obtener el token
  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission();
  try {
    final token = await messaging.getToken();
    debugPrint('FCM Token: $token');
  } catch (e) {
    // El simulador de iOS no soporta APNS; ignoramos el error en desarrollo
    debugPrint('FCM Token no disponible: $e');
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EventProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SavedEventsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => SwipeProvider()),
        ChangeNotifierProvider(create: (_) => BadgeProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
      ],
      child: const AplecApp(),
    ),
  );
}

class AplecApp extends StatefulWidget {
  const AplecApp({super.key});

  @override
  State<AplecApp> createState() => _AplecAppState();
}

class _AplecAppState extends State<AplecApp> {
  @override
  void initState() {
    super.initState();
    _setupFirebaseMessaging();
  }

  void _setupFirebaseMessaging() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final data = message.data;
      if (data['type'] == 'chat_message') {
        final eventoId = int.tryParse(data['evento_id']?.toString() ?? '');
        if (eventoId != null) {
          final chatProvider = Provider.of<ChatProvider>(
            context,
            listen: false,
          );
          // If we are not in this chat, increment unread count
          if (chatProvider.currentEventoId != eventoId) {
            chatProvider.incrementUnreadCount(eventoId);
          }
        }
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final data = message.data;
      if (data['type'] == 'chat_message') {
        // In a real app, you would navigate here.
        // For now, it will at least update the badge when they open the app.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.surface,
        ),
        textTheme: GoogleFonts.outfitTextTheme(Theme.of(context).textTheme),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.background,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: GoogleFonts.outfit(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: const IconThemeData(color: Colors.black),
        ),
      ),
      initialRoute: context.watch<AuthProvider>().isAuthenticated
          ? '/location_permission'
          : '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/location_permission': (context) => const LocationPermissionScreen(),
        '/home': (context) => const MainScreen(),
        '/swipe-feed': (context) => const SwipeFeedScreen(),
      },
    );
  }
}
