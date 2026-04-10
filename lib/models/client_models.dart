/// Client / user data models mirroring ClientOut and related schemas.

class ClientProfile {
  final String id;
  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final String? dateOfBirth;
  final String country;
  final String? city;
  final String? phoneNumber;
  final String userType;
  final String status;
  final String finalInternalStatus;
  final bool kycApproved;
  final String? clientTypeName;
  final String? currencyCode;
  final double commission;
  final bool totpEnabled;
  final bool termsAccepted;
  final String? termsAcceptedAt;
  final String? companyId;
  final String createdAt;

  const ClientProfile({
    required this.id,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.dateOfBirth,
    required this.country,
    this.city,
    this.phoneNumber,
    required this.userType,
    required this.status,
    required this.finalInternalStatus,
    required this.kycApproved,
    this.clientTypeName,
    this.currencyCode,
    required this.commission,
    required this.totpEnabled,
    required this.termsAccepted,
    this.termsAcceptedAt,
    this.companyId,
    required this.createdAt,
  });

  String get displayName => '$firstName $lastName'.trim();
  bool get isActive => status == 'active';
  bool get isPendingRegistration => status == 'pending_registration';

  factory ClientProfile.fromJson(Map<String, dynamic> json) => ClientProfile(
        id: json['id'] as String? ?? '',
        username: json['username'] as String? ?? '',
        firstName: json['first_name'] as String? ?? '',
        lastName: json['last_name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        dateOfBirth: json['date_of_birth'] as String?,
        country: json['country'] as String? ?? '',
        city: json['city'] as String?,
        phoneNumber: json['phone_number'] as String?,
        userType: json['user_type'] as String? ?? '',
        status: json['status'] as String? ?? '',
        finalInternalStatus: json['final_internal_status'] as String? ?? '',
        kycApproved: (json['kyc_status'] as String?) == 'APPROVED',
        clientTypeName: json['client_type_name'] as String?,
        currencyCode: json['currency_code'] as String?,
        commission: double.tryParse(json['commission']?.toString() ?? '0') ?? 0,
        totpEnabled: json['totp_enabled'] as bool? ?? false,
        termsAccepted: json['terms_accepted'] as bool? ?? false,
        termsAcceptedAt: json['terms_accepted_at'] as String?,
        companyId: json['company_id'] as String?,
        createdAt: json['created_at'] as String? ?? '',
      );
}

class CompanyProfile {
  final String id;
  final String? username;
  final String legalName;
  final String? dbaName;
  final String email;
  final String? phoneNumber;
  final String country;
  final String? city;
  final String? currencyCode;
  final double commission;
  final bool totpEnabled;
  final bool termsAccepted;
  final String? clientTypeName;
  final String finalInternalStatus;
  final String createdAt;

  const CompanyProfile({
    required this.id,
    this.username,
    required this.legalName,
    this.dbaName,
    required this.email,
    this.phoneNumber,
    required this.country,
    this.city,
    this.currencyCode,
    required this.commission,
    required this.totpEnabled,
    required this.termsAccepted,
    this.clientTypeName,
    required this.finalInternalStatus,
    required this.createdAt,
  });

  String get displayName {
    if (dbaName != null && dbaName!.isNotEmpty && dbaName != legalName) {
      return '$legalName ($dbaName)';
    }
    return legalName;
  }

  factory CompanyProfile.fromJson(Map<String, dynamic> json) => CompanyProfile(
        id: json['id'] as String? ?? '',
        username: json['username'] as String?,
        legalName: json['legal_name'] as String? ?? '',
        dbaName: json['dba_name'] as String?,
        email: json['email'] as String? ?? '',
        phoneNumber: json['phone_number'] as String?,
        country: json['country'] as String? ?? '',
        city: json['city'] as String?,
        currencyCode: json['currency_code'] as String?,
        commission: double.tryParse(json['commission']?.toString() ?? '0') ?? 0,
        totpEnabled: json['totp_enabled'] as bool? ?? false,
        termsAccepted: json['terms_accepted'] as bool? ?? false,
        clientTypeName: json['client_type_name'] as String?,
        finalInternalStatus: json['final_internal_status'] as String? ?? '',
        createdAt: json['created_at'] as String? ?? '',
      );
}

class KycStatus {
  final String status;
  final String? provider;
  final String? applicantId;
  final String? lastUpdatedAt;

  const KycStatus({
    required this.status,
    this.provider,
    this.applicantId,
    this.lastUpdatedAt,
  });

  String get normalized => (status).toUpperCase();
  bool get isApproved => normalized == 'APPROVED';
  bool get isInProgress => normalized == 'IN_PROGRESS';
  bool get isPendingReview => normalized == 'PENDING_REVIEW';
  bool get needsAction =>
      normalized == 'RESUBMISSION_REQUESTED' || normalized == 'REJECTED';
  bool get notStarted => normalized == 'NOT_STARTED';

  String get friendlyLabel => switch (normalized) {
        'NOT_STARTED' => 'Not started',
        'IN_PROGRESS' => 'In progress',
        'PENDING_REVIEW' => 'Pending review',
        'APPROVED' => 'Approved',
        'REJECTED' => 'Rejected',
        'RESUBMISSION_REQUESTED' => 'Action required',
        'ERROR' => 'Error',
        _ => status,
      };

  factory KycStatus.fromJson(Map<String, dynamic> json) => KycStatus(
        status: json['kyc_status'] as String? ?? json['status'] as String? ?? 'NOT_STARTED',
        provider: json['provider'] as String?,
        applicantId: json['applicant_id'] as String?,
        lastUpdatedAt: json['last_updated_at'] as String?,
      );
}

class InboxMessage {
  final String id;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;

  const InboxMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory InboxMessage.fromJson(Map<String, dynamic> json) => InboxMessage(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        isRead: json['is_read'] as bool? ?? false,
        createdAt: json['created_at'] as String? ?? '',
      );
}

class PendingDocument {
  final String documentId;
  final String name;
  final String documentType;
  final String? version;

  const PendingDocument({
    required this.documentId,
    required this.name,
    required this.documentType,
    this.version,
  });

  factory PendingDocument.fromJson(Map<String, dynamic> json) => PendingDocument(
        documentId: json['document_id'] as String? ?? json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        documentType: json['document_type'] as String? ?? '',
        version: json['version'] as String?,
      );
}
