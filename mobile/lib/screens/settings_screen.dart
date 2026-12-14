import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../config/app_colors.dart';
import '../config/app_localizations.dart';
import '../config/constants.dart';
import '../config/server_config.dart';
import '../services/backend_service.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';
import '../providers/locale_provider.dart';
import '../services/api_key_service.dart';
import 'api_key_management_screen.dart';
import 'auth_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SyncService _syncService = SyncService();
  final BackendService _backendService = BackendService();
  String _currentLanguage = '';
  String _appVersion = '';
  Map<String, dynamic> _syncStatus = {};
  String _currentApiKey = '';
  String _backendUrl = '';
  Map<String, dynamic>? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    String language = StorageService.getLanguage();
    final activeApiKey = await ApiKeyService.getActiveApiKey();
    String apiKeyDisplay = activeApiKey != null
        ? '${activeApiKey.name} (${ApiKeyService.maskApiKey(activeApiKey.key)})'
        : 'Not configured — tap to add Gemini API key';

    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    Map<String, dynamic> syncStatus = await _syncService.getSyncStatus();
    final storedUser = await _backendService.getStoredUser();

    if (!mounted) return;
    setState(() {
      _currentLanguage = language;
      _currentApiKey = apiKeyDisplay;
      _backendUrl = ServerConfig.backendBaseUrl;
      _appVersion = packageInfo.version;
      _syncStatus = syncStatus;
      _currentUser = storedUser;
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(localizations.settings),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Language Section
          _buildSectionTitle(localizations.language),
          _buildSettingCard(
            icon: Icons.language,
            title: localizations.language,
            subtitle: _getLanguageName(_currentLanguage),
            onTap: _changeLanguage,
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),

          const SizedBox(height: 24),

          // API Key & Backend Section
          _buildSectionTitle('AI & Command Center'),
          _buildSettingCard(
            icon: _currentUser != null ? Icons.verified_user : Icons.login,
            title: _currentUser != null
                ? 'Account: ${_currentUser!['name'] ?? _currentUser!['username']}'
                : 'Sign In / Register Volunteer Account',
            subtitle: _currentUser != null
                ? '${_currentUser!['role'] ?? 'Relawan'} — Tap to sign out'
                : 'Anonymous citizen mode — sign in to sync updates & notes',
            onTap: _currentUser != null ? _confirmSignOut : _openAuthScreen,
            trailing: Icon(
              _currentUser != null ? Icons.logout : Icons.arrow_forward_ios,
              size: _currentUser != null ? 20 : 16,
            ),
          ),
          _buildSettingCard(
            icon: Icons.key,
            title: 'Manage Gemini API Keys',
            subtitle: _currentApiKey,
            onTap: _manageApiKeys,
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
          _buildSettingCard(
            icon: Icons.dns,
            title: 'Command Center Backend URL',
            subtitle: _backendUrl,
            onTap: _configureBackendUrl,
            trailing: const Icon(Icons.edit, size: 18),
          ),

          const SizedBox(height: 24),

          // Sync Section
          _buildSectionTitle('Sync'),
          _buildSettingCard(
            icon: Icons.sync,
            title: 'Sync Now',
            subtitle: _getSyncStatusText(),
            onTap: _performSync,
            trailing: _syncStatus['has_connection'] == true
                ? const Icon(Icons.cloud_done, color: AppColors.success)
                : const Icon(Icons.cloud_off, color: AppColors.warning),
          ),

          const SizedBox(height: 24),

          // About Section
          _buildSectionTitle(localizations.about),
          _buildSettingCard(
            icon: Icons.info,
            title: localizations.version,
            subtitle: _appVersion,
          ),
          _buildSettingCard(
            icon: Icons.description,
            title: 'About CivicSense',
            subtitle: 'Visual AI-Powered Civic Intelligence',
            onTap: _showAboutDialog,
          ),

          const SizedBox(height: 24),

          // Clear Data
          _buildSectionTitle('Data Management'),
          _buildSettingCard(
            icon: Icons.delete_sweep,
            title: 'Clear All Data',
            subtitle: 'Delete all local analysis and notes',
            onTap: _confirmClearData,
            iconColor: AppColors.error,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
    Color? iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Icon(icon, color: iconColor ?? AppColors.primary),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: subtitle != null ? Text(subtitle) : null,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  String _getLanguageName(String code) {
    switch (code) {
      case AppConstants.langEnglish:
        return 'English';
      case AppConstants.langIndonesian:
        return 'Bahasa Indonesia';
      case AppConstants.langJapanese:
        return '日本語';
      case AppConstants.langChinese:
        return '中文（台灣）';
      default:
        return 'English';
    }
  }

  String _getSyncStatusText() {
    if (_syncStatus.isEmpty) return 'Loading...';

    final bool hasConnection = (_syncStatus['has_connection'] as bool?) ?? false;
    final int pendingItems = (_syncStatus['pending_items'] as int?) ?? 0;
    final String? lastSync = _syncStatus['last_sync'] as String?;

    if (!hasConnection) {
      return 'Offline - $pendingItems items pending';
    }

    if (pendingItems > 0) {
      return '$pendingItems items pending sync';
    }

    if (lastSync != null) {
      return 'Last synced: ${_formatDate(DateTime.parse(lastSync))}';
    }

    return 'All synced';
  }

  String _formatDate(DateTime date) {
    Duration diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} minutes ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hours ago';
    } else {
      return '${diff.inDays} days ago';
    }
  }

  Future<void> _changeLanguage() async {
    developer.log('Opening language selection dialog', name: 'SettingsScreen');

    // Show dialog dengan pilihan bahasa
    String? selectedLang = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        contentPadding: const EdgeInsets.symmetric(vertical: 20),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLanguageOption('en', 'English', 'English'),
              const Divider(height: 1),
              _buildLanguageOption('id', 'Indonesian', 'Bahasa Indonesia'),
              const Divider(height: 1),
              _buildLanguageOption('ja', 'Japanese', '日本語'),
              const Divider(height: 1),
              _buildLanguageOption('zh', 'Chinese', '中文（台灣）'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selectedLang != null && mounted) {
      developer.log('User selected language: $selectedLang', name: 'SettingsScreen');

      final localeProvider =
          Provider.of<LocaleProvider>(context, listen: false);
      await localeProvider.setLocale(selectedLang);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Language changed to ${_getLanguageName(selectedLang)}'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      _loadSettings();
    }
  }

  // Widget untuk option bahasa di dialog
  Widget _buildLanguageOption(
      String code, String englishName, String nativeName) {
    bool isSelected = _currentLanguage == code;

    return ListTile(
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: isSelected ? AppColors.primary : Colors.grey[600],
      ),
      title: Text(
        nativeName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? AppColors.primary : Colors.black,
        ),
      ),
      subtitle: Text(
        englishName,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey[600],
        ),
      ),
      onTap: () => Navigator.pop(context, code),
    );
  }

  Future<void> _openAuthScreen() async {
    final signedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => const AuthScreen()),
    );
    if (signedIn == true) {
      _loadSettings();
    }
  }

  Future<void> _confirmSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Sign out from Command Center on this device? Local scans remain saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _backendService.logout();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Signed out successfully'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadSettings();
      }
    }
  }

  Future<void> _manageApiKeys() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const ApiKeyManagementScreen(),
      ),
    );
    _loadSettings();
  }

  Future<void> _configureBackendUrl() async {
    final controller = TextEditingController(text: ServerConfig.backendBaseUrl);
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Command Center Backend URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Base URL (https:// recommended)',
            hintText: 'https://civicsense.example.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save & Test'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (saved != null && saved.isNotEmpty) {
      if (!ServerConfig.isValidBackendUrl(saved)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid URL. Must start with https:// or http://'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      await ServerConfig.setBackendBaseUrl(saved);
      final reachable = await _backendService.testConnection();
      final cleartextWarn = ServerConfig.isCleartextNonLocal(saved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              reachable
                  ? (cleartextWarn
                      ? 'Connected (warning: using unencrypted HTTP on remote host).'
                      : 'Backend URL saved & connection verified!')
                  : 'Backend URL saved (server currently unreachable).',
            ),
            backgroundColor: reachable && !cleartextWarn
                ? AppColors.success
                : AppColors.warning,
          ),
        );
      }
      _loadSettings();
    }
  }

  Future<void> _performSync() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );

    Map<String, dynamic> result = await _syncService.syncAll();

    if (mounted) {
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']?.toString() ?? 'Sync completed'),
          backgroundColor:
              result['success'] == true ? AppColors.success : AppColors.error,
        ),
      );

      _loadSettings();
    }
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: _appVersion,
      applicationIcon: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.search, color: Colors.white, size: 30),
      ),
      children: const [
        SizedBox(height: 16),
        Text(
          'Visual AI-Powered Civic Intelligence Platform for Journalists and Investigators',
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 16),
        Text(
          'Powered by AI Vision',
          style: TextStyle(fontStyle: FontStyle.italic),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _confirmClearData() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will delete all local analysis history, notes, and offline queue. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await StorageService.clearAnalysisHistory();
      await StorageService.clearNotes();
      await StorageService.clearOfflineQueue();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All data cleared'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadSettings();
      }
    }
  }
}
