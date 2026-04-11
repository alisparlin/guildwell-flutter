import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../models/auth_models.dart';
import '../models/client_models.dart';

/// Central HTTP client mirroring the webclient's apiClient.js.
/// All methods are static; pass the [token] from AuthProvider.
class ApiClient {
  ApiClient._();

  static late final Dio _dio;

  static void init() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onError: (DioException e, ErrorInterceptorHandler handler) {
        handler.next(e);
      },
    ));
  }

  // ── Internal helpers ───────────────────────────────────────────────────────

  static Options _authOpts(String token) =>
      Options(headers: {'Authorization': 'Bearer $token'});

  static String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      // FastAPI validation errors: {"detail": [{"loc": [...], "msg": "...", "type": "..."}]}
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List && detail.isNotEmpty) {
        final messages = detail
            .whereType<Map>()
            .map((d) {
              final loc = (d['loc'] as List?)?.skip(1).join(' → ') ?? '';
              final msg = d['msg']?.toString() ?? '';
              return loc.isNotEmpty ? '$loc: $msg' : msg;
            })
            .where((s) => s.isNotEmpty)
            .join('\n');
        if (messages.isNotEmpty) return messages;
      }
      if (detail is Map && detail['message'] != null) return detail['message'] as String;
      final msg = data['message'];
      if (msg is String && msg.isNotEmpty) return msg;
      // Last resort: dump the whole response body as a string
      final status = e.response?.statusCode;
      return 'Server error${status != null ? ' ($status)' : ''}: ${data.toString()}';
    }
    if (data is String && data.isNotEmpty) return data;
    final status = e.response?.statusCode;
    return e.message?.isNotEmpty == true
        ? e.message!
        : 'Request failed${status != null ? ' (HTTP $status)' : ''}';
  }

  static Future<T> _wrap<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      throw Exception(_extractError(e));
    }
  }

  // ── Auth & Registration ────────────────────────────────────────────────────

  static Future<LoginResponse> login(String username, String password) =>
      _wrap(() async {
        final res = await _dio.post(ApiConfig.login, data: {
          'username': username,
          'password': password,
        });
        return LoginResponse.fromJson(res.data as Map<String, dynamic>);
      });

  static Future<LoginResponse> verify2fa(String tempToken, String code) =>
      _wrap(() async {
        final res = await _dio.post(ApiConfig.verify2fa, data: {
          'temp_token': tempToken,
          'code': code,
        });
        return LoginResponse.fromJson(res.data as Map<String, dynamic>);
      });

  static Future<void> requestPasswordReset(String email) =>
      _wrap(() async {
        await _dio.post(ApiConfig.passwordResetRequest, data: {'email': email});
      });

  static Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _wrap(() async {
        await _dio.post(ApiConfig.passwordResetConfirm, data: {
          'email': email,
          'code': code,
          'new_password': newPassword,
        });
      });

  // ── Client Profile ─────────────────────────────────────────────────────────

  static Future<ClientProfile> fetchClientProfile(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.clientsMe, options: _authOpts(token));
        return ClientProfile.fromJson(res.data as Map<String, dynamic>);
      });

  static Future<CompanyProfile> fetchCompanyProfile(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.companiesMe, options: _authOpts(token));
        return CompanyProfile.fromJson(res.data as Map<String, dynamic>);
      });

  static Future<void> changeClientPassword(
    String token, {
    required String currentPassword,
    required String newPassword,
  }) =>
      _wrap(() async {
        await _dio.post(ApiConfig.clientsMePassword,
            data: {'currentPassword': currentPassword, 'newPassword': newPassword},
            options: _authOpts(token));
      });

  static Future<void> changeCompanyPassword(
    String token, {
    required String currentPassword,
    required String newPassword,
  }) =>
      _wrap(() async {
        await _dio.post(ApiConfig.companiesMePassword,
            data: {'currentPassword': currentPassword, 'newPassword': newPassword},
            options: _authOpts(token));
      });

  // ── 2FA ───────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> fetch2faStatus(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companiesMeTwoFaStatus : ApiConfig.clientsMeTwoFaStatus;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<TwoFactorSetupResponse> setup2fa(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companiesMeTwoFaSetup : ApiConfig.clientsMeTwoFaSetup;
        final res = await _dio.post(endpoint, options: _authOpts(token));
        return TwoFactorSetupResponse.fromJson(res.data as Map<String, dynamic>);
      });

  static Future<void> enable2fa(String token, String code, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companiesMeTwoFaEnable : ApiConfig.clientsMeTwoFaEnable;
        await _dio.post(endpoint, data: {'code': code}, options: _authOpts(token));
      });

  static Future<void> disable2fa(String token, String code, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companiesMeTwoFaDisable : ApiConfig.clientsMeTwoFaDisable;
        await _dio.post(endpoint, data: {'code': code}, options: _authOpts(token));
      });

  // ── KYC ───────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> fetchKycStatus(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyKycStatus : ApiConfig.kycStatus;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<Map<String, dynamic>> createKycApplicant(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyKycApplicant : ApiConfig.kycApplicant;
        final res = await _dio.post(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<Map<String, dynamic>> fetchKycSdkToken(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyKycToken : ApiConfig.kycToken;
        final res = await _dio.post(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  // ── Documents ─────────────────────────────────────────────────────────────

  static Future<List<PendingDocument>> fetchPendingDocuments(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyDocumentsPending : ApiConfig.clientDocumentsPending;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        final list = res.data as List<dynamic>;
        return list.map((e) => PendingDocument.fromJson(e as Map<String, dynamic>)).toList();
      });

  static Future<void> acceptDocument(String token, String documentId, {bool isCompany = false}) =>
      _wrap(() async {
        final base = isCompany ? ApiConfig.companyDocuments : ApiConfig.clientDocuments;
        await _dio.post('$base/$documentId/accept', options: _authOpts(token));
      });

  static Future<List<dynamic>> fetchAcceptedDocuments(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyDocuments : ApiConfig.clientDocuments;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  // ── Terms ─────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> fetchTermsStatus(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companiesTermsStatus : ApiConfig.clientsTermsStatus;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<void> acceptTerms(String token, String termsVersion, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companiesTermsAccept : ApiConfig.clientsTermsAccept;
        await _dio.post(endpoint,
            data: {'terms_version': termsVersion}, options: _authOpts(token));
      });

  // ── Portfolio / Balance ────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> fetchPortfolioSummary(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyPortfolioSummary : ApiConfig.portfolioSummary;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  // ── Transactions ──────────────────────────────────────────────────────────

  static Future<List<dynamic>> fetchTransactionHistory(
    String token, {
    bool isCompany = false,
    Map<String, dynamic>? params,
  }) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyTransactionHistory : ApiConfig.transactionHistory;
        final res = await _dio.get(endpoint,
            queryParameters: params, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  // ── Trading ───────────────────────────────────────────────────────────────

  static Future<List<dynamic>> fetchTradingHistory(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyTradingHistory : ApiConfig.tradingHistory;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  static Future<Map<String, dynamic>> fetchTradingAccount(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyTradingAccount : ApiConfig.tradingAccount;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<List<dynamic>> fetchTradingMarkets(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyTradingMarkets : ApiConfig.tradingMarkets;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  static Future<Map<String, dynamic>> requestRfq(
      String token, Map<String, dynamic> payload) =>
      _wrap(() async {
        final res = await _dio.post(ApiConfig.companyTradingRfq,
            data: payload, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<Map<String, dynamic>> executeTrade(
      String token, Map<String, dynamic> payload) =>
      _wrap(() async {
        final res = await _dio.post(ApiConfig.companyTradingExecute,
            data: payload, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  // ── Bank Accounts ─────────────────────────────────────────────────────────

  static Future<List<dynamic>> fetchBankAccounts(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyBankAccounts : ApiConfig.clientBankAccounts;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  // ── Wallets ───────────────────────────────────────────────────────────────

  static Future<List<dynamic>> fetchWallets(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyWallets : ApiConfig.clientWallets;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  // ── Beneficiaries ─────────────────────────────────────────────────────────

  static Future<List<dynamic>> fetchBeneficiaries(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyBeneficiaries : ApiConfig.beneficiariesMe;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  // ── Payments ──────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> sendPayment(
      String token, Map<String, dynamic> payload, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.sendCompanyPayment : ApiConfig.sendPayment;
        final res = await _dio.post(endpoint, data: payload, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  // ── Inbox ─────────────────────────────────────────────────────────────────

  static Future<List<InboxMessage>> fetchInboxMessages(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.inboxMessages, options: _authOpts(token));
        final list = res.data as List<dynamic>;
        return list.map((e) => InboxMessage.fromJson(e as Map<String, dynamic>)).toList();
      });

  static Future<int> fetchInboxUnreadCount(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.inboxUnreadCount, options: _authOpts(token));
        return (res.data as Map<String, dynamic>)['unread_count'] as int? ?? 0;
      });

  static Future<void> markMessageRead(String token, String messageId) =>
      _wrap(() async {
        await _dio.post('${ApiConfig.inboxMessages}/$messageId/read', options: _authOpts(token));
      });

  // ── Company Users ─────────────────────────────────────────────────────────

  static Future<List<ClientProfile>> fetchCompanyUsers(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.companiesMeUsers, options: _authOpts(token));
        final list = res.data as List<dynamic>;
        return list.map((e) => ClientProfile.fromJson(e as Map<String, dynamic>)).toList();
      });

  static Future<ClientProfile> createCompanyUser(
      String token, Map<String, dynamic> payload) =>
      _wrap(() async {
        final res = await _dio.post(ApiConfig.companiesMeUsers,
            data: payload, options: _authOpts(token));
        return ClientProfile.fromJson(res.data as Map<String, dynamic>);
      });

  // ── Opportunities ─────────────────────────────────────────────────────────

  static Future<List<dynamic>> fetchOpportunities(String token, {bool isCompany = false}) =>
      _wrap(() async {
        final endpoint = isCompany ? ApiConfig.companyOpportunitiesMe : ApiConfig.opportunitiesMe;
        final res = await _dio.get(endpoint, options: _authOpts(token));
        return res.data as List<dynamic>;
      });

  // ── Introducer ────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> fetchIntroducerProfile(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.introducersProfile, options: _authOpts(token));
        return res.data as Map<String, dynamic>;
      });

  static Future<List<dynamic>> fetchReferrals(String token) =>
      _wrap(() async {
        final res = await _dio.get(ApiConfig.introducersReferrals, options: _authOpts(token));
        return res.data as List<dynamic>;
      });
}
