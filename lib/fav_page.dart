import 'package:flutter/material.dart';

import 'package:myanime_1/anime.dart';
import 'package:myanime_1/anime_card.dart' show AnimeCard;
import 'package:myanime_1/anime_service.dart';
import 'package:myanime_1/api_exception.dart';
import 'package:myanime_1/app_drawer.dart';
import 'package:myanime_1/auth_store.dart';

class FavPage extends StatefulWidget {
  const FavPage({super.key});

  @override
  State<FavPage> createState() => _FavPageState();
}

class _FavPageState extends State<FavPage> {
  List<Anime> _animes = [];

  bool _loading = true;

  String _error = '';

  @override
  void initState() {
    super.initState();

    _loadFavourites();
  }

  // Load favourite anime from storage and API.
  Future<void> _loadFavourites() async {
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final ids = await AuthStore.instance.getFavourites();

      if (!mounted) return;

      if (ids.isEmpty) {
        setState(() {
          _animes = [];
          _loading = false;
        });

        return;
      }

      // Fetch all favourite anime using their IDs.
      final items = await AnimeService.getByIds(ids);

      if (!mounted) return;

      setState(() {
        _animes = items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  // Remove anime from favourites.
  Future<void> _remove(Anime anime) async {
    setState(() {
      _animes.removeWhere((item) => item.id == anime.id);
    });

    await AuthStore.instance.removeFavourite(anime.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourites'),
      ),

      drawer: const AppDrawer(selected: 'fav'),

      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _error.isNotEmpty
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
                        onPressed: _loadFavourites,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _animes.isEmpty
                  ? const Center(
                      child: Text('No favourites yet'),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            MediaQuery.sizeOf(context).width > 900
                                ? 5
                                : MediaQuery.sizeOf(context).width > 600
                                    ? 4
                                    : 2,
                        childAspectRatio: 0.62,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: _animes.length,
                      itemBuilder: (context, index) {
                        final anime = _animes[index];

                        return AnimeCard(
                          anime: anime,
                          isFavorite: true,
                          onFavoriteTap: () {
                            _remove(anime);
                          },
                        );
                      },
                    ),
    );
  }
}