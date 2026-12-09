import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_versions.dart';
import '../../domain/entities/course_program.dart';
import '../models/course_option_model.dart';

typedef _SeedState = ({String hash, Set<String> ids});

class LocalCourseOptionDataSource {
  LocalCourseOptionDataSource(
      {required this.preferences, http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final SharedPreferences preferences;
  final http.Client _httpClient;

  static const String _storageKey = 'course_options_json_v3';
  static const String _legacySeedHashKey = 'course_options_seed_hash_v3';
  static const String _assetSeedPath = 'assets/data/professors_seed.json';

  // Las dos bases de Primavera 2027 anteriores al campo program.
  // Sus huellas permiten conservar las secciones que el usuario eliminó.
  static const _legacyComputingNrcs = {
    43727,
    43734,
    43741,
    54007,
    54311,
    54632,
    54679,
    54698,
    56899,
    56903,
    56976,
    56992,
    56997,
    57001,
    57003,
    57014,
    57018,
    62787,
    63091,
  };
  static const _legacySeedNrcs = {
    '1821459850': _legacyComputingNrcs,
    '2013016523': {
      ..._legacyComputingNrcs,
      41240,
      41259,
      41263,
      41269,
      43841,
      43844,
      43848,
      44700,
      44703,
      47898,
      47952,
      47958,
      47966,
      47975,
      48261,
      48268,
      48273,
      48279,
      48283,
      51260,
      51276,
      51278,
      51280,
      51284,
      52245,
      52250,
      52252,
      52257,
    },
  };

  Future<List<CourseOptionModel>> getAll() async {
    final stored = _readStored();
    final previousSeed = _readSeedState(stored);
    final publishedSeed = await _loadPublishedSeed();
    final seedJson = publishedSeed ??
        (!kIsWeb || previousSeed == null
            ? await rootBundle.loadString(_assetSeedPath)
            : null);

    if (seedJson == null) return _decode(stored);

    final hash = _stableHash(seedJson);
    if (previousSeed?.hash == hash) return _decode(stored);

    final seed = _decode(jsonDecode(seedJson));
    final nextSeed = (hash: hash, ids: seed.map((option) => option.id).toSet());
    if (stored == null) {
      await _persist(seed, nextSeed);
      return seed;
    }

    final storedOptions = _decode(stored);
    final options = previousSeed == null
        ? _migratePrograms(storedOptions, seed)
        : _mergeSeed(storedOptions, seed, previousSeed.ids);
    await _persist(options, nextSeed);
    return options;
  }

  Future<List<CourseOptionModel>> reloadFromPublishedSeed() async {
    final seedJson = await _loadPublishedSeed() ??
        await rootBundle.loadString(_assetSeedPath);
    final options = _decode(jsonDecode(seedJson));
    await _persist(options, (
      hash: _stableHash(seedJson),
      ids: options.map((option) => option.id).toSet(),
    ));
    return options;
  }

  Future<void> saveAll(List<CourseOptionModel> options) async {
    await _persist(options, _readSeedState(_readStored()));
  }

  Object? _readStored() {
    final source = preferences.getString(_storageKey);
    return source == null ? null : jsonDecode(source);
  }

  _SeedState? _readSeedState(Object? stored) {
    if (stored is! Map<String, dynamic>) return null;
    final hash = stored['seedHash'];
    final ids = stored['seedIds'];
    if (hash is! String || ids is! List<dynamic>) return null;
    return (hash: hash, ids: ids.cast<String>().toSet());
  }

  Future<void> _persist(
    List<CourseOptionModel> options,
    _SeedState? seedState,
  ) async {
    final items = options.map((option) => option.toJson()).toList();
    final data = seedState == null
        ? items
        : {
            'options': items,
            'seedHash': seedState.hash,
            'seedIds': seedState.ids.toList(),
          };
    await preferences.setString(_storageKey, jsonEncode(data));
  }

  List<CourseOptionModel> _migratePrograms(
    List<CourseOptionModel> stored,
    List<CourseOptionModel> seed,
  ) {
    final legacyHash = preferences.getString(_legacySeedHashKey);
    final legacyNrcs = _legacySeedNrcs[legacyHash] ?? const <int>{};
    final programsById = {for (final option in seed) option.id: option.program};
    final storedIds = stored.map((option) => option.id).toSet();

    return [
      for (final option in stored)
        if (option.program == CourseProgram.unassigned &&
            programsById.containsKey(option.id))
          CourseOptionModel.fromEntity(option, program: programsById[option.id])
        else
          option,
      for (final option in seed)
        if (!storedIds.contains(option.id) &&
            !legacyNrcs.contains(int.tryParse(option.nrc)))
          option,
    ];
  }

  List<CourseOptionModel> _mergeSeed(
    List<CourseOptionModel> stored,
    List<CourseOptionModel> seed,
    Set<String> previousIds,
  ) {
    final seedById = {for (final option in seed) option.id: option};
    final storedIds = stored.map((option) => option.id).toSet();
    return [
      for (final option in stored)
        if (seedById.containsKey(option.id) || !previousIds.contains(option.id))
          seedById[option.id] ?? option,
      for (final option in seed)
        if (!previousIds.contains(option.id) && !storedIds.contains(option.id))
          option,
    ];
  }

  Future<String?> _loadPublishedSeed() async {
    if (!kIsWeb) return null;

    try {
      final uri = Uri.base.resolve(
        '${AppVersions.seedFilePath}?v=${Uri.encodeQueryComponent(AppVersions.seedDataVersion)}&t=${DateTime.now().millisecondsSinceEpoch}',
      );

      final response = await _httpClient.get(
        uri,
        headers: const {
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
          'Expires': '0',
        },
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = utf8.decode(response.bodyBytes);
        if (!_legacySeedNrcs.containsKey(_stableHash(json))) return json;
      }
    } catch (_) {
      // El archivo puede no estar disponible sin conexión.
    }
    return null;
  }

  List<CourseOptionModel> _decode(Object? decoded) {
    final List<dynamic> items;

    if (decoded is List<dynamic>) {
      items = decoded;
    } else if (decoded is Map<String, dynamic>) {
      final value =
          decoded['items'] ?? decoded['options'] ?? decoded['courses'];
      if (value is! List<dynamic>) {
        throw const FormatException(
          'El JSON debe ser una lista o un objeto con items/options/courses.',
        );
      }
      items = value;
    } else {
      throw const FormatException('El JSON no tiene un formato válido.');
    }

    return items
        .map((item) => CourseOptionModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  String _stableHash(String input) {
    var hash = 5381;
    for (final codeUnit in input.codeUnits) {
      hash = ((hash << 5) + hash) ^ codeUnit;
    }
    return hash.toUnsigned(32).toString();
  }
}
