import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/chat_provider.dart';
import 'expert_session_notes_screen.dart';

class ExpertVideoSessionScreen extends StatefulWidget {
  final String menteeName;
  final String sessionTitle;
  final String menteeAvatar;
  final String? participantId;
  final dynamic bookingId;
  final String? conversationId;
  final bool isCaller;
  final bool isVideoCall;
  final Map<String, dynamic>? incomingOffer;
  final String? incomingCallId;

  const ExpertVideoSessionScreen({
    super.key,
    this.menteeName = 'Priya Mehta',
    this.sessionTitle = 'Flutter Architecture & Career Guidance',
    this.menteeAvatar = '',
    this.participantId,
    this.bookingId,
    this.conversationId,
    this.isCaller = true,
    this.isVideoCall = true,
    this.incomingOffer,
    this.incomingCallId,
  });

  @override
  State<ExpertVideoSessionScreen> createState() =>
      _ExpertVideoSessionScreenState();
}

class _ExpertVideoSessionScreenState extends State<ExpertVideoSessionScreen> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  final List<RTCIceCandidate> _pendingIceCandidates = [];
  bool _remoteDescriptionSet = false;

  bool _isMicMuted = false;
  bool _isVideoOff = false;
  bool _isSpeakerOn = true;
  bool _isNotesPanelOpen = false;
  bool _isConnected = false;
  bool _isConnecting = true;
  bool _peerMutedAudio = false;
  bool _peerVideoOff = false;
  bool _hasCleanedUp = false;
  String? _resolvedParticipantId;
  String _statusLabel = 'Connecting...';

  final TextEditingController _liveNotesCtrl = TextEditingController();

  int _elapsedSeconds = 0;
  Timer? _timer;
  ChatProvider? _chatProvider;

  @override
  void initState() {
    super.initState();
    _isVideoOff = !widget.isVideoCall;
    _isSpeakerOn = widget.isVideoCall;
    _resolvedParticipantId = widget.participantId;
    try {
      _chatProvider = Provider.of<ChatProvider>(context, listen: false);
    } catch (_) {
      _chatProvider = null;
    }
    _initRenderers();
    _setupCall();
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    if (mounted) setState(() {});
  }

  void _startTimer() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  Future<void> _setupCall() async {
    final chatProvider = _chatProvider;
    if (chatProvider == null) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _statusLabel = 'Preview mode';
        });
      }
      return;
    }

    // Resolve participantId via booking call access if not passed directly
    if ((_resolvedParticipantId == null || _resolvedParticipantId!.isEmpty) &&
        widget.bookingId != null) {
      final access = await chatProvider.fetchBookingCallAccess(widget.bookingId);
      if (access != null && access['peer'] is Map) {
        _resolvedParticipantId = access['peer']['id']?.toString();
      }
    }

    if (_resolvedParticipantId == null || _resolvedParticipantId!.isEmpty) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _statusLabel = 'Waiting for mentee...';
        });
      }
      return;
    }

    chatProvider.onCallAnsweredCallback = _handleCallAnswered;
    chatProvider.onIceCandidateReceivedCallback = _handleIceCandidate;
    chatProvider.onCallRejectedCallback = _handleCallRejected;
    chatProvider.onCallHungupCallback = _handleCallHungup;
    chatProvider.onCallUnavailableCallback = _handleCallUnavailable;
    chatProvider.onPeerMediaToggledCallback = _handlePeerMediaToggled;

    final micStatus = await Permission.microphone.request();
    if (micStatus != PermissionStatus.granted) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _statusLabel = 'Microphone permission denied';
        });
      }
      return;
    }

    if (widget.isVideoCall) {
      final camStatus = await Permission.camera.request();
      if (camStatus != PermissionStatus.granted) {
        if (mounted) {
          setState(() {
            _isConnecting = false;
            _statusLabel = 'Camera permission denied';
          });
        }
        return;
      }
    }

    try {
      final mediaConstraints = <String, dynamic>{
        'audio': true,
        'video': widget.isVideoCall
            ? {
                'facingMode': 'user',
                'width': '640',
                'height': '480',
              }
            : false,
      };

      _localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
      if (widget.isVideoCall) {
        _localRenderer.srcObject = _localStream;
      }
      await Helper.setSpeakerphoneOn(_isSpeakerOn);
      if (mounted) setState(() {});

      final iceServers = await chatProvider.fetchIceServers();
      _peerConnection = await createPeerConnection({'iceServers': iceServers});

      for (final track in _localStream!.getTracks()) {
        await _peerConnection!.addTrack(track, _localStream!);
      }

      _peerConnection!.onTrack = (RTCTrackEvent event) {
        if (event.streams.isNotEmpty) {
          _remoteRenderer.srcObject = event.streams[0];
          if (mounted) {
            setState(() {
              _isConnected = true;
              _isConnecting = false;
              _statusLabel = 'Live';
            });
            _startTimer();
          }
        }
      };

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate != null && _resolvedParticipantId != null) {
          chatProvider.emitIceCandidate(
            targetId: _resolvedParticipantId!,
            callId: widget.incomingCallId,
            candidate: {
              'candidate': candidate.candidate,
              'sdpMid': candidate.sdpMid,
              'sdpMLineIndex': candidate.sdpMLineIndex,
            },
          );
        }
      };

      _peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          if (mounted) {
            setState(() {
              _isConnected = true;
              _isConnecting = false;
              _statusLabel = 'Live';
            });
            _startTimer();
          }
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          if (mounted && _isConnected) {
            setState(() {
              _isConnected = false;
              _statusLabel = 'Disconnected';
            });
          }
        }
      };

      if (widget.isCaller) {
        if (mounted) setState(() => _statusLabel = 'Ringing ${widget.menteeName}...');
        final offer = await _peerConnection!.createOffer({
          'offerToReceiveVideo': widget.isVideoCall,
          'offerToReceiveAudio': true,
        });
        await _peerConnection!.setLocalDescription(offer);

        chatProvider.emitCallUser(
          recipientId: _resolvedParticipantId!,
          conversationId: widget.conversationId,
          bookingId: widget.bookingId,
          callerName: chatProvider.currentUserName ?? 'Expert Mentor',
          callType: widget.isVideoCall ? 'video' : 'audio',
          offer: {
            'type': offer.type,
            'sdp': offer.sdp,
          },
        );
      } else if (widget.incomingOffer != null) {
        await _peerConnection!.setRemoteDescription(
          RTCSessionDescription(
            widget.incomingOffer!['sdp'],
            widget.incomingOffer!['type'],
          ),
        );
        _remoteDescriptionSet = true;
        await _flushPendingIceCandidates();

        final answer = await _peerConnection!.createAnswer({
          'offerToReceiveVideo': widget.isVideoCall,
          'offerToReceiveAudio': true,
        });
        await _peerConnection!.setLocalDescription(answer);

        chatProvider.emitAnswerCall(
          callerId: _resolvedParticipantId!,
          callId: widget.incomingCallId,
          answer: {
            'type': answer.type,
            'sdp': answer.sdp,
          },
        );
      }
    } catch (e) {
      debugPrint('Error setting up expert WebRTC session: $e');
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _statusLabel = 'Call error';
        });
      }
    }
  }

  Future<void> _flushPendingIceCandidates() async {
    if (_peerConnection == null || !_remoteDescriptionSet) return;
    for (final candidate in _pendingIceCandidates) {
      try {
        await _peerConnection!.addCandidate(candidate);
      } catch (e) {
        debugPrint('⚠️ Failed to add buffered ICE candidate: $e');
      }
    }
    _pendingIceCandidates.clear();
  }

  void _handleCallAnswered(Map<String, dynamic> data) async {
    final answer = data['answer'];
    if (answer != null && _peerConnection != null) {
      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(answer['sdp'], answer['type']),
      );
      _remoteDescriptionSet = true;
      await _flushPendingIceCandidates();
      if (mounted) {
        setState(() {
          _isConnected = true;
          _isConnecting = false;
          _statusLabel = 'Live';
        });
        _startTimer();
      }
    }
  }

  void _handleIceCandidate(Map<String, dynamic> data) async {
    final candidateData = data['candidate'];
    if (candidateData != null && _peerConnection != null) {
      final candidate = RTCIceCandidate(
        candidateData['candidate'],
        candidateData['sdpMid'],
        candidateData['sdpMLineIndex'],
      );
      if (!_remoteDescriptionSet) {
        _pendingIceCandidates.add(candidate);
      } else {
        await _peerConnection!.addCandidate(candidate);
      }
    }
  }

  void _handleCallRejected(Map<String, dynamic> data) {
    if (!mounted) return;
    setState(() {
      _isConnecting = false;
      _statusLabel = '${widget.menteeName} declined the call';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${widget.menteeName} declined the call')),
    );
  }

  void _handleCallHungup(Map<String, dynamic> data) {
    if (!mounted) return;
    setState(() {
      _isConnected = false;
      _isConnecting = false;
      _statusLabel = 'Mentee left the call';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${widget.menteeName} ended the call')),
    );
  }

  void _handleCallUnavailable(Map<String, dynamic> data) {
    if (!mounted) return;
    final reason = data['reason']?.toString() ?? 'unavailable';
    final msg = reason == 'offline'
        ? '${widget.menteeName} is currently offline'
        : reason == 'busy'
            ? '${widget.menteeName} is on another call'
            : (data['message']?.toString() ?? 'Mentee unavailable');
    setState(() {
      _isConnecting = false;
      _statusLabel = msg;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _handlePeerMediaToggled(Map<String, dynamic> data) {
    final kind = data['kind']?.toString();
    final enabled = data['enabled'] == true;
    if (!mounted) return;
    setState(() {
      if (kind == 'audio') _peerMutedAudio = !enabled;
      if (kind == 'video') _peerVideoOff = !enabled;
    });
  }

  void _toggleMic() {
    final audioTrack = _localStream?.getAudioTracks().firstOrNull;
    if (audioTrack != null) {
      audioTrack.enabled = !audioTrack.enabled;
      setState(() => _isMicMuted = !audioTrack.enabled);
      if (_resolvedParticipantId != null) {
        _chatProvider?.emitMediaToggle(
          targetId: _resolvedParticipantId!,
          kind: 'audio',
          enabled: audioTrack.enabled,
          callId: widget.incomingCallId,
        );
      }
    } else {
      setState(() => _isMicMuted = !_isMicMuted);
    }
  }

  void _toggleVideo() {
    if (!widget.isVideoCall) return;
    final videoTrack = _localStream?.getVideoTracks().firstOrNull;
    if (videoTrack != null) {
      videoTrack.enabled = !videoTrack.enabled;
      setState(() => _isVideoOff = !videoTrack.enabled);
      if (_resolvedParticipantId != null) {
        _chatProvider?.emitMediaToggle(
          targetId: _resolvedParticipantId!,
          kind: 'video',
          enabled: videoTrack.enabled,
          callId: widget.incomingCallId,
        );
      }
    } else {
      setState(() => _isVideoOff = !_isVideoOff);
    }
  }

  Future<void> _toggleSpeaker() async {
    final next = !_isSpeakerOn;
    await Helper.setSpeakerphoneOn(next);
    if (mounted) setState(() => _isSpeakerOn = next);
  }

  Future<void> _switchCamera() async {
    if (!widget.isVideoCall) return;
    final videoTrack = _localStream?.getVideoTracks().firstOrNull;
    if (videoTrack != null) {
      await Helper.switchCamera(videoTrack);
    }
  }

  void _disposeMedia() {
    if (_hasCleanedUp) return;
    _hasCleanedUp = true;
    _timer?.cancel();
    _timer = null;

    _chatProvider?.onCallAnsweredCallback = null;
    _chatProvider?.onIceCandidateReceivedCallback = null;
    _chatProvider?.onCallRejectedCallback = null;
    _chatProvider?.onCallHungupCallback = null;
    _chatProvider?.onCallUnavailableCallback = null;
    _chatProvider?.onPeerMediaToggledCallback = null;

    _localStream?.getTracks().forEach((t) => t.stop());
    _localStream?.dispose();
    _peerConnection?.close();
    _peerConnection?.dispose();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
  }

  @override
  void dispose() {
    _disposeMedia();
    _liveNotesCtrl.dispose();
    super.dispose();
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111827),
      body: SafeArea(
        child: Stack(
          children: [
            // Mentee Video Feed or Voice Call Background
            Positioned.fill(
              child: _buildMenteeVideoFeed(),
            ),

            // Hidden Remote Renderer for Audio-only stream playback
            if (!widget.isVideoCall && _remoteRenderer.srcObject != null)
              SizedBox(
                width: 1,
                height: 1,
                child: RTCVideoView(_remoteRenderer),
              ),

            // Top Status Bar (Timer, Mentee name, Status)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: _buildTopBar(),
            ),

            // Picture-in-picture Expert Self View
            if (widget.isVideoCall)
              Positioned(
                top: 84,
                right: 16,
                child: _buildExpertSelfView(),
              ),

            // In-Call Live Notes Drawer
            if (_isNotesPanelOpen)
              Positioned(
                left: 16,
                right: 16,
                bottom: 110,
                child: _buildLiveNotesPanel(),
              ),

            // Bottom Call Controls Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              child: _buildControlsDock(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenteeVideoFeed() {
    if (widget.isVideoCall &&
        _isConnected &&
        !_peerVideoOff &&
        _remoteRenderer.srcObject != null) {
      return RTCVideoView(
        _remoteRenderer,
        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
      );
    }

    final hasAvatar = widget.menteeAvatar.isNotEmpty &&
        !widget.menteeAvatar.contains('example.com');

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1F2937), Color(0xFF0F172A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isConnected
                      ? const Color(0xFF22C55E)
                      : AppColors.primary.withValues(alpha: 0.6),
                  width: 3,
                ),
              ),
              child: CircleAvatar(
                radius: 52,
                backgroundColor: AppColors.primarySoft,
                backgroundImage:
                    hasAvatar ? NetworkImage(widget.menteeAvatar) : null,
                child: !hasAvatar
                    ? Text(
                        widget.menteeName.isNotEmpty
                            ? widget.menteeName[0].toUpperCase()
                            : 'M',
                        style: const TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.menteeName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _isConnected
                  ? (widget.isVideoCall
                      ? (_peerVideoOff ? 'Mentee camera is off' : 'Live Video')
                      : 'Voice Call • ${_formatTimer(_elapsedSeconds)}')
                  : _statusLabel,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            if (_isConnecting) ...[
              const SizedBox(height: 20),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _isConnected ? const Color(0xFF22C55E) : Colors.amber,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.menteeName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  widget.sessionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          if (_peerMutedAudio)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.mic_off_rounded,
                  color: Colors.white, size: 13),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _formatTimer(_elapsedSeconds),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpertSelfView() {
    return Container(
      width: 106,
      height: 150,
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: _isVideoOff || _localStream == null
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.videocam_off_rounded,
                        color: Colors.white54, size: 28),
                    SizedBox(height: 4),
                    Text('Camera Off',
                        style: TextStyle(color: Colors.white54, fontSize: 10)),
                  ],
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  RTCVideoView(
                    _localRenderer,
                    mirror: true,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                  Positioned(
                    bottom: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('You',
                          style: TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLiveNotesPanel() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.edit_note_rounded,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Quick Session Notes',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close_rounded,
                    size: 18, color: AppColors.muted),
                onPressed: () => setState(() => _isNotesPanelOpen = false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _liveNotesCtrl,
            maxLines: 4,
            style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
            decoration: InputDecoration(
              hintText: 'Jot down action items or key points during the call...',
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.line),
              ),
              contentPadding: const EdgeInsets.all(10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsDock() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildDockIcon(
            icon: _isMicMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
            isActive: !_isMicMuted,
            activeColor: Colors.white,
            onTap: _toggleMic,
          ),
          if (widget.isVideoCall) ...[
            _buildDockIcon(
              icon: _isVideoOff
                  ? Icons.videocam_off_rounded
                  : Icons.videocam_rounded,
              isActive: !_isVideoOff,
              activeColor: Colors.white,
              onTap: _toggleVideo,
            ),
            _buildDockIcon(
              icon: Icons.cameraswitch_rounded,
              isActive: true,
              activeColor: Colors.white,
              onTap: _switchCamera,
            ),
          ],
          _buildDockIcon(
            icon: _isSpeakerOn ? Icons.volume_up_rounded : Icons.hearing_rounded,
            isActive: _isSpeakerOn,
            activeColor: AppColors.primary,
            onTap: _toggleSpeaker,
          ),
          _buildDockIcon(
            icon: Icons.note_alt_rounded,
            isActive: _isNotesPanelOpen,
            activeColor: AppColors.primary,
            onTap: () => setState(() => _isNotesPanelOpen = !_isNotesPanelOpen),
          ),
          GestureDetector(
            onTap: _confirmEndSession,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.call_end_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Finish',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDockIcon({
    required IconData icon,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: isActive
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.redAccent.withValues(alpha: 0.25),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isActive ? activeColor : Colors.redAccent,
          size: 20,
        ),
      ),
    );
  }

  void _confirmEndSession() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('End Mentorship Session?',
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
            'Are you ready to end the call and complete the session summary notes for your mentee?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              if (_resolvedParticipantId != null &&
                  _resolvedParticipantId!.isNotEmpty) {
                _chatProvider?.emitHangup(
                  targetId: _resolvedParticipantId!,
                  callId: widget.incomingCallId,
                );
              }
              _disposeMedia();
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => ExpertSessionNotesScreen(
                    menteeName: widget.menteeName,
                    sessionTitle: widget.sessionTitle,
                  ),
                ),
              );
            },
            child: const Text('End & Add Notes',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
