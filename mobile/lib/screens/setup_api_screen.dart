import 'package:flutter/material.dart';
import '../config/app_colors.dart';
import '../config/server_config.dart';
import '../services/api_key_service.dart';
import '../services/backend_service.dart';
import '../services/storage_service.dart';
import 'auth_screen.dart';
import 'camera_screen.dart';

/// First-launch onboarding screen: configure Gemini API key (stored encrypted)
/// and CivicSense Unified Backend URL.
class SetupApiScreen extends StatefulWidget {
  const SetupApiScreen({super.key});

  @override
  State<SetupApiScreen> createState() => _SetupApiScreenState();
}

class _SetupApiScreenState extends State<SetupApiScreen> {
  final _apiKeyController = TextEditingController();
  final _backendController = TextEditingController();
  final BackendService _backendService = BackendService();
  bool _isSaving = false;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _backendController.text = ServerConfig.backendBaseUrl;
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _backendController.dispose();
    super.dispose();
  }

  Future<void> _completeSetup({bool skipKey = false}) async {
    setState(() => _isSaving = true);
    try {
      final url = _backendController.text.trim();
      if (url.isNotEmpty) {
        if (!ServerConfig.isValidBackendUrl(url)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Backend URL must start with https:// or http://'),
                backgroundColor: AppColors.error,
              ),
            );
          }
          setState(() => _isSaving = false);
          return;
        }
        await ServerConfig.setBackendBaseUrl(url);
      }

      if (!skipKey) {
        final rawKey = _apiKeyController.text.trim();
        if (rawKey.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please enter a Gemini API key or tap Skip.'),
                backgroundColor: AppColors.warning,
              ),
            );
          }
          setState(() => _isSaving = false);
          return;
        }
        final keyModel = ApiKeyService.createNewApiKey(
          name: 'Primary Gemini Key',
          key: rawKey,
        );
        await ApiKeyService.addApiKey(keyModel);
        await ApiKeyService.setActiveApiKey(keyModel.id);
      }

      await StorageService.setFirstLaunch(false);
      if (!mounted) return;
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(builder: (_) => const CameraScreen()),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _testBackend() async {
    final url = _backendController.text.trim();
    if (!ServerConfig.isValidBackendUrl(url)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid URL starting with https:// or http://'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    await ServerConfig.setBackendBaseUrl(url);
    final ok = await _backendService.testConnection();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Connected to CivicSense Command Center!'
              : 'Could not reach backend (offline mode remains available).',
        ),
        backgroundColor: ok ? AppColors.success : AppColors.warning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Setup CivicSense'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.security, size: 56, color: AppColors.primary),
          const SizedBox(height: 16),
          const Text(
            'Connect AI & Command Center',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your Google Gemini API key (encrypted on-device) and point to your '
            'CivicSense backend server to sync Visual AI reports.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.black54, height: 1.4),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureKey,
            decoration: InputDecoration(
              labelText: 'Google Gemini API Key',
              hintText: 'AIza...',
              prefixIcon: const Icon(Icons.key),
              suffixIcon: IconButton(
                icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscureKey = !_obscureKey),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _backendController,
            decoration: InputDecoration(
              labelText: 'CivicSense Backend URL',
              hintText: 'http://10.0.2.2:8080',
              prefixIcon: const Icon(Icons.dns),
              suffixIcon: IconButton(
                icon: const Icon(Icons.wifi_find),
                tooltip: 'Test connection',
                onPressed: _testBackend,
              ),
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _isSaving ? null : () => _completeSetup(skipKey: false),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Save & Launch Camera'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isSaving
                ? null
                : () async {
                    final url = _backendController.text.trim();
                    if (ServerConfig.isValidBackendUrl(url)) {
                      await ServerConfig.setBackendBaseUrl(url);
                    }
                    if (!mounted) return;
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(builder: (_) => const AuthScreen()),
                    );
                  },
            icon: const Icon(Icons.login),
            label: const Text('Sign In / Register Volunteer Account (Optional)'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _isSaving ? null : () => _completeSetup(skipKey: true),
            child: const Text('Skip for Now (Configure Later in Settings)'),
          ),
        ],
      ),
    );
  }
}
