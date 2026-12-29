import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/settings_search/settings_search_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';

void main() {
  group('Settings search catalog', () {
    test(
      'every descriptor uses a live Settings label and an existing typed route',
      () {
        final files = Directory('lib/screens')
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (file) =>
                  file.path.endsWith('.dart') &&
                  !file.path.contains('/search/'),
            );
        final sources = files.map((file) => file.readAsStringSync()).join('\n');
        for (final item in SettingsSearchItem.values) {
          expect(
            sources
                .replaceAll(RegExp(r'\s+'), '')
                .contains('SettingsSearchItem.${item.name}'),
            isTrue,
            reason: item.name,
          );
          final uri = Uri.parse(item.location);
          expect(uri.path, startsWith('/'), reason: item.name);
          expect(uri.hasFragment, isFalse);
          if (uri.queryParameters.containsKey('setting')) {
            // A control result must have an actual destination anchor, not just a route.
            expect(
              sources
                  .replaceAll(RegExp(r'\s+'), '')
                  .contains('id:SettingsSearchItem.${item.name}.name'),
              isTrue,
              reason: item.name,
            );
            expect(uri.queryParameters['setting'], item.name);
          }
        }
      },
    );

    test(
      'Appearance matches translated theme synonyms with or without accents',
      () async {
        final cubit = SettingsSearchCubit();
        addTearDown(cubit.close);
        for (final locale in [const Locale('en'), const Locale('fr')]) {
          final l10n = lookupAppLocalizations(locale);
          cubit
            ..updateEntries([
              SettingsSearchItem.appearanceSettingsTitle.entry(l10n),
            ])
            ..search('theme');
          expect(
            cubit.state.results.single.id,
            SettingsSearchItem.appearanceSettingsTitle.name,
          );
        }
      },
    );

    test('Text size is found by the words people use for it', () {
      final cubit = SettingsSearchCubit();
      addTearDown(cubit.close);
      const item = SettingsSearchItem.appearanceSettingsTextSize;
      for (final (locale, queries) in [
        (const Locale('en'), ['text size', 'font', 'zoom']),
        (const Locale('de'), ['Schriftgröße', 'Zoom']),
      ]) {
        cubit.updateEntries([item.entry(lookupAppLocalizations(locale))]);
        for (final query in queries) {
          cubit.search(query);
          expect(cubit.state.results.single.id, item.name, reason: query);
        }
      }
    });

    test('search finds the typing indicators switch under Privacy', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final cubit = SettingsSearchCubit();
      addTearDown(cubit.close);
      cubit
        ..updateEntries([
          SettingsSearchItem.privacySettingsTypingIndicators.entry(l10n),
          SettingsSearchItem.privacySettingsShareUsage.entry(l10n),
        ])
        ..search(l10n.privacySettingsTypingIndicators);

      final result = cubit.state.results.single;
      expect(
        result.id,
        SettingsSearchItem.privacySettingsTypingIndicators.name,
      );
      expect(result.title, l10n.privacySettingsTypingIndicators);
      expect(result.breadcrumb, l10n.settingsPrivacySafetyTitle);
      expect(
        SettingsSearchItem.privacySettingsTypingIndicators.location,
        contains(
          'setting=${SettingsSearchItem.privacySettingsTypingIndicators.name}',
        ),
      );
    });

    test('search finds the post Live Activity switch under Notifications', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      const item = SettingsSearchItem.notificationSettingsLiveActivity;
      final cubit = SettingsSearchCubit();
      addTearDown(cubit.close);
      cubit
        ..updateEntries([item.entry(l10n)])
        ..search(l10n.notificationSettingsLiveActivityTitle);

      final result = cubit.state.results.single;
      expect(result.id, item.name);
      expect(result.breadcrumb, l10n.settingsNotifications);
      final location = Uri.parse(item.location);
      expect(location.path, SettingsSearchItem.settingsNotifications.location);
      expect(location.queryParameters['setting'], item.name);
    });

    test('search finds the delivery choice by either mode name', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final cubit = SettingsSearchCubit();
      addTearDown(cubit.close);
      cubit.updateEntries([
        SettingsSearchItem.notificationSettingsDelivery.entry(l10n),
        SettingsSearchItem.notificationSettingsLikes.entry(l10n),
      ]);

      for (final mode in [
        l10n.notificationSettingsDeliveryInstant,
        l10n.notificationSettingsDeliverySummarized,
      ]) {
        cubit.search(mode);
        final result = cubit.state.results.single;
        expect(
          result.id,
          SettingsSearchItem.notificationSettingsDelivery.name,
          reason: mode,
        );
        expect(result.breadcrumb, l10n.settingsNotifications, reason: mode);
      }
      expect(
        SettingsSearchItem.notificationSettingsDelivery.location,
        contains(
          'setting=${SettingsSearchItem.notificationSettingsDelivery.name}',
        ),
      );
    });

    test('settings tiles cannot add an independent title outside the catalog', () {
      // These screens compose the primary Settings categories and their inline
      // controls. Dynamic account/content rows and deeper editors are excluded.
      const paths = [
        'lib/screens/settings/settings_categories_screen.dart',
        'lib/screens/settings/general_settings_screen.dart',
        'lib/screens/settings/content_preferences_screen.dart',
        'lib/screens/settings/account_content_labels_tile.dart',
        'lib/screens/settings/appearance_settings_screen.dart',
        'lib/screens/settings/mirror_front_camera_setting.dart',
        'lib/screens/settings/recording_gallery_backup_setting.dart',
        'lib/screens/settings/remix_setting.dart',
        'lib/screens/settings/privacy_settings_screen.dart',
        'lib/screens/settings/nostr_settings_screen.dart',
        'lib/screens/settings/legal_screen.dart',
        'lib/screens/notification_settings_screen.dart',
        'lib/screens/safety_settings_screen.dart',
      ];
      final missing = <String>[];
      for (final path in paths) {
        final visitor = _SettingsTitleVisitor();
        parseFile(
          path: File(path).absolute.path,
          featureSet: FeatureSet.latestLanguageVersion(),
        ).unit.accept(visitor);
        missing.addAll(visitor.missing.map((title) => '$path: $title'));
      }
      expect(
        missing,
        isEmpty,
        reason:
            'Add new setting labels and destinations to SettingsSearchItem.',
      );
    });

    test('labels and breadcrumbs resolve in every shipped locale', () {
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(Locale(locale.languageCode));
        for (final item in SettingsSearchItem.values) {
          expect(
            item.entry(l10n).title,
            isNotEmpty,
            reason: '${locale.languageCode}: ${item.name}',
          );
          expect(item.entry(l10n).breadcrumb, isNotEmpty);
        }
      }
    });
  });
}

class _SettingsTitleVisitor extends RecursiveAstVisitor<void> {
  final missing = <String>[];
  static const _tiles = {
    'DivineListTile',
    'DivineSwitchTile',
    'DivineCheckboxTile',
    'DivineSelectableRow',
    'ListTile',
    '_ModeTile',
    '_NotificationCard',
    '_ActionCard',
  };

  void _check(String name, ArgumentList arguments) {
    if (!_tiles.contains(name)) return;
    for (final argument in arguments.arguments.whereType<NamedArgument>()) {
      if (argument.name.lexeme != 'title') continue;
      final title = argument.argumentExpression.toSource();
      if (title.contains('SettingsSearchItem.')) continue;
      // These translation controls exist only on the legacy Content Preferences
      // route. Divine moderation is fixed policy, rather than an editable setting.
      if (title.contains('l10n.contentPreferencesSubtitleLanguage') ||
          title.contains('l10n.contentPreferencesSubtitleKeepOriginal') ||
          title == 'context.l10n.safetySettingsDivine') {
        continue;
      }
      // The sizes are the choices of one setting, which search finds as a whole
      // under its own title, Text size.
      if (title.contains('l10n.appearanceSettingsTextSizeSmall')) continue;
      if (RegExp(r'\bl10n\s*\.').hasMatch(title)) missing.add(title);
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _check(node.methodName.name, node.argumentList);
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _check(node.constructorName.type.name.lexeme, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }
}
