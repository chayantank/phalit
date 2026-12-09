/// Slow engine calls off the UI thread: flutter_rust_bridge async functions run on Rust worker threads. Results are
/// cached by the call's arguments, so returning to a chart, option or cursor position is instant.
library;

import 'package:material_ui/material_ui.dart';

import '../ui/ui.dart';

final _done = <Object, (Object?, Object?)>{}; // args -> (value, error)
final _running = <Object, Future<void>>{};
const _keep = 64; // results kept; oldest dropped first

/// Shows [builder] of the result of [call], a progress bar while it runs, or the error. [args]: everything the call
/// depends on (a record of its arguments), the cache key.
class Slow<T> extends StatefulWidget {
  const Slow({super.key, required this.args, required this.call, required this.builder});
  final Object args;
  final Future<T> Function() call;
  final Widget Function(T) builder;

  /// Whether a call is still running (widget tests wait for it: test/settle.dart).
  static bool get busy => _running.isNotEmpty;

  @override
  State<Slow<T>> createState() => _SlowState<T>();
}

class _SlowState<T> extends State<Slow<T>> {
  Object? _waiting;
  (T,)? _last; // the previous result stays on screen while the next one runs (e.g. stepping the time cursor)

  @override
  Widget build(BuildContext context) {
    final k = widget.args;
    final r = _done[k];
    if (r != null) {
      return r.$2 != null ? ErrorState(r.$2!) : widget.builder((_last = (r.$1 as T,)).$1);
    }
    final f = _running[k] ??= widget.call().then<void>((v) => _store(k, (v, null)), onError: (Object e) => _store(k, (null, e)))
        .whenComplete(() { _running.remove(k); }); // a block: returning the removed future would wait on itself
    if (_waiting != k) {
      _waiting = k;
      f.whenComplete(() {
        if (mounted && widget.args == k) setState(() {});
      });
    }
    final last = _last;
    return last == null ? const LoadingState() : Stack(children: [widget.builder(last.$1), const LoadingState()]);
  }

  static void _store(Object k, (Object?, Object?) r) {
    if (_done.length >= _keep) _done.remove(_done.keys.first);
    _done[k] = r;
  }
}
