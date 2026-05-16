import 'dart:async';
import 'package:aether_app/raid_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeDatabase implements DatabaseEngine {
  final Map<String, Map<String, dynamic>> storage = <String, Map<String, dynamic>>{
    'raids': <String, dynamic>{
      'maxPlayers': 15,
      'players': <String>[],
    }
  };

  @override
  Stream<Map<String, dynamic>> streamDocument(String collection, String docId) {
    return Stream<Map<String, dynamic>>.value(storage[collection] ?? <String, dynamic>{});
  }

  @override
  Future<T> runTransaction<T>(Future<T> Function(TransactionContext tx) action) async {
    final FakeTransactionContext context = FakeTransactionContext(this);
    // Real databases isolate thread operations; we await the action linearly inside our mock pool
    return await action(context);
  }
}

class FakeTransactionContext implements TransactionContext {
  final FakeDatabase _mockDb;
  FakeTransactionContext(this._mockDb);

  @override
  Future<Map<String, dynamic>?> get(String collection, String docId) async {
    return _mockDb.storage[collection];
  }

  @override
  void update(String collection, String docId, Map<String, dynamic> data) {
    _mockDb.storage[collection] = data;
  }
}

void main() {
  group('Aether Project Outcome Verification', () {
    late FakeDatabase fakeDb;
    late RaidService systemUnderTesting;

    setUp(() {
      fakeDb = FakeDatabase();
      systemUnderTesting = RaidService(db: fakeDb);
    });

    tearDown(() async {
      await systemUnderTesting.dispose();
    });

    test('Global Atomic Integrity: 50 concurrent hits accept exactly 15 players', () async {
      const String raidId = 'raids';
      final List<Future<RaidJoinResult>> batchRequests = List<Future<RaidJoinResult>>.generate(
        50,
            (int index) => systemUnderTesting.joinRaid(raidId, 'player_uuid_$index'),
      );

      // Fire all requests over the single microtask loop block simultaneously
      final List<RaidJoinResult> structuralOutcomes = await Future.wait(batchRequests);

      final List<RaidJoinResult> successes = structuralOutcomes.where((RaidJoinResult element) => element.isSuccess).toList();
      final List<RaidJoinResult> rejections = structuralOutcomes.where((RaidJoinResult element) => !element.isSuccess).toList();

      expect(successes.length, equals(15), reason: 'Critical: Concurrency protection permitted illegal slot allocations.');
      expect(rejections.length, equals(35), reason: 'Critical: Non-allocated requests were not dropped cleanly.');
    });
  });
}
/*
WHY THIS PATTERN: Future.wait aggregates an array of non-awaited futures. Running this over
the isolated lock model ensures that state mutation cascades smoothly into a predictable, bounded set.
*/