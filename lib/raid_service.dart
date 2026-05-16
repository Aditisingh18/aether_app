import 'dart:async';
import 'package:meta/meta.dart';

@immutable
class RaidJoinResult {
  final bool isSuccess;
  final String message;

  const RaidJoinResult({
    required this.isSuccess,
    required this.message,
  });
}

@immutable
class BossTimerState {
  final int millisecondsRemaining;
  final String formattedTime;

  const BossTimerState({
    required this.millisecondsRemaining,
    required this.formattedTime,
  });
}


abstract class DatabaseEngine {
  Future<T> runTransaction<T>(Future<T> Function(TransactionContext tx) action);
  Stream<Map<String, dynamic>> streamDocument(String collection, String docId);
}

abstract class TransactionContext {
  Future<Map<String, dynamic>?> get(String collection, String docId);
  void update(String collection, String docId, Map<String, dynamic> data);
}


class RaidService {
  final DatabaseEngine _db;
  StreamController<BossTimerState>? _timerController;
  Timer? _highFrequencyTimer;

  RaidService({required DatabaseEngine db}) : _db = db;


  Stream<BossTimerState> startGlobalPulse(int targetDurationMs) {
    if (_timerController != null) {
      return _timerController!.stream;
    }

    _timerController = StreamController<BossTimerState>.broadcast();
    int currentRemaining = targetDurationMs;

    _highFrequencyTimer = Timer.periodic(const Duration(milliseconds: 100), (Timer timer) {
      if (currentRemaining <= 0) {
        if (_timerController != null && !_timerController!.isClosed) {
          _timerController!.add(const BossTimerState(millisecondsRemaining: 0, formattedTime: '00:00.0'));
        }
        timer.cancel();
      } else {
        currentRemaining -= 100;
        final double totalSeconds = currentRemaining / 1000.0;
        final int minutes = (totalSeconds / 60).floor();
        final double seconds = totalSeconds % 60.0;
        final String timeString = '${minutes.toString().padLeft(2, '0')}:${seconds.toStringAsFixed(1).padLeft(4, '0')}';

        if (_timerController != null && !_timerController!.isClosed) {
          _timerController!.add(BossTimerState(
            millisecondsRemaining: currentRemaining,
            formattedTime: timeString,
          ));
        }
      }
    });

    return _timerController!.stream;
  }


  Future<RaidJoinResult> joinRaid(String raidId, String playerId) async {
    try {
      return await _db.runTransaction<RaidJoinResult>((TransactionContext tx) async {
        final Map<String, dynamic>? raidData = await tx.get('raids', raidId);

        if (raidData == null) {
          return const RaidJoinResult(isSuccess: false, message: 'Raid instance not initialized.');
        }

        final List<String> currentPlayers = List<String>.from(
          raidData['players'] as Iterable<dynamic>? ?? <String>[],
        );
        final int maxPlayers = raidData['maxPlayers'] as int? ?? 15;

        if (currentPlayers.contains(playerId)) {
          return const RaidJoinResult(isSuccess: false, message: 'Player already registered.');
        }

        if (currentPlayers.length >= maxPlayers) {
          return const RaidJoinResult(isSuccess: false, message: 'Raid full. Slot reservation rejected.');
        }

        currentPlayers.add(playerId);
        tx.update('raids', raidId, <String, dynamic>{'players': currentPlayers});

        return const RaidJoinResult(isSuccess: true, message: 'Slot reserved successfully.');
      });
    } catch (error) {
      return RaidJoinResult(isSuccess: false, message: 'Transaction rolled back: ${error.toString()}');
    }
  }

  Future<void> dispose() async {
    _highFrequencyTimer?.cancel();
    if (_timerController != null && !_timerController!.isClosed) {
      await _timerController!.close();
    }
  }
}
