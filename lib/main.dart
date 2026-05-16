import 'dart:async';
import 'package:flutter/material.dart';
import 'raid_service.dart';

void main() {
  runApp(const AetherApp());
}

class AetherApp extends StatelessWidget {
  const AetherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final RaidService _raidService;
  final List<String> _chatMessages = <String>[];
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  int _successfulJoinsCount = 0;
  bool _isProcessing = false;
  String _statusReport = 'System Standby';

  @override
  void initState() {
    super.initState();
    _raidService = RaidService(db: DesignTimeFakeDb());
  }

  void _executeMassiveLoadTest() {
    if (_isProcessing) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusReport = 'Simulating 50 concurrent global network connections...';
    });

    final List<Future<RaidJoinResult>> fireTeam = List<Future<RaidJoinResult>>.generate(
      50,
          (int index) => _raidService.joinRaid('world_boss_instance', 'player_node_$index'),
    );

    Future.wait(fireTeam).then((List<RaidJoinResult> results) {
      if (!mounted) {
        return;
      }
      final int localizedSuccessCount = results.where((RaidJoinResult element) => element.isSuccess).length;
      setState(() {
        _successfulJoinsCount = localizedSuccessCount;
        _isProcessing = false;
        _statusReport = 'Atomic Verification Completed. Slots locked: $_successfulJoinsCount/15';
      });
    }).catchError((Object error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isProcessing = false;
        _statusReport = 'Execution Error: ${error.toString()}';
      });
    });
  }

  void _pushChatMessage() {
    final String cleanText = _chatController.text.trim();
    if (cleanText.isEmpty) {
      return;
    }

    setState(() {
      _chatMessages.add('You: $cleanText');
      _chatController.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    unawaited(_raidService.dispose());
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aether Live Nerve Center')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              color: Colors.red.shade900.withOpacity(0.4),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: StreamBuilder<BossTimerState>(
                  stream: _raidService.startGlobalPulse(300000),
                  builder: (BuildContext context, AsyncSnapshot<BossTimerState> snapshot) {
                    final String timeLabel = snapshot.data?.formattedTime ?? '00:00.0';
                    return Column(
                      children: <Widget>[
                        const Text('WORLD EVENT RESPAWN CLOCK (100ms HIGH-FREQ UPDATE)'),
                        Text(
                          timeLabel,
                          style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, fontFamily: 'Courier'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12.0),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: <Widget>[
                    const Text('ATOMIC CONCURRENCY ENGINE'),
                    const SizedBox(height: 8.0),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.bolt),
                      label: const Text('Fire 50 Simultaneous Join Requests'),
                      onPressed: _isProcessing ? null : _executeMassiveLoadTest,
                    ),
                    const SizedBox(height: 8.0),
                    Text('Status Tracker: $_statusReport', textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12.0),

            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text('DECOUPLED ENGAGEMENT CHAT'),
                      const Divider(),
                      Expanded(
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount: _chatMessages.length,
                          itemBuilder: (BuildContext context, int index) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Text(_chatMessages[index]),
                          ),
                        ),
                      ),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _chatController,
                              decoration: const InputDecoration(hintText: 'Enter broadcast frequency packet...'),
                              onSubmitted: (_) => _pushChatMessage(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.send),
                            onPressed: _pushChatMessage,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DesignTimeFakeDb implements DatabaseEngine {
  final List<String> slots = <String>[];
  @override
  Stream<Map<String, dynamic>> streamDocument(String collection, String docId) => Stream<Map<String, dynamic>>.empty();

  @override
  Future<T> runTransaction<T>(Future<T> Function(TransactionContext tx) action) async {
    final MockUIContext ctx = MockUIContext(this);
    return await action(ctx);
  }
}

class MockUIContext implements TransactionContext {
  final DesignTimeFakeDb db;
  MockUIContext(this.db);

  @override
  Future<Map<String, dynamic>?> get(String collection, String docId) async => <String, dynamic>{'maxPlayers': 15, 'players': db.slots};

  @override
  void update(String collection, String docId, Map<String, dynamic> data) {
    db.slots.clear();
    db.slots.addAll(List<String>.from(data['players'] as Iterable<dynamic>));
  }
}
/*
WHY THIS PATTERN: UI design decouples internal operational dependencies using the explicit design-time
fake. State bindings route changes cleanly down to sub-widgets while upholding rigid static typing constraints.
*/