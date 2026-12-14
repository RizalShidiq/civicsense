import 'package:flutter/material.dart';
import '../config/app_colors.dart';
import '../models/api_key_model.dart';
import '../services/api_key_service.dart';

class ApiKeyManagementScreen extends StatefulWidget {
  const ApiKeyManagementScreen({super.key});

  @override
  State<ApiKeyManagementScreen> createState() => _ApiKeyManagementScreenState();
}

class _ApiKeyManagementScreenState extends State<ApiKeyManagementScreen> {
  List<ApiKeyModel> _apiKeys = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadApiKeys();
  }

  Future<void> _loadApiKeys() async {
    setState(() => _isLoading = true);
    try {
      final apiKeys = await ApiKeyService.getAllApiKeys();
      if (!mounted) return;
      setState(() {
        _apiKeys = apiKeys;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading API keys: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _addNewApiKey() async {
    final newKey = await Navigator.push<ApiKeyModel>(
      context,
      MaterialPageRoute<ApiKeyModel>(builder: (_) => const AddApiKeyScreen()),
    );
    if (newKey != null) {
      await ApiKeyService.addApiKey(newKey);
      await _loadApiKeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gemini API key stored securely'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _editApiKey(ApiKeyModel apiKey) async {
    final updatedKey = await Navigator.push<ApiKeyModel>(
      context,
      MaterialPageRoute<ApiKeyModel>(builder: (_) => AddApiKeyScreen(apiKey: apiKey)),
    );
    if (updatedKey != null) {
      await ApiKeyService.updateApiKey(updatedKey);
      await _loadApiKeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API key updated'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _deleteApiKey(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete API Key'),
        content: const Text('Are you sure you want to delete this API key?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ApiKeyService.deleteApiKey(id);
      await _loadApiKeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API key deleted'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }

  Future<void> _activateApiKey(String id) async {
    await ApiKeyService.setActiveApiKey(id);
    await _loadApiKeys();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API key activated'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Gemini API Keys'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ElevatedButton.icon(
                  onPressed: _addNewApiKey,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Gemini API Key'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Text(
                    'Your Google Gemini API keys are stored encrypted on this device using '
                    'platform secure storage and transmitted via the x-goog-api-key header.',
                    style: TextStyle(fontSize: 12, color: AppColors.primary),
                  ),
                ),
                const SizedBox(height: 20),
                if (_apiKeys.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No Gemini API keys configured yet.',
                        style: TextStyle(fontSize: 15, color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ..._apiKeys.map(_buildApiKeyCard),
              ],
            ),
    );
  }

  Widget _buildApiKeyCard(ApiKeyModel apiKey) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: apiKey.isActive
            ? Border.all(color: AppColors.primary, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        title: Row(
          children: [
            Expanded(
              child: Text(
                apiKey.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (apiKey.isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            'Key: ${ApiKeyService.maskApiKey(apiKey.key)}',
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'activate') _activateApiKey(apiKey.id);
            if (value == 'edit') _editApiKey(apiKey);
            if (value == 'delete') _deleteApiKey(apiKey.id);
          },
          itemBuilder: (_) => [
            if (!apiKey.isActive)
              const PopupMenuItem(value: 'activate', child: Text('Activate')),
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }
}

class AddApiKeyScreen extends StatefulWidget {
  final ApiKeyModel? apiKey;
  const AddApiKeyScreen({super.key, this.apiKey});

  @override
  State<AddApiKeyScreen> createState() => _AddApiKeyScreenState();
}

class _AddApiKeyScreenState extends State<AddApiKeyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _keyController = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    if (widget.apiKey != null) {
      _nameController.text = widget.apiKey!.name;
      _keyController.text = widget.apiKey!.key;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final model = widget.apiKey != null
        ? widget.apiKey!.copyWith(
            name: _nameController.text.trim(),
            key: _keyController.text.trim(),
          )
        : ApiKeyService.createNewApiKey(
            name: _nameController.text.trim(),
            key: _keyController.text.trim(),
          );
    Navigator.pop(context, model);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.apiKey != null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Gemini API Key' : 'Add Gemini API Key'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Key Label',
                hintText: 'e.g., Personal Gemini Key',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter a label' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _keyController,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Google Gemini API Key',
                hintText: 'Paste key from Google AI Studio',
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 10) ? 'Enter a valid API key' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(isEdit ? 'Update Key' : 'Save Securely'),
            ),
          ],
        ),
      ),
    );
  }
}
