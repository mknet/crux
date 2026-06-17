import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:weather_flutter/src/rust/frb_generated.dart';

import 'src/core/core.dart';
import 'src/core/types.dart';
import 'src/ui/add_favorite_screen.dart';
import 'src/ui/favorites_screen.dart';
import 'src/ui/home_screen.dart';
import 'src/ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => Core(),
      child: const WeatherApp(),
    ),
  );
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crux Weather',
      theme: weatherTheme(brightness: Brightness.light),
      darkTheme: weatherTheme(brightness: Brightness.dark),
      home: const WeatherShell(),
    );
  }
}

class WeatherShell extends StatelessWidget {
  const WeatherShell({super.key});

  @override
  Widget build(BuildContext context) {
    final workflow = context.watch<Core>().viewModel.workflow;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: switch (workflow) {
        WorkflowViewModelHome() => const HomeScreen(),
        WorkflowViewModelFavorites() => const FavoritesScreen(),
        WorkflowViewModelAddFavorite() => const AddFavoriteScreen(),
      },
    );
  }
}
