import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'data/datasource/local_datasource.dart';
import 'data/datasource/remote_datasource.dart';
import 'data/repository/product_repository.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/splash_screen.dart';
import 'providers/product_provider.dart';
import 'services/connectivity_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final localDataSource = LocalDataSource();
  await localDataSource.init();

  final repository = ProductRepository(
    remote: RemoteDataSource(),
    local: localDataSource,
  );

  runApp(MyApp(repository: repository));
}

class MyApp extends StatefulWidget {
  final ProductRepository repository;

  const MyApp({super.key, required this.repository});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ProductProvider(
        repository: widget.repository,
        connectivity: ConnectivityService(),
      ),
      child: Builder(
        builder: (context) {
          return ThemeModeScope(
            mode: _themeMode,
            toggle: _toggleTheme,
            child: MaterialApp(
              title: 'ShopCat - Flutter CRUD Assignment',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: _themeMode,
              home: const SplashScreen(),
            ),
          );
        },
      ),
    );
  }
}
