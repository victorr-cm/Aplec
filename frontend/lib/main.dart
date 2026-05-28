import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aplec/screens/login_screen.dart';
import 'package:aplec/screens/register_screen.dart';
import 'package:aplec/screens/forgot_password_screen.dart';
import 'package:aplec/screens/reset_password_screen.dart';
import 'package:aplec/screens/main_screen.dart';
import 'package:aplec/screens/location_permission_screen.dart';
import 'package:aplec/screens/swipe_feed/swipe_feed_screen.dart';
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/providers/auth_provider.dart';
import 'package:aplec/providers/saved_events_provider.dart';
import 'package:aplec/providers/notification_provider.dart';
import 'package:aplec/providers/swipe_provider.dart';
import 'package:aplec/providers/badge_provider.dart';
import 'package:aplec/providers/ranking_provider.dart';
import 'package:aplec/providers/chat_provider.dart';
import 'package:aplec/providers/locale_provider.dart';
import 'package:aplec/providers/proximos_events_provider.dart';
import 'package:aplec/providers/historial_events_provider.dart';
import 'package:aplec/utils/constants.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'gen_l10n/app_localizations.dart';

class _DevHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (cert, host, port) => true;
  }
}

Future<void> main() async {
  if (kDebugMode) HttpOverrides.global = _DevHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  if (!kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    try {
      final token = await messaging.getToken();
      debugPrint('FCM Token: $token');
    } catch (e) {
      // El simulador de iOS no soporta APNS; ignoramos el error en desarrollo
      debugPrint('FCM Token no disponible: $e');
    }
  }

  final localeProvider = LocaleProvider();
  await localeProvider.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EventProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SavedEventsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => SwipeProvider()),
        ChangeNotifierProvider(create: (_) => BadgeProvider()),
        ChangeNotifierProvider(create: (_) => RankingProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => ProximosEventsProvider()),
        ChangeNotifierProvider(create: (_) => HistorialEventsProvider()),
        ChangeNotifierProvider.value(value: localeProvider),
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
          if (chatProvider.currentEventoId != eventoId) {
            chatProvider.incrementUnreadCount(eventoId);
          }
        }
      }

      if (data['type'] == 'solicitud_aceptada') {
        final titulo = data['evento_titulo']?.toString() ?? '';
        final notifProvider = Provider.of<NotificationProvider>(
          context,
          listen: false,
        );
        notifProvider.fetchNotifications();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              'Has sido aceptado/a en $titulo. Ya puedes ver tu entrada en Próximos.',
            ),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(12),
          ),
        );
      }

      if (data['type'] == 'solicitud_rechazada') {
        final titulo = data['evento_titulo']?.toString() ?? '';
        final notifProvider = Provider.of<NotificationProvider>(
          context,
          listen: false,
        );
        notifProvider.fetchNotifications();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text('Tu solicitud para $titulo no fue aceptada.'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(12),
          ),
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final data = message.data;
      if (data['type'] == 'chat_message') {
        // Navigation handled elsewhere.
      }
      if (data['type'] == 'solicitud_aceptada') {
        // Navigate to ProximosEventsScreen — user should see their ticket.
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/home', (route) => false);
      }
      if (data['type'] == 'solicitud_rechazada') {
        // Navigate to HomeScreen.
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/home', (route) => false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      locale: context.watch<LocaleProvider>().locale,
      supportedLocales: const [Locale('ca'), Locale('es'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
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
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/reset-password': (context) {
          final email = ModalRoute.of(context)!.settings.arguments as String?;
          return ResetPasswordScreen(email: email ?? '');
        },
        '/location_permission': (context) => const LocationPermissionScreen(),
        '/home': (context) => const MainScreen(),
        '/swipe-feed': (context) => const SwipeFeedScreen(),
      },
    );
  }
}
