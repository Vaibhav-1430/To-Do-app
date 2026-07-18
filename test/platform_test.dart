import 'package:flutter_test/flutter_test.dart';

import 'package:honeydo/ai/execution/device/fake_device_actions.dart';
import 'package:honeydo/ai/execution/output/output_exporter.dart';
import 'package:honeydo/core/export/data_export_service.dart';
import 'package:honeydo/core/observability/observability.dart';
import 'package:honeydo/core/roles/role.dart';
import 'package:honeydo/core/security/secure_store.dart';
import 'package:honeydo/core/sync/local_cache.dart';
import 'package:honeydo/core/sync/sync_manager.dart';
import 'package:honeydo/integrations/gmail/gmail_integration.dart';
import 'package:honeydo/integrations/integration.dart';
import 'package:honeydo/integrations/integration_registry.dart';
import 'package:honeydo/integrations/mcp/mcp_connector.dart';
import 'package:honeydo/integrations/oauth_integration.dart';
import 'package:honeydo/models/task.dart';

/// A fake remote for SyncManager tests.
class FakeRemote implements SyncRemote {
  final List<CachedRecord> toPull;
  final bool failPush;
  final List<CachedRecord> pushed = [];

  FakeRemote({this.toPull = const [], this.failPush = false});

  @override
  String get collection => 'tasks';

  @override
  Future<List<CachedRecord>> pull({DateTime? since}) async => toPull;

  @override
  Future<CachedRecord> push(CachedRecord record) async {
    if (failPush) throw Exception('network');
    pushed.add(record);
    return record.copyWith(version: record.version + 1, dirty: false);
  }
}

CachedRecord rec(String id,
        {int version = 1, bool dirty = false, DateTime? at}) =>
    CachedRecord(
      id: id,
      data: {'title': id},
      version: version,
      updatedAt: at ?? DateTime(2026, 7, 20),
      dirty: dirty,
    );

void main() {
  group('SecureStore (in-memory)', () {
    test('write/read/delete/clear round-trips', () async {
      final store = InMemorySecureStore();
      await store.write('k', 'v');
      expect(await store.read('k'), 'v');
      expect(await store.contains('k'), isTrue);
      await store.delete('k');
      expect(await store.read('k'), isNull);
      await store.write('a', '1');
      await store.clear();
      expect(await store.contains('a'), isFalse);
    });
  });

  group('IntegrationRegistry + Gmail integration', () {
    late GmailIntegration gmail;
    late FakeDeviceActions device;

    setUp(() {
      device = FakeDeviceActions();
      gmail = GmailIntegration(
        device: device,
        config: const OAuthConfig(),
        secureStore: InMemorySecureStore(),
        logger: const ConsoleLogger(),
      );
    });

    test('reports needsCredentials until configured', () async {
      final status = await gmail.status();
      expect(status.state, IntegrationState.needsCredentials);
      final connect = await gmail.connect();
      expect(connect.success, isFalse);
    });

    test('draft capability really opens the mail client (deep link)',
        () async {
      final r = await gmail.execute('draft', {
        'subject': 'Hi',
        'body': 'Hello',
      });
      expect(r.success, isTrue);
      expect(device.calls.any((c) => c.startsWith('email:')), isTrue);
    });

    test('never sends silently', () async {
      final r = await gmail.execute('send', {});
      expect(r.success, isFalse);
      expect(r.message.toLowerCase(), contains('never sends'));
    });

    test('credential-gated capability returns needsCredentials', () async {
      final r = await gmail.execute('labels', {});
      expect(r.success, isFalse);
    });

    test('registry lists and finds integrations', () async {
      final reg = IntegrationRegistry()..register(gmail);
      expect(reg.byId('gmail'), isNotNull);
      final statuses = await reg.statuses();
      expect(statuses.single.providerId, 'gmail');
    });
  });

  group('MCP connector', () {
    test('placeholder advertises tools but is not available', () async {
      final c = PlaceholderMcpConnector();
      expect(c.isAvailable, isFalse);
      final tools = await c.listTools();
      expect(tools, isNotEmpty);
      final result = await c.callTool('echo', {});
      expect(result.ok, isFalse);
    });

    test('registry separates available from registered', () {
      final reg = McpRegistry()..register(PlaceholderMcpConnector());
      expect(reg.all.length, 1);
      expect(reg.available.length, 0);
    });
  });

  group('SyncManager', () {
    test('pulls new remote records into the cache', () async {
      final cache = InMemoryCache('tasks');
      final remote = FakeRemote(toPull: [rec('a'), rec('b')]);
      final sync = SyncManager(
          cache: cache, remote: remote, obs: Observability.silent());

      final result = await sync.sync();
      expect(result.pulled, 2);
      expect((await cache.getAll()).length, 2);
    });

    test('pushes dirty records and clears their dirty flag', () async {
      final cache = InMemoryCache('tasks');
      await cache.put(rec('a', dirty: true));
      final remote = FakeRemote();
      final sync = SyncManager(
          cache: cache, remote: remote, obs: Observability.silent());

      final result = await sync.sync();
      expect(result.pushed, 1);
      expect(remote.pushed.single.id, 'a');
      expect((await cache.get('a'))!.dirty, isFalse);
    });

    test('resolves last-write-wins conflicts by version', () async {
      final cache = InMemoryCache('tasks');
      await cache.put(rec('a', version: 1, dirty: true));
      final remote = FakeRemote(toPull: [rec('a', version: 5)]);
      final sync = SyncManager(
          cache: cache, remote: remote, obs: Observability.silent());

      final result = await sync.sync();
      expect(result.conflicts, 1);
      expect((await cache.get('a'))!.version, 5); // remote won
    });

    test('failed push stays dirty and enters the retry queue', () async {
      final cache = InMemoryCache('tasks');
      await cache.put(rec('a', dirty: true));
      final remote = FakeRemote(failPush: true);
      final sync = SyncManager(
          cache: cache, remote: remote, obs: Observability.silent());

      final result = await sync.sync();
      expect(result.failures, 1);
      expect(sync.retryQueue, contains('a'));
      expect((await cache.get('a'))!.dirty, isTrue);
    });
  });

  group('DataExportService', () {
    final svc = DataExportService(FakeOutputExporter());
    final tasks = [
      Task(id: 't1', title: 'Alpha', dateTime: DateTime(2026, 7, 20)),
      Task(id: 't2', title: 'Beta', isCompleted: true),
    ];

    test('serializes JSON', () {
      final json = svc.serializeTasks(tasks, ExportFormat.json);
      expect(json, contains('"title"'));
      expect(json, contains('Alpha'));
    });

    test('serializes CSV with a header row', () {
      final csv = svc.serializeTasks(tasks, ExportFormat.csv);
      expect(csv.split('\n').first, contains('title'));
      expect(csv, contains('Alpha'));
    });

    test('serializes Markdown with checkboxes', () {
      final md = svc.serializeTasks(tasks, ExportFormat.markdown);
      expect(md, contains('[ ] **Alpha**'));
      expect(md, contains('[x] **Beta**'));
    });
  });

  group('Observability', () {
    test('metrics record counters and timings', () {
      final m = InMemoryMetrics();
      m.increment('ai.request');
      m.increment('ai.request');
      m.timing('ai.latency', 120);
      final snap = m.snapshot();
      expect(snap.counters['ai.request'], 2);
      expect(snap.avgTiming('ai.latency'), 120);
    });

    test('performance monitor times an operation', () async {
      final obs = Observability(
          logger: RecordingLogger(),
          metrics: InMemoryMetrics(),
          crash: NoopCrashReporter());
      await obs.performance.measure('op', () async {});
      final snap = obs.metricsSnapshot();
      expect(snap!.timings.containsKey('op'), isTrue);
    });
  });

  group('RoleContext', () {
    test('gates premium + admin + developer features', () {
      expect(const RoleContext(Role.user).can(Feature.unlimitedAiRequests),
          isFalse);
      expect(
          const RoleContext(Role.premiumUser)
              .can(Feature.unlimitedAiRequests),
          isTrue);
      expect(const RoleContext(Role.user).can(Feature.adminDashboard),
          isFalse);
      expect(const RoleContext(Role.developer).can(Feature.developerTools),
          isTrue);
    });
  });
}
