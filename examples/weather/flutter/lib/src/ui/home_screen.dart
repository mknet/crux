import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/core.dart';
import '../core/types.dart';
import 'weather_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<Core>().update(EventHome(WeatherEventShow()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final core = context.watch<Core>();
    final vm = core.viewModel;

    if (vm.workflow is! WorkflowViewModelHome) {
      return const SizedBox.shrink();
    }
    final home = vm.workflow as WorkflowViewModelHome;

    final pages = _buildPages(home);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.star_outlined),
            onPressed: () => core.update(EventNavigate(
                WorkflowFavorites(FavoritesStateIdle()))),
          ),
        ],
      ),
      body: pages.length <= 1
          ? _singlePage(pages)
          : _pagedView(pages),
    );
  }

  List<Widget> _buildPages(WorkflowViewModelHome home) {
    final pages = <Widget>[];

    if (home.weatherData.cod == 200) {
      pages.add(WeatherCard(data: home.weatherData));
    } else {
      pages.add(_loadingCard());
    }

    for (final fav in home.favorites) {
      if (fav.current != null) {
        pages.add(WeatherCard(data: fav.current!));
      } else {
        pages.add(_loadingCard());
      }
    }

    return pages;
  }

  Widget _singlePage(List<Widget> pages) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: pages.firstOrNull ?? _loadingCard(),
      ),
    );
  }

  Widget _pagedView(List<Widget> pages) {
    return PageView.builder(
      itemCount: pages.length,
      itemBuilder: (_, i) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: pages[i],
      ),
    );
  }

  Widget _loadingCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading weather data…'),
          ],
        ),
      ),
    );
  }
}
