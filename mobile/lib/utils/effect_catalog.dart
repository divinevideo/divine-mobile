// ABOUTME: The catalog of looks, effect mixes and shader effects Divine publishes
// ABOUTME: without an app release (#12572, #12855, #12856), and its files' folder.

import 'dart:io';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:openvine/config/app_config.dart';
import 'package:openvine/services/video_editor/shader_effect_check.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The app's effect catalog, shared by the video editor and every export, so
/// a file one of them loads is there for the other.
EffectCatalogRepository get openVineEffectCatalog =>
    debugEffectCatalog ?? _effectCatalog;

/// Replaces [openVineEffectCatalog] in tests; reset it to `null` in
/// `tearDown`.
@visibleForTesting
EffectCatalogRepository? debugEffectCatalog;

final _effectCatalog = EffectCatalogRepository(
  client: EffectCatalogClient(
    baseUrl: AppConfig.effectCatalogUrl,
    httpClient: http.Client(),
  ),
  trustedKeys: AppConfig.effectCatalogUrl.isEmpty
      ? const {}
      : AppConfig.effectCatalogKeys,
  tablesDirectory: _directory,
  platform: Platform.operatingSystem,
);

/// Tells which loaded shader effects this device can draw, shared like
/// [openVineEffectCatalog].
ShaderEffectCheck get openVineShaderCheck => debugShaderCheck ?? _shaderCheck;

/// Replaces [openVineShaderCheck] in tests; reset it to `null` in `tearDown`.
@visibleForTesting
ShaderEffectCheck? debugShaderCheck;

final _shaderCheck = ShaderEffectCheck(directory: _directory);

Future<Directory> _directory() async =>
    Directory(lookTablesPath(await getApplicationSupportDirectory()));

/// The folder the color tables and the shader texts are kept in.
///
/// Clearing the cache keeps it: a draft with one of these effects opens and
/// exports offline only while its file is here, and 200 tables come to about
/// 4 MB.
String lookTablesPath(Directory appSupportDir) =>
    p.join(appSupportDir.path, 'looks');
