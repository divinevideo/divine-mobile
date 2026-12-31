// ABOUTME: The catalog of color looks and effect mixes Divine publishes without
// ABOUTME: an app release (#12572, #12855), and the folder of the color tables.

import 'dart:io';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:openvine/config/app_config.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// The app's effect catalog, shared by the video editor and every export, so
/// a table one of them loads is there for the other.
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
  tablesDirectory: () async =>
      Directory(lookTablesPath(await getApplicationSupportDirectory())),
);

/// The folder the color tables are kept in.
///
/// Clearing the cache keeps it: a draft with a look opens and exports offline
/// only while its table is here, and 200 of them come to about 4 MB.
String lookTablesPath(Directory appSupportDir) =>
    p.join(appSupportDir.path, 'looks');
