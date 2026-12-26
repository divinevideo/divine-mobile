import 'dart:convert';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:meta/meta.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';

@immutable
class C2paIdentityManifestBuildResult {
  const C2paIdentityManifestBuildResult({
    required this.manifestDefinition,
    required this.requiresAdvancedEmbedding,
  });

  final ManifestDefinition manifestDefinition;
  final bool requiresAdvancedEmbedding;

  String get manifestJson => manifestDefinition.toJsonString();
}

class C2paIdentityManifestService {
  C2paIdentityManifestService({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  /// Builds the C2PA manifest for a created video, or for a photo when
  /// [format] names an image type.
  ///
  /// The `cawg.training-mining` assertion is **always** embedded as a
  /// matter of Divine policy — the platform does not offer an opt-in to
  /// AI training. See `mobile/docs/AI_TRAINING_POLICY.md`.
  ///
  /// [createdAt] is recorded as the time of the `c2pa.created` action and
  /// defaults to now. Building one manifest twice needs it fixed.
  C2paIdentityManifestBuildResult buildCreatedVideoManifest({
    required String claimGenerator,
    required String title,
    required DigitalSourceType sourceType,
    String format = 'video/mp4',
    DateTime? createdAt,
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    Map<String, dynamic>? cawgIdentityAssertion,
    bool enableAdvancedCawgEmbedding = false,
  }) {
    final requiresAdvancedEmbedding =
        enableAdvancedCawgEmbedding && cawgIdentityAssertion != null;

    final manifest = ManifestDefinition(
      title: title,
      claimGeneratorInfo: <ClaimGeneratorInfo>[
        _parseClaimGenerator(claimGenerator),
      ],
      format: format,
      ingredients: <Ingredient>[
        Ingredient(
          title: title,
          format: format,
          relationship: Relationship.parentOf,
          label: 'c2pa.ingredient.v2',
        ),
      ],
      assertions: <AssertionDefinition>[
        CustomAssertion(
          label: 'c2pa.actions.v2',
          data: <String, dynamic>{
            'actions': <Map<String, dynamic>>[
              Action.created(
                sourceType: sourceType,
                softwareAgent: claimGenerator,
                when: (createdAt ?? _now()).toUtc().toIso8601String(),
              ).toJson(),
            ],
          },
        ),
        _buildTrainingMiningAssertion(),
        if (creatorBindingAssertion != null)
          CustomAssertion(
            label: creatorBindingAssertion.assertionLabel,
            data: jsonDecode(
              creatorBindingAssertion.payloadJson,
            ) as Map<String, dynamic>,
          ),
        if (cawgIdentityAssertion != null && !requiresAdvancedEmbedding)
          CustomAssertion(
            label: 'cawg.identity',
            data: Map<String, dynamic>.of(cawgIdentityAssertion),
          ),
      ],
    );

    return C2paIdentityManifestBuildResult(
      manifestDefinition: manifest,
      requiresAdvancedEmbedding: requiresAdvancedEmbedding,
    );
  }

  /// Builds the C2PA manifest for a *derived* video — one produced from one
  /// or more already-signed sources (an edit, a merge, an aspect-ratio crop
  /// or a watermark burn-in) that has therefore lost its embedded manifest.
  ///
  /// The signed sources are carried forward as ingredients by the caller via
  /// [ManifestBuilder.addIngredientFromFile], and the edit is recorded as
  /// `c2pa.*` actions via [ManifestBuilder.addAction], so this definition
  /// does not declare them. It supplies the title, claim generator, the
  /// always-on `cawg.training-mining` opt-out (Divine policy — see
  /// `mobile/docs/AI_TRAINING_POLICY.md`), the creator binding of whoever
  /// made the derived video, and [declaredIngredients]: media that went into
  /// it without a manifest of its own, recorded so the history stays honest.
  ///
  /// A still derived from a video or a photo passes its picture type as
  /// [format].
  C2paIdentityManifestBuildResult buildDerivedVideoManifest({
    required String claimGenerator,
    required String title,
    String format = 'video/mp4',
    NostrCreatorBindingAssertion? creatorBindingAssertion,
    List<Ingredient> declaredIngredients = const [],
  }) {
    final manifest = ManifestDefinition(
      title: title,
      claimGeneratorInfo: <ClaimGeneratorInfo>[
        _parseClaimGenerator(claimGenerator),
      ],
      format: format,
      ingredients: declaredIngredients,
      assertions: <AssertionDefinition>[
        _buildTrainingMiningAssertion(),
        if (creatorBindingAssertion != null)
          CustomAssertion(
            label: creatorBindingAssertion.assertionLabel,
            data: jsonDecode(
              creatorBindingAssertion.payloadJson,
            ) as Map<String, dynamic>,
          ),
      ],
    );

    return C2paIdentityManifestBuildResult(
      manifestDefinition: manifest,
      requiresAdvancedEmbedding: false,
    );
  }

  ClaimGeneratorInfo _parseClaimGenerator(String claimGenerator) {
    final separatorIndex = claimGenerator.lastIndexOf('/');
    if (separatorIndex <= 0 || separatorIndex == claimGenerator.length - 1) {
      return ClaimGeneratorInfo(name: claimGenerator);
    }

    return ClaimGeneratorInfo(
      name: claimGenerator.substring(0, separatorIndex),
      version: claimGenerator.substring(separatorIndex + 1),
    );
  }

  CustomAssertion _buildTrainingMiningAssertion() {
    return const CustomAssertion(
      label: 'cawg.training-mining',
      data: <String, dynamic>{
        'entries': <String, dynamic>{
          'cawg.ai_training': <String, String>{'use': 'notAllowed'},
          'cawg.ai_inference': <String, String>{'use': 'notAllowed'},
          'cawg.ai_generative_training': <String, String>{'use': 'notAllowed'},
          'cawg.data_mining': <String, String>{'use': 'notAllowed'},
        },
      },
    );
  }
}
