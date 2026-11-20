import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smacredit/client/respository/client_repositoy.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';

class RecommendedCreatorsScreen extends StatefulWidget {
  const RecommendedCreatorsScreen({super.key});

  @override
  State<RecommendedCreatorsScreen> createState() =>
      _RecommendedCreatorsScreenState();
}

class _RecommendedCreatorsScreenState
    extends State<RecommendedCreatorsScreen> {
  final List<User> _creators = [];
  final ScrollController _scrollController = ScrollController();

  bool _loading = false;
  bool _hasMore = true;
  int _page = 1;
  static const int _limit = 20;

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 300 &&
        !_loading &&
        _hasMore) {
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);

    final response =
        await get_recommended_creators(page: _page, limit: _limit);

    if (!mounted) return;
    setState(() {
      _loading = false;
      if (response != null && response.data.isNotEmpty) {
        final existing = _creators.map((c) => c.id).toSet();
        _creators
            .addAll(response.data.where((c) => !existing.contains(c.id)));
        _page++;
        _hasMore = response.pagination.hasNextPage;
      } else {
        _hasMore = false;
      }
    });
  }

  Future<void> _onRefresh() async {
    setState(() {
      _creators.clear();
      _page = 1;
      _hasMore = true;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_search_rounded,
                color: Colors.orange, size: 20),
            const SizedBox(width: 8),
            Text(
              'Creators You May Like',
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        leading: BackButton(color: textColor),
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: brandGreen,
        child: _creators.isEmpty && _loading
            ? _buildShimmer()
            : _creators.isEmpty
                ? const Center(
                    child: Text('No recommended creators available.',
                        style: TextStyle(color: Colors.grey)),
                  )
                : GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: _creators.length + (_hasMore ? 2 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _creators.length) {
                        return _buildShimmerCard();
                      }
                      return _buildCard(context, _creators[index], isDark);
                    },
                  ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, User creator, bool isDark) {
    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        '/CreatorProfile',
        arguments: creator,
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.black.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipOval(
              child: CachedNetworkImage(
                imageUrl: creator.selfie ?? '',
                httpHeaders: {'Cookie': cloudFrontCookieNotifier.value},
                fit: BoxFit.cover,
                width: 76,
                height: 76,
                placeholder: (_, __) => Shimmer.fromColors(
                  baseColor: Colors.grey[800]!,
                  highlightColor: Colors.grey[700]!,
                  child: Container(width: 76, height: 76, color: Colors.white),
                ),
                errorWidget: (_, __, ___) => Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Colors.grey,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person,
                      color: Colors.white24, size: 32),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              creator.fullname,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            if ((creator.followerCount ?? 0) > 0) ...[
              const SizedBox(height: 3),
              Text(
                '${creator.followerCount} followers',
                style: const TextStyle(color: Colors.grey, fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: brandGreen,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'Visit',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => _buildShimmerCard(),
    );
  }

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[800]!,
      highlightColor: Colors.grey[600]!,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(radius: 38, backgroundColor: Colors.white),
            const SizedBox(height: 12),
            Container(height: 12, width: 90, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
