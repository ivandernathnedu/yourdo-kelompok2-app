import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mock_home_data.dart';
import '../data/seed_pandoer_data.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/profile_avatar.dart';
import 'user_profile_page.dart';

class SearchUsersPage extends StatefulWidget {
  const SearchUsersPage({super.key});

  @override
  State<SearchUsersPage> createState() => _SearchUsersPageState();
}

class _SearchUsersPageState extends State<SearchUsersPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _isLoading = true;
  List<UserProfile> _results = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadUsers('');
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers(String query) async {
    setState(() => _isLoading = true);
    final cloudAndLocal = await AuthService.searchUsers(query);

    // Gabungkan juga user komunitas dari Home (deduplikasi berdasarkan id)
    final byId = <String, UserProfile>{
      for (final u in cloudAndLocal) u.id: u,
    };
    final q = query.trim().toLowerCase();
    for (final mockUser in MockHomeData.users) {
      if (byId.containsKey(mockUser.id)) continue;
      if (q.isEmpty ||
          mockUser.displayName.toLowerCase().contains(q) ||
          mockUser.username.toLowerCase().contains(q)) {
        byId[mockUser.id] = mockUser;
      }
    }

    final merged = byId.values.toList()
      ..sort(
        (a, b) => a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            ),
      );

    if (!mounted) return;
    setState(() {
      _results = merged;
      _isLoading = false;
    });
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    setState(() => _query = value.trim());
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      _loadUsers(value.trim());
    });
  }

  void _clearSearch() {
    HapticFeedback.lightImpact();
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    _loadUsers('');
  }

  void _openUserProfile(UserProfile user) {
    final seeded = SeedPandoerData.postsForUser(user.id);
    final fallbackPosts =
        seeded.isNotEmpty ? seeded : MockHomeData.postsForUser(user.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UserProfilePage(
          profile: user,
          posts: fallbackPosts,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.pagePadding,
                vertical: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Kembali',
                        child: Material(
                          color: AppColors.backButton,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context).maybePop(),
                            child: const SizedBox(
                              width: AppDimens.backButtonSize,
                              height: AppDimens.backButtonSize,
                              child: Icon(
                                Icons.chevron_left_rounded,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        'Cari Pengguna',
                        style: AppTextStyles.sectionTitle.copyWith(fontSize: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.section,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: TextField(
                      key: const Key('user_search_field'),
                      controller: _searchController,
                      onChanged: _onQueryChanged,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
                                onPressed: _clearSearch,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textSecondary,
                                  size: 20,
                                ),
                              )
                            : null,
                        hintText: 'Cari nama atau @username...',
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.6),
                          fontSize: 15,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.randomizeGlow,
                            ),
                          )
                        : _results.isEmpty
                            ? Center(
                                child: EmptyStateView(
                                  icon: Icons.person_search_rounded,
                                  title: 'Pengguna tidak ditemukan',
                                  subtitle:
                                      'Coba cari dengan nama atau @username lain.',
                                  actionLabel: 'Reset Pencarian',
                                  onAction: _clearSearch,
                                ),
                              )
                            : ListView.separated(
                                itemCount: _results.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final user = _results[index];
                                  return _UserResultTile(
                                    user: user,
                                    onTap: () => _openUserProfile(user),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UserResultTile extends StatelessWidget {
  const _UserResultTile({
    required this.user,
    required this.onTap,
  });

  final UserProfile user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.section,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              ProfileAvatar(size: 48, photoUrl: user.photoUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.postName.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.profileUsername,
                    ),
                    if (user.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        user.bio,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.groupDescription.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.questButton,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${user.questsTaken} quest',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
