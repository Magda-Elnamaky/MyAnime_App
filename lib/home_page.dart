import 'dart:async';

import 'package:flutter/material.dart';
import 'package:myanime_1/anime.dart';
import 'package:myanime_1/anime_card.dart' show AnimeCard;
import 'package:myanime_1/anime_service.dart';
import 'package:myanime_1/api_exception.dart';
import 'package:myanime_1/app_drawer.dart';
import 'package:myanime_1/auth_store.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  final List<Anime> _animes = [];

  Set<String> _favouriteIds = {};

  Timer? _debounce;

  int _offset = 0;

  bool _loading = false;
  bool _hasNext = true;
  bool _initialError = false;
  bool _upcoming = true;
  bool _pendingReset = false;

  int? _totalCount;

  String _error = '';

  @override
  void initState() {
    super.initState();

    debugPrint('Home: initState');

    _loadFavourites();
    _loadPage(reset: true);

    _scrollController.addListener(_onScroll);
  }

  // Load the logged-in user's favourites.
  Future<void> _loadFavourites() async {
    final ids = await AuthStore.instance.getFavourites();

    if (!mounted) return;

    setState(() {
      _favouriteIds = ids.toSet();
    });
  }

  // Detect when the user scrolls near the bottom.
  void _onScroll() {
    if (!_scrollController.hasClients || _loading || !_hasNext) {
      return;
    }

    if (_scrollController.position.pixels + 250 >=
        _scrollController.position.maxScrollExtent) {
      _loadPage();
    }
  }

  // Load anime from the API.
  Future<void> _loadPage({bool reset = false}) async {
    if (_loading) {
      if (reset) {
        _pendingReset = true;
      }
      return;
    }

    if (!reset && !_hasNext) return;

    setState(() {
      _loading = true;
      _error = '';

      if (reset) {
        _animes.clear();
        _offset = 0;
        _hasNext = true;
        _totalCount = null;
        _initialError = false;
      }
    });

    try {
      final page = await AnimeService.getAnime(
        offset: reset ? 0 : _offset,
        search: _searchController.text,
        upcoming: _upcoming,
      );

      if (!mounted) return;

      setState(() {
        if (reset) {
          _animes.clear();
        }

        _animes.addAll(page.items);

        _offset += 20;

        _hasNext = page.hasNext;
        _totalCount = page.count;

        _initialError = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message;
        _initialError = _animes.isEmpty;
      });

      if (!reset) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _loadPage(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });

        if (_pendingReset) {
          _pendingReset = false;
          _loadPage(reset: true);
        }
      }
    }
  }

  // Search with a small delay to avoid unnecessary requests.
  void _onSearchChanged(String value) {
    _debounce?.cancel();

    _debounce = Timer(
      const Duration(milliseconds: 450),
      () {
        if (mounted) {
          _loadPage(reset: true);
        }
      },
    );
  }

  // Add or remove an anime from favourites.
  Future<void> _toggleFavourite(Anime anime) async {
    await AuthStore.instance.toggleFavourite(anime.id);

    if (!mounted) return;

    setState(() {
      if (_favouriteIds.contains(anime.id)) {
        _favouriteIds.remove(anime.id);
      } else {
        _favouriteIds.add(anime.id);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();

    _scrollController.dispose();
    _searchController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final noResults =
        !_loading && _totalCount == 0 && _animes.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MyAnime'),
        actions: [
          PopupMenuButton<bool>(
            tooltip: 'Anime status',
            initialValue: _upcoming,
            onSelected: (value) {
              setState(() {
                _upcoming = value;
              });

              _loadPage(reset: true);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: false,
                child: Text('All anime'),
              ),
              PopupMenuItem(
                value: true,
                child: Text('Upcoming anime'),
              ),
            ],
            icon: const Icon(Icons.filter_list),
          ),
        ],
      ),

      drawer: const AppDrawer(selected: 'home'),

      body: Column(
        children: [
          // Search field.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search anime...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _debounce?.cancel();
                    _searchController.clear();
                    _loadPage(reset: true);
                  },
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),

          // Anime grid.
          Expanded(
            child: _animes.isEmpty && _loading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _animes.isEmpty && _initialError
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () {
                                _loadPage(reset: true);
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : noResults
                        ? Center(
                            child: Text(
                              'No results for "${_searchController.text}"',
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () {
                              return _loadPage(reset: true);
                            },
                            child: GridView.builder(
                              controller: _scrollController,
                              physics:
                                  const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(8),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount:
                                    MediaQuery.sizeOf(context).width > 900
                                        ? 5
                                        : MediaQuery.sizeOf(context).width >
                                                600
                                            ? 4
                                            : 2,
                                childAspectRatio: 0.62,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                              itemCount: _animes.length +
                                  (_loading && _hasNext ? 1 : 0),
                              itemBuilder: (context, index) {
                                // Bottom loading indicator.
                                if (index >= _animes.length) {
                                  return const Center(
                                    child: SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                }

                                final anime = _animes[index];

                                return AnimeCard(
                                  anime: anime,
                                  isFavorite:
                                      _favouriteIds.contains(anime.id),
                                  onFavoriteTap: () {
                                    _toggleFavourite(anime);
                                  },
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}