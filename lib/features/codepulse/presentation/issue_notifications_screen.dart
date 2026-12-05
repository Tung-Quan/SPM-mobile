import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/classroom_monitoring_repository.dart';
import 'issue_inspection_screen.dart';
import '../../tutor/presentation/widgets/tutor_ui.dart';

class IssueNotificationsScreen extends ConsumerStatefulWidget {
  const IssueNotificationsScreen({super.key});
  @override
  ConsumerState<IssueNotificationsScreen> createState() =>
      _IssueNotificationsScreenState();
}

class _IssueNotificationsScreenState
    extends ConsumerState<IssueNotificationsScreen>
    with WidgetsBindingObserver {
  List<ApiObject>? _items;
  Object? _error;
  Timer? _timer;
  bool _loading = false;
  final _cancel = CancelToken();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cancel.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final items = await ref
          .read(classroomMonitoringRepositoryProvider)
          .notifications(cancelToken: _cancel);
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _items = null;
        });
      }
    } finally {
      _loading = false;
    }
  }

  Future<void> _open(ApiObject item) async {
    final id = item['id'] as String;
    if (item['notificationType'] == 'GROUP') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _GroupNoticesScreen(id: id)),
      );
    } else {
      final repository = ref.read(classroomMonitoringRepositoryProvider);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => IssueInspectionScreen(
            caseId: id,
            onContentShown: () => repository.markRead(id),
          ),
        ),
      );
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Thông báo CodePulse')),
    body: _error != null
        ? TutorErrorView(message: tutorErrorMessage(_error!), onRetry: _load)
        : _items == null
        ? const TutorLoadingView()
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Text(
                  '${_items!.where((item) => item['isRead'] != true).length} thông báo chưa đọc',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (_items!.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Chưa có thông báo từ máy chủ.'),
                  ),
                for (final item in _items!)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        item['isRead'] == true
                            ? Icons.mark_email_read_outlined
                            : Icons.mark_email_unread_outlined,
                      ),
                      title: Text('${item['problemName'] ?? 'Learning issue'}'),
                      subtitle: Text(
                        '${item['studentName'] ?? ''}\n${item['status'] ?? ''} · ${item['isRead'] == true ? 'Đã đọc' : 'Chưa đọc'}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(item),
                    ),
                  ),
              ],
            ),
          ),
  );
}

class _GroupNoticesScreen extends ConsumerStatefulWidget {
  const _GroupNoticesScreen({required this.id});
  final String id;
  @override
  ConsumerState<_GroupNoticesScreen> createState() =>
      _GroupNoticesScreenState();
}

class _GroupNoticesScreenState extends ConsumerState<_GroupNoticesScreen> {
  List<ApiObject>? _members;
  Object? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final group = await ref
          .read(classroomMonitoringRepositoryProvider)
          .group(widget.id);
      if (mounted) {
        setState(
          () => _members = ClassroomMonitoringRepository.objects(
            group['members'],
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nhóm cảnh báo')),
    body: _error != null
        ? TutorErrorView(message: tutorErrorMessage(_error!), onRetry: _load)
        : _members == null
        ? const TutorLoadingView()
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Mở từng thành viên để xem bằng chứng. Trạng thái đọc chỉ lưu cho nội dung đã mở thành công.',
              ),
              for (final member in _members!)
                Card(
                  child: ListTile(
                    title: Text(
                      '${member['studentName'] ?? member['studentEmail']}',
                    ),
                    subtitle: Text('${member['status']}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      final repository = ref.read(
                        classroomMonitoringRepositoryProvider,
                      );
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => IssueInspectionScreen(
                            caseId: member['id'] as String,
                            onContentShown: () => repository.markRead(
                              widget.id,
                              visibleMemberIds: [member['id'] as String],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
  );
}
