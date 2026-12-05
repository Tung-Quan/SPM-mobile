import 'dart:async';
import '../data/student_codepulse_repository.dart';
import 'codepulse_workspace_service.dart';

/// Shares only an active editor's ephemeral source. It never saves a workspace
/// or creates submissions; leaving the editor ends its publisher lease.
class LiveDraftPublisher {
  LiveDraftPublisher(this.repository, this.workspaceId, {this.isVisible}) {
    _heartbeat = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (isVisible != null && !isVisible!()) {
        setActive(false);
        return;
      }
      if (!_active || !_claimed || _sending) return;
      try {
        _claimed = await repository.heartbeatLiveDraft(
          workspaceId,
          publisherId,
        );
      } catch (_) {
        _claimed = false;
      }
    });
  }
  final StudentCodePulseRepository repository;
  final String workspaceId;
  final bool Function()? isVisible;
  final String publisherId = CodePulseWorkspaceService.newRequestKey();
  Timer? _debounce, _heartbeat;
  String? _source;
  bool _active = true, _claimed = false, _sending = false, _closed = false;
  int _epoch = 0;

  void update(String source) {
    if (!_active || _closed) return;
    _source = source;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _publish);
  }

  Future<void> _publish() async {
    if (!_active || _closed || _sending || _source == null) return;
    final source = _source!;
    final epoch = _epoch;
    _sending = true;
    var sent = false;
    try {
      await repository.publishLiveDraft(
        workspaceId,
        publisherId,
        source,
        claim: !_claimed,
      );
      sent = true;
      if (_active && !_closed && epoch == _epoch) {
        _claimed = true;
      } else {
        await repository.leaveLiveDraft(workspaceId, publisherId);
      }
    } catch (_) {
      _claimed = false;
    } finally {
      _sending = false;
      if (sent && _active && !_closed && _source != source) {
        unawaited(_publish());
      }
    }
  }

  void setActive(bool value) {
    if (_closed || _active == value) return;
    _active = value;
    if (!value) {
      _epoch++;
      _debounce?.cancel();
      final wasClaimed = _claimed;
      _claimed = false;
      if (wasClaimed) {
        unawaited(
          repository
              .leaveLiveDraft(workspaceId, publisherId)
              .catchError((Object _) {}),
        );
      }
    }
    // Resuming does not claim another editor's lease until the user types.
  }

  void dispose() {
    setActive(false);
    _closed = true;
    _heartbeat?.cancel();
    _debounce?.cancel();
  }
}
