import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/core.dart';
import '../core/types.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<Core>().update(EventFavorites(FavoritesEventRestore()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final core = context.watch<Core>();
    final vm = core.viewModel;

    if (vm.workflow is! WorkflowViewModelFavorites) {
      return const SizedBox.shrink();
    }
    final favVm = vm.workflow as WorkflowViewModelFavorites;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              core.update(EventNavigate(WorkflowHome())),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () =>
                core.update(EventNavigate(WorkflowAddFavorite())),
          ),
        ],
      ),
      body: favVm.favorites.isEmpty
          ? const Center(child: Text('No favorites yet'))
          : Stack(
              children: [
                ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: favVm.favorites.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, i) =>
                      _favoriteCard(context, core, favVm.favorites[i]),
                ),
                if (favVm.deleteConfirmation != null)
                  _deleteDialog(context, core),
              ],
            ),
    );
  }

  Widget _favoriteCard(BuildContext ctx, Core core, FavoriteView fav) {
    final theme = Theme.of(ctx);
    return Card(
      child: ListTile(
        title: Text(fav.name, style: theme.textTheme.titleMedium),
        trailing: IconButton(
          icon: Icon(Icons.delete_outlined, color: theme.colorScheme.error),
          onPressed: () => core.update(
              EventFavorites(FavoritesEventDeletePressed(fav.location))),
        ),
        onTap: () => core.update(EventNavigate(WorkflowHome())),
      ),
    );
  }

  Widget _deleteDialog(BuildContext ctx, Core core) {
    return AlertDialog(
      title: const Text('Delete Favorite?'),
      actions: [
        OutlinedButton(
          onPressed: () =>
              core.update(EventFavorites(FavoritesEventDeleteCancelled())),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () =>
              core.update(EventFavorites(FavoritesEventDeleteConfirmed())),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}
