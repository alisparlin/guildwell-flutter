import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  ApiConfig._();

  static String get baseUrl {
    final env = dotenv.env['API_BASE_URL'] ?? '';
    if (env.isNotEmpty) return env;
    return 'http://localhost:8000/api/v1';
  }

  static String get sumsubIframeUrl =>
      dotenv.env['SUMSUB_IFRAME_URL'] ?? 'https://api.sumsub.com';

  // Endpoints
  static const String login = '/auth/login';
  static const String verify2fa = '/auth/2fa/verify';
  static const String passwordResetRequest = '/auth/password-reset/request';
  static const String passwordResetConfirm = '/auth/password-reset/confirm';

  static const String clientsMe = '/clients/me';
  static const String clientsMePassword = '/clients/me/password';
  static const String clientsMeInternalStatus = '/clients/me/internal-status';
  static const String clientsMeTwoFaStatus = '/clients/me/2fa/status';
  static const String clientsMeTwoFaSetup = '/clients/me/2fa/setup';
  static const String clientsMeTwoFaEnable = '/clients/me/2fa/enable';
  static const String clientsMeTwoFaDisable = '/clients/me/2fa/disable';
  static const String clientsTermsAccept = '/clients/me/terms-and-conditions/accept';
  static const String clientsTermsStatus = '/clients/me/terms-and-conditions';

  static const String companiesMe = '/companies/me';
  static const String companiesMeUsers = '/companies/me/users';
  static const String companiesMePassword = '/companies/me/password';
  static const String companiesMeTwoFaStatus = '/companies/me/2fa/status';
  static const String companiesMeTwoFaSetup = '/companies/me/2fa/setup';
  static const String companiesMeTwoFaEnable = '/companies/me/2fa/enable';
  static const String companiesMeTwoFaDisable = '/companies/me/2fa/disable';
  static const String companiesTermsAccept = '/companies/me/terms-and-conditions/accept';
  static const String companiesTermsStatus = '/companies/me/terms-and-conditions';

  static const String kycApplicant = '/kyc/applicant';
  static const String kycToken = '/kyc/token';
  static const String kycStatus = '/kyc/status';
  static const String companyKycApplicant = '/company-kyc/applicant';
  static const String companyKycToken = '/company-kyc/token';
  static const String companyKycStatus = '/company-kyc/status';

  static const String clientDocumentsPending = '/clients/me/documents/pending';
  static const String clientDocuments = '/clients/me/documents';
  static const String companyDocumentsPending = '/companies/me/documents/pending';
  static const String companyDocuments = '/companies/me/documents';

  static const String clientBankAccounts = '/client-bank-accounts/me';
  static const String companyBankAccounts = '/company/bank-accounts/me';

  static const String clientWallets = '/client-wallets/me';
  static const String companyWallets = '/company/wallets/me';

  static const String beneficiariesMe = '/beneficiaries/me';
  static const String companyBeneficiaries = '/beneficiaries/company/me';

  static const String tradingMarkets = '/trading/markets';
  static const String tradingAccount = '/trading/account';
  static const String tradingHistory = '/trading/history';
  static const String companyTradingAccount = '/company/trading/account';
  static const String companyTradingHistory = '/company/trading/history';
  static const String companyTradingMarkets = '/company/trading/markets';
  static const String companyTradingRfq = '/company/trading/rfq';
  static const String companyTradingExecute = '/company/trading/execute';

  static const String portfolioSummary = '/transaction-checks/summary';
  static const String companyPortfolioSummary = '/company/transaction-checks/summary';
  static const String transactionHistory = '/transaction-checks/history';
  static const String companyTransactionHistory = '/company/transaction-checks/history';

  static const String sendPayment = '/payments/send';
  static const String sendCompanyPayment = '/company/payments/send';

  static const String opportunitiesMe = '/opportunities/me';
  static const String companyOpportunitiesMe = '/company/opportunities/me';

  static const String introducersProfile = '/introducers/profile';
  static const String introducersReferrals = '/introducers/referrals';

  static const String inboxMessages = '/notifications/inbox';
  static const String inboxUnreadCount = '/notifications/inbox/unread-count';

  static const String styleSettings = '/style-settings';
  static const String termsMetadata = '/terms-and-conditions/metadata';
  static const String clientTypesAvailable = '/client-types/available';
}
