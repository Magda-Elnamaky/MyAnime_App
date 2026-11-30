import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'auth_store.dart';

class AppDrawer extends StatelessWidget {
  final String selected;
  const AppDrawer({super.key, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.movie, size: 42),
                const SizedBox(height: 8),
                const Text('MyAnime', style: TextStyle(fontSize: 22)),
                Text(AuthStore.instance.currentUser ?? ''),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            selected: selected == 'home',
            onTap: () => context.go('/home'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Favourites'),
            selected: selected == 'fav',
            onTap: () => context.go('/fav'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () async {
              await AuthStore.instance.logOut();
              if (!context.mounted) return;
              context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
