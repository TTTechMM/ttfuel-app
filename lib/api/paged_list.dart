import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// The items of a list endpoint loaded so far, and the page to load next.
class PagedList<T> {
  const PagedList(
    this.items, {
    this.nextPage,
    this.loadingMore = false,
    this.loadMoreFailure,
  });

  final List<T> items;

  /// The page to ask for next, or `null` once every page is in.
  final int? nextPage;

  /// The next page is on its way.
  final bool loadingMore;

  /// Why the last [PagedListController.loadMore] failed, if it did. The
  /// items already loaded stay; the next page waits for a retry.
  final Object? loadMoreFailure;

  bool get hasMore => nextPage != null;
}

/// A list endpoint read a page at a time through [ApiClient.getPage], for
/// infinite scroll. Loaded fresh each time the list opens (ADR-0001), and
/// from page 1 again whenever what [watchQuery] watches changes.
abstract class PagedListController<T> extends AsyncNotifier<PagedList<T>> {
  /// The endpoint, relative to the API base.
  String get path;

  T decodeItem(Object? json);

  /// The query every page is sent with, besides `page` and `size`. Called
  /// while building, so whatever it watches starts the list over.
  Map<String, Object?> watchQuery();

  static const pageSize = 20;

  Map<String, Object?> _query = const {};

  /// Counts the lists built, so a page asked for by an older one is dropped.
  int _generation = 0;

  @override
  Future<PagedList<T>> build() async {
    _query = watchQuery();
    _generation++;
    final page = await _fetch(1);
    return PagedList(page.items, nextPage: page.nextPage);
  }

  /// Appends the next page, unless there is none or one is loading.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    final generation = _generation;
    state = AsyncData(
      PagedList(current.items, nextPage: current.nextPage, loadingMore: true),
    );
    PagedList<T> next;
    try {
      final page = await _fetch(current.nextPage!);
      next = PagedList([
        ...current.items,
        ...page.items,
      ], nextPage: page.nextPage);
    } on Object catch (failure) {
      next = PagedList(
        current.items,
        nextPage: current.nextPage,
        loadMoreFailure: failure,
      );
    }
    if (ref.mounted && generation == _generation) state = AsyncData(next);
  }

  Future<ApiPage<T>> _fetch(int page) => ref
      .read(apiClientProvider)
      .getPage(
        path,
        query: {..._query, 'page': page, 'size': pageSize},
        decodeItem: decodeItem,
      );
}
