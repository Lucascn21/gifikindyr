import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Handle to a running external process.
abstract interface class RunningProcess {
  Stream<String> get outputLines;
  Future<int> get exitCode;
  void kill();
}

/// Result of a short non-streaming command invocation.
final class ProcessResultData {
  const ProcessResultData({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;
}

/// Abstraction over `dart:io` process execution for deterministic testing.
abstract interface class ProcessRunner {
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  });

  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  });
}

final class SystemProcessRunner implements ProcessRunner {
  const SystemProcessRunner();

  @override
  Future<RunningProcess> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      runInShell: false,
    );
    return _SystemRunningProcess(process);
  }

  @override
  Future<ProcessResultData> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
  }) async {
    final result = await Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      runInShell: false,
    );
    return ProcessResultData(
      exitCode: result.exitCode,
      stdout: '${result.stdout}',
      stderr: '${result.stderr}',
    );
  }
}

final class _SystemRunningProcess implements RunningProcess {
  _SystemRunningProcess(this._process) {
    final controller = StreamController<String>.broadcast();
    final outDone = Completer<void>();
    final errDone = Completer<void>();

    void emitLine(String line) {
      if (!controller.isClosed) controller.add(line);
    }

    _process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          emitLine,
          onError: (_) {},
          onDone: () {
            if (!outDone.isCompleted) outDone.complete();
          },
          cancelOnError: false,
        );
    _process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(
          emitLine,
          onError: (_) {},
          onDone: () {
            if (!errDone.isCompleted) errDone.complete();
          },
          cancelOnError: false,
        );

    unawaited(
      Future.wait([
        _process.exitCode,
        outDone.future,
        errDone.future,
      ]).whenComplete(() async {
        if (!controller.isClosed) await controller.close();
      }),
    );
    _outputLines = controller.stream;
  }

  final Process _process;
  late final Stream<String> _outputLines;

  @override
  Stream<String> get outputLines => _outputLines;

  @override
  Future<int> get exitCode => _process.exitCode;

  @override
  void kill() {
    _process.kill();
  }
}
