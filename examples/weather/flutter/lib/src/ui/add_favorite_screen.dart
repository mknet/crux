import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/core.dart';
import '../core/types.dart';

class AddFavoriteScreen extends StatefulWidget {
  const AddFavoriteScreen({super.key});

  @override
  State<AddFavoriteScreen> createState() => _AddFavoriteScreenState();
}

class _AddFavoriteScreenState extends State<AddFavoriteScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final core = context.watch<Core>();
    final vm = core.viewModel;

    if (vm.workflow is! WorkflowViewModelAddFavorite) {
      return const SizedBox.shrink();
    }
    final addVm = vm.workflow as WorkflowViewModelAddFavorite;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Favorite'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () =>
              core.update(EventFavorites(FavoritesEventCancel())),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Search location...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {});
                if (value.isNotEmpty) {
                  core.update(
                      EventFavorites(FavoritesEventSearch(value)));
                }
              },
            ),
          ),
          Expanded(
            child: _resultsBody(context, core, addVm),
          ),
        ],
      ),
    );
  }

  Widget _resultsBody(
      BuildContext ctx, Core core, WorkflowViewModelAddFavorite vm) {
    final isSearching = _controller.text.isNotEmpty;

    if (!isSearching) {
      return const Center(child: Text('Enter a location to search'));
    }

    if (vm.searchResults == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Searching...'),
          ],
        ),
      );
    }

    if (vm.searchResults!.isEmpty) {
      return const Center(child: Text('No results found'));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: vm.searchResults!.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _resultCard(ctx, core, vm.searchResults![i]),
    );
  }

  Widget _resultCard(BuildContext ctx, Core core, GeocodingResponse result) {
    final theme = Theme.of(ctx);
    final subtitle = result.state != null
        ? '${result.state}, ${result.country}'
        : result.country ?? '';

    return Card(
      child: ListTile(
        title: Text(result.name, style: theme.textTheme.titleMedium),
        subtitle: Text(subtitle,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        onTap: () =>
            core.update(EventFavorites(FavoritesEventSubmit(result))),
      ),
    );
  }
}
