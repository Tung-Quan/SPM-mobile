import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/classroom_monitoring_repository.dart';
import '../../tutor/presentation/widgets/tutor_ui.dart';

class LiveCodeScreen extends ConsumerStatefulWidget {
  const LiveCodeScreen({
    required this.classroomId,
    required this.labId,
    super.key,
  });
  final String classroomId, labId;
  @override
  ConsumerState<LiveCodeScreen> createState() => _LiveCodeScreenState();
}

class _LiveCodeScreenState extends ConsumerState<LiveCodeScreen>
    with WidgetsBindingObserver {
  List<ApiObject> _workspaces = [];
  ApiObject? _draft;
  String? _selected;
  Object? _error;
  bool _loading = true, _polling = false, _stopped = false;
  int _selectionVersion = 0;
  Timer? _timer;
  CancelToken _cancel = CancelToken();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_stopped &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        _poll();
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
    if (state != AppLifecycleState.resumed) {
      _selectionVersion++;
      _cancel.cancel();
      _cancel = CancelToken();
      setState(() => _draft = null);
    } else if (!_stopped) {
      _poll();
    }
  }

  Future<void> _load() async {
    _stopped = false;
    try {
      final items = await ref
          .read(classroomMonitoringRepositoryProvider)
          .liveWorkspaces(
            widget.classroomId,
            widget.labId,
            cancelToken: _cancel,
          );
      if (!mounted) return;
      setState(() {
        _workspaces = items;
        _selected = items.firstOrNull?['workspaceId'] as String?;
        _error = null;
        _loading = false;
      });
      await _poll();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _draft = null;
          _loading = false;
        });
      }
    }
  }

  Future<void> _poll() async {
    final id = _selected;
    if (id == null || _polling || _stopped) return;
    final version = _selectionVersion;
    _polling = true;
    try {
      final draft = await ref
          .read(classroomMonitoringRepositoryProvider)
          .liveDraft(id, cancelToken: _cancel);
      if (!mounted || version != _selectionVersion) return;
      setState(() {
        // A null draft means disconnected/expired. Never present cached source
        // as current code after expiry, access loss or a selection change.
        if (draft == null ||
            _draft == null ||
            (draft['revision'] as num) >= (_draft!['revision'] as num)) {
          _draft = draft;
        }
        _error = null;
      });
    } catch (error) {
      if (!mounted || version != _selectionVersion) return;
      setState(() {
        _draft = null;
        _error = error;
        if (error is DioException &&
            [401, 403, 409].contains(error.response?.statusCode)) {
          _stopped = true;
        }
      });
    } finally {
      _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mã đang gõ · Chỉ đọc')),
    body: _loading
        ? const TutorLoadingView()
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_workspaces.isEmpty)
                const Text('LAB chưa có workspace đang hoạt động.'),
              if (_workspaces.isNotEmpty)
                DropdownButtonFormField<String>(
                  key: ValueKey(_selected),
                  initialValue: _selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Sinh viên / Bài làm',
                  ),
                  items: [
                    for (final item in _workspaces)
                      DropdownMenuItem(
                        value: item['workspaceId'] as String,
                        child: Text(
                          '${item['studentName'] ?? item['studentEmail']} · ${item['problemTitle'] ?? ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _stopped
                      ? null
                      : (value) {
                          _selectionVersion++;
                          _cancel.cancel();
                          _cancel = CancelToken();
                          setState(() {
                            _selected = value;
                            _draft = null;
                            _error = null;
                          });
                          // If the previous poll is still unwinding, the next timer retries.
                          _poll();
                        },
                ),
              const SizedBox(height: 16),
              if (_error != null) Text(tutorErrorMessage(_error!)),
              Text(
                _draft == null
                    ? 'Chưa có bản nháp trực tiếp đang kết nối.'
                    : 'Đang chia sẻ trực tiếp · revision ${_draft!['revision']}',
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                color: const Color(0xFF17212B),
                padding: const EdgeInsets.all(16),
                child: SelectableText(
                  _draft?['sourceCode'] as String? ?? '',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFFE5EDF4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Bản nháp trực tiếp là dữ liệu tạm thời; khi mất kết nối hoặc quyền xem, mã sẽ được xóa khỏi màn hình.',
              ),
            ],
          ),
  );
}
