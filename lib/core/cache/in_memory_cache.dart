import 'dart:async';

import 'package:flutter/foundation.dart';

/// Tiny TTL-based in-memory cache used by the repository to avoid redundant
/// HTTP fetches when the same item appears in multiple list views, or when
/// the user backs out and reopens a story within a few minutes.
///
/// In-flight de-duplication is done via an async helper rather than
/// `.whenComplete(() => _inflight.remove(key))` because the arrow-function
/// form silently returns `Map.remove`'s value — which is the very Future
/// being constructed — and `whenComplete` awaits any Future returned by
/// its callback. That created a circular wait where `getOrLoad`'s future
/// never resolved. See git history for the bug repro.
class InMemoryCache<K, V> {
  InMemoryCache({required this.ttl});

  final Duration ttl;
  final Map<K, _Entry<V>> _store = {};
  final Map<K, Future<V>> _inflight = {};

  V? get(K key) {
    final entry = _store[key];
    if (entry == null) return null;
    if (DateTime.now().isAfter(entry.expiresAt)) {
      _store.remove(key);
      return null;
    }
    return entry.value;
  }

  void set(K key, V value) {
    _store[key] = _Entry(value, DateTime.now().add(ttl));
  }

  /// Returns the cached value if fresh; otherwise calls [loader] and caches
  /// the result. Concurrent calls for the same key share a single in-flight
  /// future so we don't issue duplicate requests.
  Future<V> getOrLoad(K key, Future<V> Function() loader) {
    final cached = get(key);
    if (cached != null) {
      return Future<V>.value(cached);
    }
    final inflight = _inflight[key];
    if (inflight != null) return inflight;

    final future = _runLoader(key, loader);
    _inflight[key] = future;
    return future;
  }

  Future<V> _runLoader(K key, Future<V> Function() loader) async {
    debugPrint('[Cache] _runLoader($key): calling loader');
    try {
      final value = await loader();
      debugPrint('[Cache] _runLoader($key): loader resolved');
      set(key, value);
      return value;
    } catch (e) {
      debugPrint('[Cache] _runLoader($key): loader threw $e');
      rethrow;
    } finally {
      _inflight.remove(key);
    }
  }

  void invalidate(K key) {
    _store.remove(key);
  }

  void clear() {
    _store.clear();
  }
}

class _Entry<V> {
  _Entry(this.value, this.expiresAt);
  final V value;
  final DateTime expiresAt;
}
