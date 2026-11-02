/// Request parameters for paginated queries.
class PageRequest {
  final int pageNumber;
  final int pageSize;

  const PageRequest({
    this.pageNumber = 1,
    this.pageSize = 20,
  }) : assert(pageNumber >= 1, 'pageNumber must be >= 1'),
       assert(pageSize >= 1, 'pageSize must be >= 1');

  int get offset => (pageNumber - 1) * pageSize;
}

/// A paginated result container.
class Page<T> {
  final List<T> items;
  final int totalCount;
  final int pageNumber;
  final int pageSize;

  const Page({
    required this.items,
    required this.totalCount,
    required this.pageNumber,
    required this.pageSize,
  });

  bool get hasNextPage => (pageNumber * pageSize) < totalCount;
  bool get hasPreviousPage => pageNumber > 1;
  int get totalPages => (totalCount / pageSize).ceil();
}
