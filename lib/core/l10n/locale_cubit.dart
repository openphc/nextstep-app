import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/key_value_store.dart';

/// App language: English or Hindi. The choice is kept across restarts.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._store, Locale initial) : super(initial);

  static const supported = [Locale('en'), Locale('hi')];
  static const _key = 'settings.locale';

  final KeyValueStore _store;

  static Future<Locale> load(KeyValueStore store) async =>
      Locale(await store.read(_key) ?? 'en');

  Future<void> select(Locale locale) async {
    emit(locale);
    await _store.write(_key, locale.languageCode);
  }
}
