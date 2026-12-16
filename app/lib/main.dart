import 'package:flutter/material.dart';
import 'services/api.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.instance.loadSession();
  runApp(const A1LeadsApp());
}

class A1LeadsApp extends StatefulWidget {
  const A1LeadsApp({super.key});
  @override
  State<A1LeadsApp> createState() => _A1LeadsAppState();
}

class _A1LeadsAppState extends State<A1LeadsApp> {
  final _navKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    Api.instance.onLoggedOut = () {
      _navKey.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    };
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A1 Expo Leads',
      navigatorKey: _navKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Api.instance.token == null ? const LoginScreen() : const HomeScreen(),
    );
  }
}
