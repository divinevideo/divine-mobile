// ABOUTME: Pins event routing and alerting for pull-request and daily mobile QA.
// ABOUTME: Parses the workflow so each clause is asserted where it lives.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('mobile service QA workflow', () {
    late Map<dynamic, dynamic> workflow;
    late Map<dynamic, dynamic> mobileCiWorkflow;
    late Map<dynamic, dynamic> triggers;
    late Map<dynamic, dynamic> changes;
    late Map<dynamic, dynamic> serviceTests;
    late Map<dynamic, dynamic> dailySignal;

    // Parsed rather than substring-matched. Three of the twelve `contains`
    // assertions this replaced already passed on the base commit, and
    // `contains('branches: [main]')` was satisfied by the pre-existing
    // pull_request trigger — so deleting `branches: [main]` from under the
    // new `push:` left every needle matching while the workflow started
    // firing on every push to every branch.
    setUpAll(() {
      workflow = loadYaml(
        File(
          '../.github/workflows/mobile_service_integration_tests.yaml',
        ).readAsStringSync(),
      ) as Map<dynamic, dynamic>;
      mobileCiWorkflow = loadYaml(
        File('../.github/workflows/mobile_ci.yaml').readAsStringSync(),
      ) as Map<dynamic, dynamic>;
      triggers = workflow['on'] as Map<dynamic, dynamic>;
      changes =
          (workflow['jobs'] as Map<dynamic, dynamic>)['changes']
              as Map<dynamic, dynamic>;
      serviceTests =
          (workflow['jobs'] as Map<dynamic, dynamic>)['service-tests']
              as Map<dynamic, dynamic>;
      dailySignal =
          (workflow['jobs'] as Map<dynamic, dynamic>)['daily-signal']
              as Map<dynamic, dynamic>;
    });

    Map<dynamic, dynamic> stepById(String id) => (changes['steps'] as List)
        .cast<Map<dynamic, dynamic>>()
        .firstWhere((step) => step['id'] == id);

    Map<dynamic, dynamic> serviceStepByName(String name) =>
        (dailySignal['steps'] as List).cast<Map<dynamic, dynamic>>().firstWhere(
          (step) => step['name'] == name,
        );

    group('triggers', () {
      test('does not run on pushes to main', () {
        expect(triggers.containsKey('push'), isFalse);
      });

      test('runs on pull requests to main', () {
        final pr = triggers['pull_request'] as Map<dynamic, dynamic>;
        expect((pr['branches'] as List).cast<String>(), equals(['main']));
      });

      test('runs a draft pull request once it is ready for review', () {
        final pr = triggers['pull_request'] as Map<dynamic, dynamic>;
        expect(
          (pr['types'] as List).cast<String>(),
          equals(['opened', 'synchronize', 'reopened', 'ready_for_review']),
        );
        expect(
          serviceTests['if'] as String,
          contains('!github.event.pull_request.draft'),
        );
      });

      test('runs daily at 07:23 UTC', () {
        final schedule = (triggers['schedule'] as List)
            .cast<Map<dynamic, dynamic>>();
        expect(schedule, isNotEmpty);
        expect(schedule.single['cron'], equals('23 7 * * *'));
      });

      test('can be dispatched manually', () {
        expect(triggers.containsKey('workflow_dispatch'), isTrue);
      });
    });

    group('concurrency and scope wiring', () {
      test('does not classify main-branch pushes', () {
        final stepIds = (changes['steps'] as List)
            .cast<Map<dynamic, dynamic>>()
            .map((step) => step['id'])
            .whereType<String>()
            .toSet();
        expect(stepIds, isNot(contains('mobile-scope')));
      });

      test(
        'resolves scope from PR detection or scheduled/manual full runs',
        () {
          final env = stepById('resolved')['env'] as Map<dynamic, dynamic>;
          for (final key in ['FOCUSED', 'APP']) {
            final value = env[key] as String;
            expect(value, contains('steps.scope.outputs.'), reason: key);
            expect(value, contains('steps.full-scope.outputs.'), reason: key);
            expect(value, isNot(contains('mobile-scope')), reason: key);
          }
        },
      );

      test('collapses superseded runs per event and ref', () {
        final concurrency = workflow['concurrency'] as Map<dynamic, dynamic>;
        expect(
          concurrency['group'],
          equals(
            r'${{ github.workflow }}-${{ github.event_name }}-${{ github.ref }}',
          ),
        );
        expect(concurrency['cancel-in-progress'], isTrue);
      });
    });

    group('scope resolution', () {
      test('takes both job outputs from the resolve step', () {
        final outputs = changes['outputs'] as Map<dynamic, dynamic>;
        expect(outputs['focused'], contains('steps.resolved.outputs.focused'));
        expect(outputs['app'], contains('steps.resolved.outputs.app'));
      });

      test('resolves unconditionally so an unclassified event fails', () {
        expect(stepById('resolved')['if'], isNull);
        expect(stepById('resolved')['run'] as String, contains('exit 1'));
      });

      test('runs every service group on schedules and manual dispatches', () {
        final step = stepById('full-scope');
        final gate = step['if'] as String;
        expect(gate, contains("github.event_name == 'schedule'"));
        expect(gate, contains("github.event_name == 'workflow_dispatch'"));
        expect(step['run'] as String, contains('focused=true'));
        expect(step['run'] as String, contains('app=true'));
      });
    });

    group('daily failure signal', () {
      test('isolates issue access in the scheduled signal job', () {
        expect(serviceTests['permissions'], isNull);
        final permissions = dailySignal['permissions'] as Map<dynamic, dynamic>;
        expect(permissions['contents'], equals('read'));
        expect(permissions['issues'], equals('write'));
        expect(
          dailySignal['if'] as String,
          contains("github.event_name == 'schedule'"),
        );
      });

      test('opens one durable incident only after a scheduled failure', () {
        final step = serviceStepByName(
          'Open or update the daily service-test incident',
        );
        final gate = step['if'] as String;
        expect(gate, contains("needs.changes.result != 'success'"));
        expect(gate, contains("needs.service-tests.result != 'success'"));
        final script =
            (step['with'] as Map<dynamic, dynamic>)['script'] as String;
        expect(script, contains('daily-service-integration-incident'));
        expect(script, contains('issues.create'));
        expect(script, contains("state: 'open'"));
      });

      test('closes the incident only after a scheduled recovery', () {
        final step = serviceStepByName(
          'Close the recovered daily service-test incident',
        );
        final gate = step['if'] as String;
        expect(gate, contains("needs.changes.result == 'success'"));
        expect(gate, contains("needs.service-tests.result == 'success'"));
        final script =
            (step['with'] as Map<dynamic, dynamic>)['script'] as String;
        expect(script, contains('daily-service-integration-incident'));
        expect(script, contains("state: 'closed'"));
      });
    });

    group('golden coverage', () {
      test('follows app scope instead of a separate path allowlist', () {
        final jobs = mobileCiWorkflow['jobs'] as Map<dynamic, dynamic>;
        final goldens = jobs['goldens'] as Map<dynamic, dynamic>;
        final gate = goldens['if'] as String;
        expect(gate, contains("needs.changes.outputs.app == 'true'"));
        expect(gate, isNot(contains('outputs.goldens')));

        final changesJob = jobs['changes'] as Map<dynamic, dynamic>;
        final outputs = changesJob['outputs'] as Map<dynamic, dynamic>;
        expect(outputs.containsKey('goldens'), isFalse);
      });
    });
  });
}
