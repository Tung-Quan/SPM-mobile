import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/server_config.dart';
import '../data/server_probe_repository.dart';

class ServerSettingsScreen extends ConsumerStatefulWidget {
  const ServerSettingsScreen({super.key});
  @override
  ConsumerState<ServerSettingsScreen> createState() =>
      _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends ConsumerState<ServerSettingsScreen> {
  final _form = GlobalKey<FormState>();
  late final _address = TextEditingController(
    text: ref.read(apiBaseUrlProvider),
  );
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final origin = AppConfig.normalizeApiBaseUrl(_address.text);
      final storage = await ref
          .read(serverProbeRepositoryProvider)
          .check(origin);
      if (!mounted) return;
      await ref.read(apiBaseUrlProvider.notifier).changeServer(origin);
      if (!mounted) return;
      setState(() => _message = 'Đã kết nối SPM · Dữ liệu: $storage');
    } catch (error) {
      if (mounted) {
        setState(
          () => _message = error is FormatException
              ? error.message
              : 'Không kết nối được API. Kiểm tra URL, Internet hoặc trạng thái máy chủ.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kết nối máy chủ')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.dns_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
            'API dùng chung với SPM Web',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Nhập URL máy chủ hiện tại. Nếu Cloudflare đổi địa chỉ, bạn có thể cập nhật tại đây. Phiên đăng nhập được lưu riêng cho từng máy chủ.',
          ),
          const SizedBox(height: 24),
          Form(
            key: _form,
            child: TextFormField(
              key: const Key('server-address'),
              controller: _address,
              enabled: !_busy,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Địa chỉ API',
                hintText: 'https://example.com',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                try {
                  AppConfig.normalizeApiBaseUrl(value ?? '');
                  return null;
                } on FormatException catch (error) {
                  return error.message;
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_done_outlined),
            label: Text(_busy ? 'Đang kiểm tra…' : 'Kiểm tra và lưu'),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(_message!, key: const Key('server-status')),
            ),
          const SizedBox(height: 24),
          SelectableText(
            'Đang dùng: ${ref.watch(apiBaseUrlProvider)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class ServerSettingsButton extends StatelessWidget {
  const ServerSettingsButton({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ServerSettingsScreen()),
    ),
    icon: const Icon(Icons.dns_outlined),
    label: const Text('Kết nối máy chủ'),
  );
}
