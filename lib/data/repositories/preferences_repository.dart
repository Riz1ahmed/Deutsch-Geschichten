import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:deutsch_geschichten/data/models/user_data.dart';

class PreferencesRepository {
  static const _key = 'user_data_v1';

  Future<UserData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final source = preferences.getString(_key);
    return source == null
        ? const UserData()
        : UserData.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  Future<void> save(UserData data) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(_key, jsonEncode(data))) {
      throw StateError('The preferences could not be saved.');
    }
  }
}
