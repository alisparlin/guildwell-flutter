import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/client_models.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';

class DocumentsState {
  final List<PendingDocument> pending;
  final bool loading;
  final String? error;

  const DocumentsState({this.pending = const [], this.loading = false, this.error});

  bool get hasPending => pending.isNotEmpty;
}

class DocumentsNotifier extends StateNotifier<DocumentsState> {
  final Ref _ref;

  DocumentsNotifier(this._ref) : super(const DocumentsState()) {
    load();
  }

  Future<void> load() async {
    final auth = _ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    state = const DocumentsState(loading: true);
    try {
      final docs = await ApiClient.fetchPendingDocuments(
        auth.token!,
        isCompany: auth.isCompany,
      );
      state = DocumentsState(pending: docs);
    } catch (e) {
      state = DocumentsState(error: e.toString());
    }
  }

  Future<void> accept(String documentId) async {
    final auth = _ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    try {
      await ApiClient.acceptDocument(auth.token!, documentId,
          isCompany: auth.isCompany);
      await load();
    } catch (_) {}
  }
}

final documentsProvider =
    StateNotifierProvider<DocumentsNotifier, DocumentsState>((ref) {
  // Reload whenever auth changes
  ref.watch(authProvider);
  return DocumentsNotifier(ref);
});
