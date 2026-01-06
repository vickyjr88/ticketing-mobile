import 'package:flutter/material.dart';
import '../models/paginated_response.dart';

typedef FetchPageCallback<T> = Future<PaginatedResponse<T>> Function(int page);
typedef ItemBuilder<T> = Widget Function(BuildContext context, T item, int index);

class PaginatedListView<T> extends StatefulWidget {
  final FetchPageCallback<T> fetchPage;
  final ItemBuilder<T> itemBuilder;
  final Widget? emptyState;
  final EdgeInsetsGeometry? padding;
  final double separatorHeight;
  final bool refreshable;
  final bool isGrid;
  final int gridCrossAxisCount;
  final double gridChildAspectRatio;
  final double gridCrossAxisSpacing;
  final double gridMainAxisSpacing;

  const PaginatedListView({
    Key? key,
    required this.fetchPage,
    required this.itemBuilder,
    this.emptyState,
    this.padding,
    this.separatorHeight = 0,
    this.refreshable = true,
    this.isGrid = false,
    this.gridCrossAxisCount = 2,
    this.gridChildAspectRatio = 1.0,
    this.gridCrossAxisSpacing = 16,
    this.gridMainAxisSpacing = 16,
  }) : super(key: key);

  @override
  State<PaginatedListView<T>> createState() => _PaginatedListViewState<T>();
}

class _PaginatedListViewState<T> extends State<PaginatedListView<T>> {
  final List<T> _items = [];
  final ScrollController _scrollController = ScrollController();
  
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  dynamic _error;

  @override
  void initState() {
    super.initState();
    _loadData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom && !_isLoading && _hasMore) {
      _loadData();
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  Future<void> _loadData({bool refresh = false}) async {
    if (_isLoading) return;

    if (refresh) {
      setState(() {
        _isLoading = true;
        _hasMore = true;
        _currentPage = 1;
        _items.clear();
        _error = null;
      });
    } else {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final response = await widget.fetchPage(_currentPage);
      
      if (mounted) {
        setState(() {
          _items.addAll(response.data);
          _hasMore = response.meta.hasNextPage;
          if (_hasMore) {
            _currentPage++;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _handleRefresh() async {
    await _loadData(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty && _error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _loadData(refresh: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return widget.refreshable 
        ? RefreshIndicator(
            onRefresh: _handleRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: widget.emptyState ?? const Center(child: Text('No items found')),
              ),
            ),
          )
        : widget.emptyState ?? const Center(child: Text('No items found'));
    }

    Widget list;
    
    if (widget.isGrid) {
      list = GridView.builder(
        controller: _scrollController,
        padding: widget.padding ?? const EdgeInsets.all(16),
        itemCount: _items.length + (_hasMore ? 1 : 0),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: widget.gridCrossAxisCount,
          childAspectRatio: widget.gridChildAspectRatio,
          crossAxisSpacing: widget.gridCrossAxisSpacing,
          mainAxisSpacing: widget.gridMainAxisSpacing,
        ),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          return widget.itemBuilder(context, _items[index], index);
        },
      );
    } else {
      list = ListView.separated(
        controller: _scrollController,
        padding: widget.padding ?? const EdgeInsets.all(16),
        itemCount: _items.length + (_hasMore ? 1 : 0),
        separatorBuilder: (context, index) => SizedBox(height: widget.separatorHeight),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          return widget.itemBuilder(context, _items[index], index);
        },
      );
    }

    if (widget.refreshable) {
      return RefreshIndicator(
        onRefresh: _handleRefresh,
        child: list,
      );
    }

    return list;
  }
}
