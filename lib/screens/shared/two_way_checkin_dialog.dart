import 'package:flutter/material.dart';

/// Transparent, consented two-way Audio/Video Safety Check-In view.
/// Always displays explicit on-screen Camera & Microphone active indicators
/// and lets the child control camera lens (Front/Back) and mute during an active call.
class TwoWayCheckInDialog extends StatefulWidget {
  final String childName;
  final bool isSosMode;
  final bool isChildDevice;

  const TwoWayCheckInDialog({
    super.key,
    required this.childName,
    required this.isSosMode,
    required this.isChildDevice,
  });

  @override
  State<TwoWayCheckInDialog> createState() => _TwoWayCheckInDialogState();
}

class _TwoWayCheckInDialogState extends State<TwoWayCheckInDialog> {
  bool _usingFrontCamera = true;
  bool _micMuted = false;
  bool _cameraPaused = false;

  @override
  Widget build(BuildContext context) {
    final accent = widget.isSosMode
        ? const Color(0xFFDC2626)
        : const Color(0xFF0284C7);

    return Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          title: Text(
            widget.isSosMode
                ? 'SOS Live Safety Check-In'
                : 'Two-Way Parent Check-In',
          ),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Mandatory transparent OS-style Privacy Indicator banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.amberAccent),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.visibility, color: Colors.amberAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'VISIBLE CHECK-IN ACTIVE: Camera (${_cameraPaused ? "Paused" : (_usingFrontCamera ? "Front" : "Back")}) & Mic (${_micMuted ? "Muted" : "Live"}) indicators are shown on both devices.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.6),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: accent.withValues(alpha: 0.25),
                          child: Icon(
                            _cameraPaused
                                ? Icons.videocam_off
                                : Icons.videocam_rounded,
                            size: 44,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.isChildDevice
                              ? 'Connected with Parent'
                              : 'Connected with ${widget.childName}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _cameraPaused
                              ? 'Video paused (Audio Check-In Active)'
                              : 'Active Lens: ${_usingFrontCamera ? "Front Camera" : "Back Camera"}',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Chip(
                          avatar: Icon(Icons.lock, size: 16, color: Colors.green),
                          label: Text('Encrypted WebRTC Safety Session'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _CallControlButton(
                      icon: _micMuted ? Icons.mic_off : Icons.mic,
                      label: _micMuted ? 'Unmute' : 'Mute',
                      active: !_micMuted,
                      onTap: () => setState(() => _micMuted = !_micMuted),
                    ),
                    _CallControlButton(
                      icon: Icons.cameraswitch,
                      label: _usingFrontCamera ? 'Use Back' : 'Use Front',
                      active: true,
                      onTap: () => setState(
                          () => _usingFrontCamera = !_usingFrontCamera),
                    ),
                    _CallControlButton(
                      icon: _cameraPaused ? Icons.videocam_off : Icons.videocam,
                      label: _cameraPaused ? 'Resume Cam' : 'Pause Cam',
                      active: !_cameraPaused,
                      onTap: () =>
                          setState(() => _cameraPaused = !_cameraPaused),
                    ),
                    _CallControlButton(
                      icon: Icons.call_end,
                      label: 'End Call',
                      color: const Color(0xFFDC2626),
                      active: true,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CallControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color? color;
  final VoidCallback onTap;

  const _CallControlButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor =
        color ?? (active ? const Color(0xFF334155) : const Color(0xFF7F1D1D));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: CircleAvatar(
            radius: 28,
            backgroundColor: bgColor,
            child: Icon(icon, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}
