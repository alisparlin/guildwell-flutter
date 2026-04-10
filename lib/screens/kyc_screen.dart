import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../config/api_config.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';
import '../widgets/gw_button.dart';

class KycScreen extends ConsumerStatefulWidget {
  const KycScreen({super.key});

  @override
  ConsumerState<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends ConsumerState<KycScreen> {
  bool _loading = true;
  String? _error;
  String? _sdkToken;
  String? _flowName;
  bool _started = false;
  WebViewController? _webController;

  @override
  void initState() {
    super.initState();
    _prepareKyc();
  }

  Future<void> _prepareKyc() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      // Ensure applicant exists
      await ApiClient.createKycApplicant(auth.token!, isCompany: auth.isCompany);
      // Get SDK token
      final tokenData = await ApiClient.fetchKycSdkToken(auth.token!, isCompany: auth.isCompany);
      if (mounted) {
        setState(() {
          _sdkToken = tokenData['token'] as String?;
          _flowName = tokenData['flow_name'] as String?;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  void _startVerification() {
    final token = _sdkToken;
    if (token == null) return;
    final url = '${ApiConfig.sumsubIframeUrl}/idensic/static/sns-websdk-builder.js';
    // Build a simple HTML page that loads the Sumsub WebSDK
    final html = '''
<!DOCTYPE html>
<html>
<head><meta name="viewport" content="width=device-width, initial-scale=1"><style>body{margin:0;background:#0d1117;}</style></head>
<body>
<script src="$url"></script>
<div id="sumsub-websdk-container"></div>
<script>
  const snsWebSdk = window.snsWebSdk;
  snsWebSdk.init("$token", () => Promise.resolve("$token"))
    .withConf({ lang: "en", flowName: "${_flowName ?? 'basic-kyc'}" })
    .withOptions({ addViewportTag: false })
    .on("idCheck.onStepCompleted", (payload) => window.flutter_inappwebview?.callHandler("stepCompleted", JSON.stringify(payload)))
    .on("idCheck.onApplicantStatusChanged", (payload) => window.flutter_inappwebview?.callHandler("statusChanged", JSON.stringify(payload)))
    .build()
    .launch("#sumsub-websdk-container");
</script>
</body>
</html>
''';
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadHtmlString(html);
    setState(() { _webController = controller; _started = true; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Identity Verification'),
        leading: BackButton(onPressed: () => context.go('/account')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    ErrorBanner(message: _error!),
                    const SizedBox(height: 16),
                    GwButton(label: 'Retry', onPressed: _prepareKyc),
                  ]))
              : _started && _webController != null
                  ? WebViewWidget(controller: _webController!)
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(Icons.verified_user_outlined, color: AppColors.accent, size: 56),
                          const SizedBox(height: 20),
                          const Text('Identity Verification',
                              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 10),
                          const Text(
                              'Complete your KYC verification to access all features. You will need a valid ID document and a selfie.',
                              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 32),
                          GwButton(label: 'Start verification', onPressed: _startVerification),
                        ],
                      ),
                    ),
    );
  }
}
