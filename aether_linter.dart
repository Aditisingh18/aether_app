import 'dart:io';

Future<void> main() async {
  final File reportFile = File('ARCHITECTURE_REPORT.md');
  final StringBuffer reportBuffer = StringBuffer();

  reportBuffer.writeln('# Project Aether: Automated Architecture Report');
  reportBuffer.writeln('Generated on: ${DateTime.now().toIso8601String()}\n');
  reportBuffer.writeln('---');

  // Determine if the hosting platform is Windows to switch executables safely
  final bool isWindows = Platform.isWindows;
  final String flutterExecutable = isWindows ? 'flutter.bat' : 'flutter';

  // 1. Run Static Analysis
  stdout.writeln('Running static analysis checks...');
  final ProcessResult analyzeResult = await Process.run(
    flutterExecutable,
    <String>['analyze'],
    runInShell: isWindows, // Ensures Windows environment paths are respected
  );

  reportBuffer.writeln('## 1. Code Quality (Forced Lints)');
  if (analyzeResult.exitCode == 0) {
    reportBuffer.writeln('✅ **PASSED** - Zero warnings and zero errors detected.');
  } else {
    reportBuffer.writeln('❌ **FAILED** - Lint issues detected:\n');
    reportBuffer.writeln('```');
    reportBuffer.writeln(analyzeResult.stdout.toString());
    reportBuffer.writeln(analyzeResult.stderr.toString());
    reportBuffer.writeln('```');
    }
        reportBuffer.writeln('\n---');

    // 2. Run Concurrency Test Suite
    stdout.writeln('Running thundering herd concurrency test harness...');
    final ProcessResult testResult = await Process.run(
      flutterExecutable,
      <String>['test', 'test/raid_concurrency_test.dart'],
      runInShell: isWindows,
    );

    reportBuffer.writeln('## 2. Global Atomic Integrity (The Concurrency Test)');
    if (testResult.exitCode == 0) {
      reportBuffer.writeln('✅ **PASSED** - Concurrency engine effectively mitigated race conditions.');
    } else {
      reportBuffer.writeln('❌ **FAILED** - Concurrency test suite failed execution:\n');
      reportBuffer.writeln('```');
      reportBuffer.writeln(testResult.stdout.toString());
      reportBuffer.writeln(testResult.stderr.toString());
      reportBuffer.writeln('```');
      }

      // Write out the complete report artifact
      await reportFile.writeAsString(reportBuffer.toString());
  stdout.writeln('Success: ARCHITECTURE_REPORT.md has been generated safely.');
}
/*
WHY THIS PATTERN: Using Platform.isWindows and configuring runInShell allows the system
sub-process mechanism to properly look up environment variables across different operating
systems, ensuring zero deployment gaps.
*/