import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';

/// Shared app-bar used on every primary screen (Convert, Account, etc.).
///
/// Renders:
///   [avatar]  Guildwell  [≡ menu]
///
/// Menu items: Account · Inbox (unread badge) · Documents · Terms & Conditions · ─── · Log out
class GwAppHeader extends ConsumerStatefulWidget implements PreferredSizeWidget {
  const GwAppHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  ConsumerState<GwAppHeader> createState() => _GwAppHeaderState();
}

class _GwAppHeaderState extends ConsumerState<GwAppHeader> {
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    final token = ref.read(authProvider).token;
    if (token == null) return;
    try {
      final count = await ApiClient.fetchInboxUnreadCount(token);
      if (mounted) setState(() => _unread = count);
    } catch (_) {}
  }

  String _initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final displayName = auth.session?.user ?? 'User';
    final initials = _initials(displayName);

    return AppBar(
      backgroundColor: AppColors.bg,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      title: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.accent.withValues(alpha: 0.15),
              child: Text(initials,
                  style: const TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 13)),
            ),
            const Spacer(),
            // App name
            const Text('Guildwell',
                style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3)),
            const Spacer(),
            // Hamburger
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu, color: AppColors.text, size: 22),
              color: AppColors.card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              onSelected: (v) async {
                if (v == 'logout') {
                  final router = GoRouter.of(context);
                  await ref.read(authProvider.notifier).logout();
                  router.go('/login');
                } else {
                  context.go(v);
                }
              },
              itemBuilder: (_) => [
                _item('/account', Icons.person_outline, 'Account'),
                _inboxItem(),
                _item('/documents', Icons.description_outlined, 'Documents'),
                _item('/terms', Icons.gavel_outlined, 'Terms & Conditions'),
                const PopupMenuDivider(),
                _item('logout', Icons.logout, 'Log out', color: AppColors.error),
              ],
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _item(String value, IconData icon, String label,
      {Color color = AppColors.textMuted}) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
                color: color == AppColors.textMuted ? AppColors.text : color,
                fontSize: 14),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _inboxItem() {
    return PopupMenuItem<String>(
      value: '/inbox',
      child: Row(
        children: [
          const Icon(Icons.inbox_outlined, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 12),
          const Text('Inbox', style: TextStyle(color: AppColors.text, fontSize: 14)),
          const Spacer(),
          if (_unread > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _unread > 99 ? '99+' : '$_unread',
                style: const TextStyle(
                    color: AppColors.bg,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}
