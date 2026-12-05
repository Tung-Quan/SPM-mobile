import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/classroom_monitoring_repository.dart';
import '../../tutor/presentation/widgets/tutor_ui.dart';

class IssueInspectionScreen extends ConsumerStatefulWidget {
  const IssueInspectionScreen({
    required this.caseId,
    this.onContentShown,
    super.key,
  });
  final String caseId;
  final Future<void> Function()? onContentShown;
  @override
  ConsumerState<IssueInspectionScreen> createState() =>
      _IssueInspectionScreenState();
}

class _IssueInspectionScreenState extends ConsumerState<IssueInspectionScreen> {
  ApiObject? _data;
  Object? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _data = null;
      _error = null;
    });
    try {
      final data = await ref
          .read(classroomMonitoringRepositoryProvider)
          .inspection(widget.caseId);
      if (!mounted) return;
      setState(() => _data = data);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        try {
          await widget.onContentShown?.call();
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Đã mở nội dung; chưa lưu được trạng thái đã đọc.',
                ),
              ),
            );
          }
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bằng chứng và mã nguồn')),
    body: _error != null
        ? TutorErrorView(message: tutorErrorMessage(_error!), onRetry: _load)
        : _data == null
        ? const TutorLoadingView()
        : _body(_data!),
  );

  Widget _body(ApiObject data) {
    final issue = data['issue'] as ApiObject?;
    final problem = data['problem'] as ApiObject?;
    final type = issue?['problemType'] as ApiObject?;
    final evidence =
        (issue?['evidence'] as List?)?.whereType<ApiObject>().toList() ??
        const <ApiObject>[];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          '${type?['name'] ?? 'Learning issue'} · ${issue?['status'] ?? ''}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text('${data['studentEmail'] ?? ''}\n${problem?['title'] ?? ''}'),
        const SizedBox(height: 16),
        for (final item in evidence)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SelectableText(
                '${item['description'] ?? item['reason'] ?? ''}\n${item['quote'] ?? item['excerpt'] ?? item['sourceQuote'] ?? ''}',
              ),
            ),
          ),
        _source('Snapshot tại cảnh báo', data['alertSnapshot']),
        _source('Bản code đã lưu hiện tại', data['currentCode']),
        const SizedBox(height: 16),
        const Text(
          'Các snapshot là bằng chứng đã lưu. Mã đang gõ trực tiếp được xem riêng trong LAB LIVE.',
        ),
      ],
    );
  }

  Widget _source(String title, Object? value) {
    final item = value is ApiObject ? value : null;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          Text(
            'Revision ${item?['revision'] ?? '—'} · ${item?['createdAt'] ?? ''}',
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            color: const Color(0xFF17212B),
            padding: const EdgeInsets.all(14),
            child: SelectableText(
              item?['sourceCode'] as String? ?? 'Chưa có snapshot.',
              style: const TextStyle(
                fontFamily: 'monospace',
                color: Color(0xFFE5EDF4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
