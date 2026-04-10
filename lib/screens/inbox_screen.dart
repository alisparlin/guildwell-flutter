import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../models/client_models.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  List<InboxMessage> _messages = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final msgs = await ApiClient.fetchInboxMessages(auth.token!);
      if (mounted) setState(() { _messages = msgs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  Future<void> _markRead(String id) async {
    final auth = ref.read(authProvider);
    try {
      await ApiClient.markMessageRead(auth.token!, id);
      setState(() {
        _messages = _messages.map((m) => m.id == id
            ? InboxMessage(id: m.id, title: m.title, body: m.body, isRead: true, createdAt: m.createdAt)
            : m).toList();
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Inbox'),
        leading: BackButton(onPressed: () => context.go('/home')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? Center(child: ErrorBanner(message: _error!))
              : _messages.isEmpty
                  ? const Center(child: Text('No messages.', style: TextStyle(color: AppColors.textMuted)))
                  : RefreshIndicator(
                      color: AppColors.accent,
                      onRefresh: _load,
                      child: ListView.separated(
                        itemCount: _messages.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final msg = _messages[i];
                          return ListTile(
                            tileColor: msg.isRead ? null : AppColors.accent.withOpacity(0.06),
                            leading: Icon(
                              msg.isRead ? Icons.mail_outline : Icons.mail,
                              color: msg.isRead ? AppColors.textMuted : AppColors.accent,
                              size: 20,
                            ),
                            title: Text(msg.title,
                                style: TextStyle(
                                    color: AppColors.text,
                                    fontWeight: msg.isRead ? FontWeight.w400 : FontWeight.w600,
                                    fontSize: 13)),
                            subtitle: Text(msg.createdAt,
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                            onTap: () {
                              if (!msg.isRead) _markRead(msg.id);
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  backgroundColor: AppColors.card,
                                  title: Text(msg.title, style: const TextStyle(color: AppColors.text)),
                                  content: Text(msg.body, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                                  actions: [TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Close', style: TextStyle(color: AppColors.accent)),
                                  )],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
    );
  }
}
