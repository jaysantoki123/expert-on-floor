import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/chat_provider.dart';

class VideoCallScreen extends StatefulWidget {
  final String conversationId;
  final String participantId;
  final String participantName;
  final String? participantAvatar;
  final bool isCaller;
  final bool isVideoCall;
  final dynamic bookingId;
  final Map<String, dynamic>? incomingOffer;
  final String? incomingCallId;

  const VideoCallScreen({
    super.key,
    this.conversationId = '',
    required this.participantId,
    required this.participantName,
    this.participantAvatar,
    required this.isCaller,
    this.isVideoCall = true,
    this.bookingId,
    this.incomingOffer,
    this.incomingCallId,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  final List<RTCIceCandidate> _pendingIceCandidates = [];
  bool _remoteDescriptionSet = false;

  bool _isMuted = false;
  bool _isVideoOff = false;
  bool _isSpeakerOn = true;
  bool _isConnected = false;
  bool _isConnecting = true;
  bool _peerMutedAudio = false;
  bool _peerVideoOff = false;
  bool _hasCleanedUp = false;

  int _callSeconds = 0;
  Timer? _callTimer;
  late ChatProvider _chatProvider;

  @override
  void initState() {
    super.initState();
    _isVideoOff = !widget.isVideoCall;
    _isSpeakerOn = widget.isVideoCall;
    _chatProvider = Provider.of<ChatProvider>(context, listen: false);
    _initRenderers();
    _setupCall();
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    if (mounted) setState(() {});
  }

  void _startCallTimer() {
    if (_callTimer != null) return;
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _callSeconds++);
      }
    });
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _setupCall() async {
    _chatProvider.onCallAnsweredCallback = _handleCallAnswered;
    _chatProvider.onIceCandidateReceivedCallback = _handleIceCandidate;
    _chatProvider.onCallRejectedCallback = _handleCallRejected;
    _chatProvider.onCallHungupCallback = _handleCallHungup;
    _chatProvider.onCallUnavailableCallback = _handleCallUnavailable;
    _chatProvider.onPeerMediaToggledCallback = _handlePeerMediaToggled;

    if (widget.participantId.trim().isEmpty) {
      _showToastAndExit('Unable to start call: missing participant information.');
      return;
    }

    // Request permissions based on call type
    final microphoneStatus = await Permission.microphone.request();
    if (microphoneStatus != PermissionStatus.granted) {
      _showToastAndExit('Microphone permission is required for calls.');
      return;
    }

    if (widget.isVideoCall) {
      final cameraStatus = await Permission.camera.request();
      if (cameraStatus != PermissionStatus.granted) {
        _showToastAndExit('Camera permission is required for video calls.');
        return;
      }
    }

    try {
      // 1. Get Local Media Stream
      final Map<String, dynamic> mediaConstraints = {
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

      // Configure audio routing
      await Helper.setSpeakerphoneOn(_isSpeakerOn);

      if (mounted) setState(() {});

      // 2. Fetch ICE servers (STUN/TURN) & create Peer Connection
      final iceServers = await _chatProvider.fetchIceServers();
      final Map<String, dynamic> configuration = {
        'iceServers': iceServers,
      };

      _peerConnection = await createPeerConnection(configuration);

      // 3. Add Local Tracks to Peer Connection
      for (final track in _localStream!.getTracks()) {
        await _peerConnection!.addTrack(track, _localStream!);
      }

      // 4. Track Listeners
      _peerConnection!.onTrack = (RTCTrackEvent event) {
        debugPrint('📞 WebRTC: Got remote track (${event.track.kind})');
        if (event.streams.isNotEmpty) {
          _remoteRenderer.srcObject = event.streams[0];
          if (mounted) {
            setState(() {
              _isConnected = true;
              _isConnecting = false;
            });
            _startCallTimer();
          }
        }
      };

      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate != null) {
          _chatProvider.emitIceCandidate(
            targetId: widget.participantId,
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
        debugPrint('📞 WebRTC Connection State Changed: $state');
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          if (mounted) {
            setState(() {
              _isConnected = true;
              _isConnecting = false;
            });
            _startCallTimer();
          }
        } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          _cleanUpAndExit();
        }
      };

      // 5. Handle Caller vs Recipient Setup
      if (widget.isCaller) {
        debugPrint('📞 WebRTC: Initiating ${widget.isVideoCall ? "video" : "audio"} call...');
        final offer = await _peerConnection!.createOffer({
          'offerToReceiveVideo': widget.isVideoCall,
          'offerToReceiveAudio': true,
        });
        await _peerConnection!.setLocalDescription(offer);

        _chatProvider.emitCallUser(
          recipientId: widget.participantId,
          conversationId: widget.conversationId,
          bookingId: widget.bookingId,
          callerName: _chatProvider.currentUserName ??
              _chatProvider.currentUserId ??
              'User',
          callType: widget.isVideoCall ? 'video' : 'audio',
          offer: {
            'type': offer.type,
            'sdp': offer.sdp,
          },
        );
      } else {
        debugPrint('📞 WebRTC: Answering call...');
        if (widget.incomingOffer != null) {
          final offerSdp = widget.incomingOffer!['sdp'];
          final offerType = widget.incomingOffer!['type'];
          await _peerConnection!.setRemoteDescription(
            RTCSessionDescription(offerSdp, offerType),
          );
          _remoteDescriptionSet = true;
          await _flushPendingIceCandidates();

          final answer = await _peerConnection!.createAnswer({
            'offerToReceiveVideo': widget.isVideoCall,
            'offerToReceiveAudio': true,
          });
          await _peerConnection!.setLocalDescription(answer);

          _chatProvider.emitAnswerCall(
            callerId: widget.participantId,
            callId: widget.incomingCallId,
            answer: {
              'type': answer.type,
              'sdp': answer.sdp,
            },
          );
        }
      }
    } catch (e) {
      debugPrint('Error establishing WebRTC call: $e');
      _showToastAndExit('Failed to initialize call: $e');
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
    debugPrint('📞 WebRTC: Call answered, setting remote description...');
    final answer = data['answer'];
    if (answer != null && _peerConnection != null) {
      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(answer['sdp'], answer['type']),
      );
      _remoteDescriptionSet = true;
      await _flushPendingIceCandidates();
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _isConnected = true;
        });
        _startCallTimer();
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
    debugPrint('📞 WebRTC: Call rejected by remote user');
    _showToastAndExit('Call declined');
  }

  void _handleCallHungup(Map<String, dynamic> data) {
    debugPrint('📞 WebRTC: Call hung up by remote user');
    _showToastAndExit('Call ended');
  }

  void _handleCallUnavailable(Map<String, dynamic> data) {
    final reason = data['reason']?.toString() ?? 'unavailable';
    final msg = reason == 'busy'
        ? '${widget.participantName} is currently on another call.'
        : reason == 'offline'
            ? '${widget.participantName} is currently offline.'
            : (data['message']?.toString() ?? 'Recipient unavailable');
    _showToastAndExit(msg);
  }

  void _handlePeerMediaToggled(Map<String, dynamic> data) {
    final kind = data['kind']?.toString();
    final enabled = data['enabled'] == true;
    if (!mounted) return;
    setState(() {
      if (kind == 'audio') {
        _peerMutedAudio = !enabled;
      } else if (kind == 'video') {
        _peerVideoOff = !enabled;
      }
    });
  }

  void _toggleMute() {
    if (_localStream == null) return;
    final audioTrack = _localStream!.getAudioTracks().firstOrNull;
    if (audioTrack != null) {
      audioTrack.enabled = !audioTrack.enabled;
      setState(() {
        _isMuted = !audioTrack.enabled;
      });
      _chatProvider.emitMediaToggle(
        targetId: widget.participantId,
        kind: 'audio',
        enabled: audioTrack.enabled,
        callId: widget.incomingCallId,
      );
    }
  }

  void _toggleVideo() {
    if (!widget.isVideoCall || _localStream == null) return;
    final videoTrack = _localStream!.getVideoTracks().firstOrNull;
    if (videoTrack != null) {
      videoTrack.enabled = !videoTrack.enabled;
      setState(() {
        _isVideoOff = !videoTrack.enabled;
      });
      _chatProvider.emitMediaToggle(
        targetId: widget.participantId,
        kind: 'video',
        enabled: videoTrack.enabled,
        callId: widget.incomingCallId,
      );
    }
  }

  Future<void> _toggleSpeaker() async {
    final next = !_isSpeakerOn;
    await Helper.setSpeakerphoneOn(next);
    if (mounted) {
      setState(() => _isSpeakerOn = next);
    }
  }

  Future<void> _switchCamera() async {
    if (!widget.isVideoCall || _localStream == null) return;
    final videoTrack = _localStream!.getVideoTracks().firstOrNull;
    if (videoTrack != null) {
      await Helper.switchCamera(videoTrack);
    }
  }

  void _hangup() {
    _chatProvider.emitHangup(
      targetId: widget.participantId,
      callId: widget.incomingCallId,
    );
    _cleanUpAndExit();
  }

  void _disposeMedia() {
    if (_hasCleanedUp) return;
    _hasCleanedUp = true;

    _callTimer?.cancel();
    _callTimer = null;

    _chatProvider.onCallAnsweredCallback = null;
    _chatProvider.onIceCandidateReceivedCallback = null;
    _chatProvider.onCallRejectedCallback = null;
    _chatProvider.onCallHungupCallback = null;
    _chatProvider.onCallUnavailableCallback = null;
    _chatProvider.onPeerMediaToggledCallback = null;
    _chatProvider.clearIncomingCall();

    _localStream?.getTracks().forEach((t) => t.stop());
    _localStream?.dispose();
    _peerConnection?.close();
    _peerConnection?.dispose();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
  }

  void _cleanUpAndExit() {
    _disposeMedia();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showToastAndExit(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
        ),
      );
      _cleanUpAndExit();
    }
  }

  @override
  void dispose() {
    _disposeMedia();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111827),
      body: Stack(
        children: [
          // ── Remote Video / Audio Avatar View ─────────────────────
          Positioned.fill(
            child: widget.isVideoCall &&
                    _isConnected &&
                    !_peerVideoOff &&
                    _remoteRenderer.srcObject != null
                ? RTCVideoView(
                    _remoteRenderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  )
                : _buildVoiceOrWaitingBackground(),
          ),

          // ── Hidden Remote Renderer for Audio-only stream playback ─
          if (!widget.isVideoCall && _remoteRenderer.srcObject != null)
            SizedBox(
              width: 1,
              height: 1,
              child: RTCVideoView(_remoteRenderer),
            ),

          // ── Top Status Bar (Call Type, Name, Duration) ────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 14,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.isVideoCall
                            ? Icons.videocam_rounded
                            : Icons.call_rounded,
                        color: _isConnected ? const Color(0xFF22C55E) : Colors.amber,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isConnected
                            ? _formatDuration(_callSeconds)
                            : (_isConnecting ? 'Calling...' : 'Connecting...'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (_peerMutedAudio)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mic_off_rounded, color: Colors.white, size: 13),
                        SizedBox(width: 4),
                        Text(
                          'Muted',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ── Local Video Stream (PiP View) ────────────────────────
          if (widget.isVideoCall && _localStream != null && !_isVideoOff)
            Positioned(
              right: 16,
              top: MediaQuery.of(context).padding.top + 16,
              width: 112,
              height: 164,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: RTCVideoView(
                    _localRenderer,
                    mirror: true,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  ),
                ),
              ),
            ),

          // ── Call Controls Bar (Bottom Overlay) ───────────────────
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Toggle Mic
                  _buildControlButton(
                    icon: _isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    color: _isMuted ? Colors.redAccent : Colors.white24,
                    iconColor: Colors.white,
                    onPressed: _toggleMute,
                  ),

                  // Toggle Speaker
                  _buildControlButton(
                    icon: _isSpeakerOn
                        ? Icons.volume_up_rounded
                        : Icons.hearing_rounded,
                    color: _isSpeakerOn ? AppColors.primary : Colors.white24,
                    iconColor: Colors.white,
                    onPressed: _toggleSpeaker,
                  ),

                  // Hang Up (End Call)
                  _buildControlButton(
                    icon: Icons.call_end_rounded,
                    color: Colors.red,
                    iconColor: Colors.white,
                    size: 60,
                    iconSize: 28,
                    onPressed: _hangup,
                  ),

                  // Video Call Controls (Toggle Camera + Switch Camera)
                  if (widget.isVideoCall) ...[
                    _buildControlButton(
                      icon: _isVideoOff
                          ? Icons.videocam_off_rounded
                          : Icons.videocam_rounded,
                      color: _isVideoOff ? Colors.redAccent : Colors.white24,
                      iconColor: Colors.white,
                      onPressed: _toggleVideo,
                    ),
                    _buildControlButton(
                      icon: Icons.cameraswitch_rounded,
                      color: Colors.white24,
                      iconColor: Colors.white,
                      onPressed: _switchCamera,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceOrWaitingBackground() {
    final avatar = widget.participantAvatar;
    final hasAvatar = avatar != null &&
        avatar.isNotEmpty &&
        !avatar.contains('example.com');

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _isConnected
                    ? const Color(0xFF22C55E).withValues(alpha: 0.6)
                    : AppColors.primary.withValues(alpha: 0.5),
                width: 3,
              ),
            ),
            child: CircleAvatar(
              radius: 56,
              backgroundColor: AppColors.primarySoft,
              backgroundImage: hasAvatar ? NetworkImage(avatar) : null,
              child: !hasAvatar
                  ? Text(
                      widget.participantName.isNotEmpty
                          ? widget.participantName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            widget.participantName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isConnected
                ? (widget.isVideoCall
                    ? (_peerVideoOff ? 'Camera is off' : _formatDuration(_callSeconds))
                    : 'Voice Call • ${_formatDuration(_callSeconds)}')
                : (widget.isCaller ? 'Ringing...' : 'Connecting...'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 15,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 28),
          if (!_isConnected)
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onPressed,
    double size = 48,
    double iconSize = 22,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              spreadRadius: 1,
            )
          ],
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }
}

// ── Incoming Call Invitation Dialog ──────────────────────────────
class IncomingCallDialog extends StatelessWidget {
  final Map<String, dynamic> callData;

  const IncomingCallDialog({super.key, required this.callData});

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final callerName = callData['callerName']?.toString() ?? 'Someone';
    final callerId = callData['callerId']?.toString() ?? '';
    final callerImage = callData['callerImage']?.toString();
    final conversationId = callData['conversationId']?.toString() ?? '';
    final callType = callData['callType']?.toString() ?? 'video';
    final isVideoCall = callType != 'audio';
    final callId = callData['callId']?.toString();
    final bookingId = callData['bookingId'];
    final offer = callData['offer'] is Map
        ? Map<String, dynamic>.from(callData['offer'] as Map)
        : null;

    return PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: const Color(0xFF1E1E24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.primarySoft,
                backgroundImage: (callerImage != null &&
                        callerImage.isNotEmpty &&
                        !callerImage.contains('example.com'))
                    ? NetworkImage(callerImage)
                    : null,
                child: (callerImage == null ||
                        callerImage.isEmpty ||
                        callerImage.contains('example.com'))
                    ? Icon(
                        isVideoCall
                            ? Icons.videocam_rounded
                            : Icons.phone_in_talk_rounded,
                        color: AppColors.primary,
                        size: 36,
                      )
                    : null,
              ),
              const SizedBox(height: 20),
              Text(
                isVideoCall ? 'Incoming Video Call' : 'Incoming Voice Call',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                callerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Decline Button
                  GestureDetector(
                    onTap: () {
                      chatProvider.emitRejectCall(
                        callerId: callerId,
                        callId: callId,
                      );
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.redAccent, width: 1.5),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.call_end_rounded,
                              color: Colors.redAccent, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Decline',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        ],
                      ),
                    ),
                  ),

                  // Accept Button
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => VideoCallScreen(
                            conversationId: conversationId,
                            participantId: callerId,
                            participantName: callerName,
                            participantAvatar: callerImage,
                            isCaller: false,
                            isVideoCall: isVideoCall,
                            bookingId: bookingId,
                            incomingOffer: offer,
                            incomingCallId: callId,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isVideoCall
                                ? Icons.videocam_rounded
                                : Icons.call_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Accept',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
