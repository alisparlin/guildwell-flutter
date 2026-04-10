import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../providers/documents_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_card.dart';
import '../widgets/gw_button.dart';

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsProvider);
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Pending Documents'),
        leading: BackButton(onPressed: () => context.go('/home')),
      ),
      body: docs.loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : docs.pending.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_circle_outline, color: AppColors.accent, size: 48),
                      const SizedBox(height: 12),
                      const Text('All documents accepted.', style: TextStyle(color: AppColors.text, fontSize: 15)),
                      const SizedBox(height: 20),
                      TextButton(onPressed: () => context.go('/home'), child: const Text('Go home', style: TextStyle(color: AppColors.accent))),
                    ],
                  ))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('You must accept the following documents to continue.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: 14),
                    ...docs.pending.map((doc) => GwCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(doc.name, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 14)),
                        if (doc.version != null) ...[
                          const SizedBox(height: 4),
                          Text('Version ${doc.version}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        ],
                        const SizedBox(height: 12),
                        GwButton(
                          label: 'Accept',
                          onPressed: () => ref.read(documentsProvider.notifier).accept(doc.documentId),
                        ),
                      ]),
                    )),
                  ],
                ),
    );
  }
}
