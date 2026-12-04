
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/android_release_service.dart';

class AndroidReleaseScreen extends StatefulWidget {
  const AndroidReleaseScreen({super.key});

  @override
  State<AndroidReleaseScreen> createState() =>
      _AndroidReleaseScreenState();
}

class _AndroidReleaseScreenState
    extends State<AndroidReleaseScreen> {
  final _tokenController = TextEditingController();

  bool _loading = true;
  bool _testing = false;
  bool _publishing = false;
  bool _showToken = false;
  bool _hasSavedToken = false;

  String _status = 'Ready';
  String? _error;
  String? _connection;
  AndroidSyncResult? _result;

  @override
  void initState() {
    super.initState();
    _loadSavedToken();
  }

  Future<void> _loadSavedToken() async {
    try {
      final token =
          await AndroidReleaseService.instance.readSavedToken();

      if (!mounted) return;

      setState(() {
        _hasSavedToken = token != null && token.isNotEmpty;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Could not read saved GitHub credentials: $e';
      });
    }
  }

  Future<String?> _getToken() async {
    final entered = _tokenController.text.trim();

    if (entered.isNotEmpty) {
      return entered;
    }

    return AndroidReleaseService.instance.readSavedToken();
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _error = null;
      _connection = null;
    });

    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw StateError('Enter your GitHub token first.');
      }

      final result =
          await AndroidReleaseService.instance.testConnection(token);

      if (!mounted) return;

      setState(() {
        _connection = result;
        _testing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = _cleanError(e);
        _testing = false;
      });
    }
  }

  Future<void> _saveToken() async {
    final token = _tokenController.text.trim();

    if (token.isEmpty) {
      setState(() {
        _error = 'Enter a GitHub token first.';
      });
      return;
    }

    setState(() {
      _testing = true;
      _error = null;
    });

    try {
      final connection =
          await AndroidReleaseService.instance.testConnection(token);

      await AndroidReleaseService.instance.saveToken(token);

      if (!mounted) return;

      setState(() {
        _hasSavedToken = true;
        _connection = connection;
        _tokenController.clear();
        _testing = false;
      });

      _message('GitHub token saved securely.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _testing = false;
        _error = _cleanError(e);
      });
    }
  }

  Future<void> _deleteToken() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove GitHub token?'),
        content: const Text(
          'The saved GitHub credential will be removed '
          'from this computer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await AndroidReleaseService.instance.deleteSavedToken();

    if (!mounted) return;

    setState(() {
      _hasSavedToken = false;
      _connection = null;
      _tokenController.clear();
    });

    _message('Saved GitHub token removed.');
  }

  Future<void> _startPublishing() async {
    if (_publishing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish Android update'),
        content: const Text(
          'The current Windows bibliography will be sent '
          'to the Android repository.\n\n'
          'The Android build will start automatically. '
          'Continue only if the local catalog has been checked '
          'and backed up.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm and Publish'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _publishing = true;
      _error = null;
      _result = null;
      _status = 'Preparing catalog...';
    });

    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw StateError('GitHub token is required.');
      }

      final result =
          await AndroidReleaseService.instance.synchronizeAndBuild(
        token: token,
        onProgress: (message) {
          if (!mounted) return;
          setState(() => _status = message);
        },
      );

      if (!mounted) return;

      setState(() {
        _result = result;
        _publishing = false;
        _status = 'Android release completed successfully.';
      });

      _message('New Android version is ready.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _publishing = false;
        _error = _cleanError(e);
        _status = 'Publishing failed.';
      });
    }
  }

  String _cleanError(Object error) {
    return error
        .toString()
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Exception: ', '');
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com') {
      _message('Invalid GitHub link.');
      return;
    }

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && mounted) {
      _message('Could not open the link.');
    }
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }

  Widget _resultRow(String title, int value) {
    return ListTile(
      dense: true,
      title: Text(title),
      trailing: Text(
        value.toString(),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Android Update & Release'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Android Repository'),
                        const ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.code),
                          title: Text('Aminbookhouse'),
                          subtitle: Text(
                            'github.com/izadimbi-wq/Aminbookhouse',
                          ),
                        ),
                        const Divider(),
                        const ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.account_tree_outlined),
                          title: Text('Branch'),
                          subtitle: Text('main'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('GitHub Authentication'),
                        Text(
                          _hasSavedToken
                              ? 'A GitHub token is saved securely.'
                              : 'No GitHub token has been saved.',
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _tokenController,
                          obscureText: !_showToken,
                          enabled: !_publishing && !_testing,
                          decoration: InputDecoration(
                            labelText: 'GitHub Personal Access Token',
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _showToken = !_showToken;
                                });
                              },
                              icon: Icon(
                                _showToken
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed:
                                  _testing || _publishing
                                      ? null
                                      : _testConnection,
                              icon: const Icon(Icons.link),
                              label: const Text('Test Connection'),
                            ),
                            FilledButton.icon(
                              onPressed:
                                  _testing || _publishing
                                      ? null
                                      : _saveToken,
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Save Token'),
                            ),
                            if (_hasSavedToken)
                              TextButton.icon(
                                onPressed:
                                    _publishing || _testing
                                        ? null
                                        : _deleteToken,
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Remove Token'),
                              ),
                          ],
                        ),
                        if (_connection != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(_connection!)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Publish New Android Version'),
                        const Text(
                          'The local Windows bibliography will be '
                          'synchronized with GitHub. GitHub Actions '
                          'will then build the Android APK.',
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed:
                                _publishing || _testing
                                    ? null
                                    : _startPublishing,
                            icon: const Icon(Icons.rocket_launch),
                            label: const Text(
                              'Synchronize and Build Android APK',
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Build Status',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (_publishing)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              Icon(
                                _result != null
                                    ? Icons.check_circle
                                    : Icons.info_outline,
                                color: _result != null
                                    ? colors.primary
                                    : colors.secondary,
                              ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(_status)),
                          ],
                        ),
                        if (_publishing) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(),
                          const SizedBox(height: 8),
                          const Text(
                            'Please keep this window open until '
                            'the operation finishes.',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: colors.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: colors.onErrorContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SelectableText(
                              _error!,
                              style: TextStyle(
                                color: colors.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_result != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Published Version'),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.verified,
                              color: Colors.green,
                            ),
                            title: Text(_result!.version),
                            subtitle: const Text(
                              'Android APK successfully published',
                            ),
                          ),
                          const Divider(),
                          _resultRow('New records', _result!.added),
                          _resultRow(
                            'Updated records',
                            _result!.updated,
                          ),
                          _resultRow(
                            'Deleted records',
                            _result!.deleted,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _openLink(
                                _result!.downloadUrl,
                              ),
                              icon: const Icon(Icons.download),
                              label: const Text('Download Android APK'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _openLink(
                              _result!.releaseUrl,
                            ),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('View GitHub Release'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _openLink(
                              _result!.workflowUrl,
                            ),
                            icon: const Icon(Icons.build_outlined),
                            label: const Text('View Build Details'),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: _result!.downloadUrl,
                                ),
                              );
                              _message('Download link copied.');
                            },
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy Download Link'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
