import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/classroom_monitoring_repository.dart';
import '../../tutor/presentation/widgets/tutor_ui.dart';
import 'issue_inspection_screen.dart';
import 'live_code_screen.dart';

class ClassroomMonitorScreen extends ConsumerStatefulWidget {
  const ClassroomMonitorScreen({required this.classroomId, super.key});
  final String classroomId;
  @override
  ConsumerState<ClassroomMonitorScreen> createState() =>
      _ClassroomMonitorScreenState();
}

class _ClassroomMonitorScreenState extends ConsumerState<ClassroomMonitorScreen>
    with WidgetsBindingObserver {
  ApiObject? _dashboard;
  List<ApiObject> _cases = [], _labs = [];
  Object? _error;
  String _query = '';
  bool _loading = false, _alertsOnly = false;
  Timer? _timer;
  final _cancel = CancelToken();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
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
    final repository = ref.read(classroomMonitoringRepositoryProvider);
    try {
      final results = await Future.wait<Object>([
        repository.dashboard(widget.classroomId, cancelToken: _cancel),
        repository.cases(widget.classroomId, cancelToken: _cancel),
        repository.labs(widget.classroomId, cancelToken: _cancel),
      ]);
      if (!mounted) return;
      setState(() {
        _dashboard = results[0] as ApiObject;
        _cases = results[1] as List<ApiObject>;
        _labs = (results[2] as List<ApiObject>)
            .where((lab) => lab['status'] == 'LIVE')
            .toList();
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _dashboard = null;
          _cases = [];
          _labs = [];
        });
      }
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Theo dõi lớp CodePulse')),
    body: _error != null
        ? TutorErrorView(message: tutorErrorMessage(_error!), onRetry: _load)
        : _dashboard == null
        ? const TutorLoadingView()
        : _body(),
  );

  Widget _body() {
    final students = ClassroomMonitoringRepository.objects(
      _dashboard!['students'],
    );
    final summary = _dashboard!['summary'] as ApiObject;
    final classroom = _dashboard!['classroom'] as ApiObject;
    final visible = students
        .where(
          (item) =>
              (!_alertsOnly || item['aiStatus'] == 'ACTIVE_ALERT') &&
              '${item['studentName']} ${item['studentEmail']} ${item['studentId']}'
                  .toLowerCase()
                  .contains(_query.toLowerCase()),
        )
        .toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(
            '${classroom['name']}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            '${summary['totalStudents']} sinh viên · ${summary['activeCount']} hoạt động · ${summary['alertCount']} cảnh báo',
          ),
          Text('Cập nhật: ${summary['lastRefreshedAt']}'),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Tìm tên, email, MSSV',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Chỉ hiện cảnh báo AI'),
            value: _alertsOnly,
            onChanged: (value) => setState(() => _alertsOnly = value),
          ),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Không có sinh viên phù hợp.'),
            ),
          for (final student in visible)
            Card(
              key: ValueKey(student['studentEmail']),
              child: ListTile(
                title: Text(
                  '${student['studentName'] ?? student['studentEmail']}',
                ),
                subtitle: Text(
                  '${student['studentEmail']}\n${student['milestone']} · ${student['aiStatus']}',
                ),
                trailing: Text(
                  '${(student['testProgress'] as Map?)?['passedCount'] ?? 0}/${(student['testProgress'] as Map?)?['totalCount'] ?? 0} test',
                ),
              ),
            ),
          if (_labs.isNotEmpty) ...[
            const Divider(height: 32),
            Text(
              'LAB đang LIVE',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final lab in _labs)
              Card(
                child: ListTile(
                  title: Text('${lab['name']}'),
                  trailing: const Icon(Icons.code),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LiveCodeScreen(
                        classroomId: widget.classroomId,
                        labId: lab['id'] as String,
                      ),
                    ),
                  ),
                ),
              ),
          ],
          const Divider(height: 32),
          Text(
            'Learning issue cases',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_cases.isEmpty) const Text('Chưa có case được máy chủ xác minh.'),
          for (final item in _cases)
            Card(
              child: ListTile(
                title: Text(
                  '${(item['problemType'] as Map?)?['name'] ?? item['problemTypeId']}',
                ),
                subtitle: Text('${item['studentEmail']} · ${item['status']}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        IssueInspectionScreen(caseId: item['id'] as String),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
