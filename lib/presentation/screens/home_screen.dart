import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/model/product_model.dart';
import '../../providers/product_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/state_widgets.dart';
import 'add_edit_screen.dart';
import 'detail_screen.dart';

/// Requirement 2 & 3 & 7 & 9 & 10: Home Screen, Search, Pagination,
/// Pull-to-Refresh, and Responsive UI (single column on mobile, grid on
/// wider / tablet layouts).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadInitial();
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<ProductProvider>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900 ? 3 : (width >= 600 ? 2 : 1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ShopCat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6_outlined),
            tooltip: 'Toggle theme',
            onPressed: () {
              ThemeModeScope.of(context)?.toggle();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEditScreen()),
          );
        },
        child: const Icon(Icons.add_rounded),
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              if (provider.isOffline) const OfflineBanner(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: SearchBarWidget(onChanged: provider.search),
              ),
              if (provider.categories.length > 1)
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: provider.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = provider.categories[index];
                      final selected = cat == provider.selectedCategory;
                      return ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        onSelected: (_) => provider.filterByCategory(cat),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(child: _buildBody(context, provider, crossAxisCount)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(
      BuildContext context, ProductProvider provider, int crossAxisCount) {
    switch (provider.status) {
      case ViewStatus.initial:
      case ViewStatus.loading:
        return const LoadingView();
      case ViewStatus.error:
        return ErrorView(
          message: provider.errorMessage ?? 'Unknown error',
          onRetry: provider.loadInitial,
        );
      case ViewStatus.empty:
        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: ListView(
            children: const [
              SizedBox(height: 120),
              EmptyView(),
            ],
          ),
        );
      case ViewStatus.loaded:
        final items = provider.products;
        return RefreshIndicator(
          onRefresh: provider.refresh,
          child: crossAxisCount == 1
              ? ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: items.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _itemOrLoader(context, provider, items, index),
                )
              : GridView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisExtent: 110,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: items.length + (provider.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= items.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    return _buildCard(context, provider, items[index]);
                  },
                ),
        );
    }
  }

  Widget _itemOrLoader(BuildContext context, ProductProvider provider,
      List<Product> items, int index) {
    if (index >= items.length) {
      if (!provider.hasMore) return const SizedBox.shrink();
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return _buildCard(context, provider, items[index]);
  }

  Widget _buildCard(
      BuildContext context, ProductProvider provider, Product product) {
    return ProductCard(
      product: product,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailScreen(product: product)),
        );
      },
      onFavoriteTap: () => provider.toggleFavorite(product),
    );
  }
}

/// Lightweight InheritedWidget so any screen can flip light/dark mode
/// (bonus requirement: Dark Mode) without adding a second state manager.
class ThemeModeScope extends InheritedWidget {
  final ThemeMode mode;
  final VoidCallback toggle;

  const ThemeModeScope({
    super.key,
    required this.mode,
    required this.toggle,
    required super.child,
  });

  static ThemeModeScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();

  @override
  bool updateShouldNotify(ThemeModeScope oldWidget) => oldWidget.mode != mode;
}
