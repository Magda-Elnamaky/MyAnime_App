import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthStore extends ChangeNotifier {
  AuthStore._();
  static final AuthStore instance = AuthStore._();
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  static const _accountsKey = 'myanime_accounts';
  static const _currentUserKey = 'myanime_current_user';
  String? currentUser;

  Future<void> initialize() async {
    currentUser = await _prefs.getString(_currentUserKey);
  }

  Future<String> signUp(String username, String password) async {
    final accounts = await _readAccounts();
    if (accounts.containsKey(username)) return 'Username already exists';
    accounts[username] = password;
    await _prefs.setString(_accountsKey, jsonEncode(accounts));
    await _loginUser(username);
    return 'Account created';
  }

  Future<bool> logIn(String username, String password) async {
    final accounts = await _readAccounts();
    if (accounts[username] != password) return false;
    await _loginUser(username);
    return true;
  }

  Future<void> _loginUser(String username) async {
    currentUser = username;
    await _prefs.setString(_currentUserKey, username);
    notifyListeners();
  }

  Future<void> logOut() async {
    currentUser = null;
    await _prefs.remove(_currentUserKey);
    notifyListeners();
  }

  Future<List<String>> getFavourites() async {
    final user = currentUser;
    if (user == null) return [];
    return await _prefs.getStringList(_favKey(user)) ?? [];
  }

  Future<void> toggleFavourite(String id) async {
    final user = currentUser;
    if (user == null) return;
    final ids = await getFavourites();
    if (ids.contains(id)) {
      ids.remove(id);
    } else {
      ids.add(id);
    }
    await _prefs.setStringList(_favKey(user), ids);
    notifyListeners();
  }

  Future<void> removeFavourite(String id) async {
    final user = currentUser;
    if (user == null) return;
    final ids = await getFavourites();
    ids.remove(id);
    await _prefs.setStringList(_favKey(user), ids);
    notifyListeners();
  }

  Future<Map<String, String>> _readAccounts() async {
    final raw = await _prefs.getString(_accountsKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value.toString()));
      }
    } catch (_) {}
    return {};
  }

  String _favKey(String username) => 'myanime_favourites_$username';
}
