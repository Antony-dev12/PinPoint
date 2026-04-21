import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_flutter.dart';
import '../../api/api_client.dart';
import '../../theme/app_colors.dart';

class MarkAttendanceScreen extends ConsumerStatefulWidget {
  final String sessionId;
  final String sessionTitle;

  const MarkAttendanceScreen({
    super.key,
    required this.sessionId,
    required this.sessionTitle,
  });

  @override
  ConsumerState<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends ConsumerState<MarkAttendanceScreen> {
  bool _isLoading = false;
  String? _status;

  Future<void> _markAttendance() async {
    setState(() {
      _isLoading = true;
      _status = 'Checking location...';
    });

    try {
      // 1. Check Permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.deniedForever) {
        setState(() => _status = 'Location permission denied');
        return;
      }

      // 2. Get Position
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 15),
      );

      // 3. Check for mock location
      if (pos.isMocked) {
        setState(() => _status = 'GPS Spoofing detected!');
        return;
      }

      setState(() => _status = 'Verifying with server...');

      // 4. Send to server
      final response = await dio.post('/attendance/mark', data: {
        'session_id': widget.sessionId,
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'device_id': 'device-id-placeholder', // In a real app, use a unique device ID
      });

      setState(() {
        _status = 'Success! Attendance marked.';
        _isLoading = false;
      });

      if (mounted) {
        Future.delayed(const Duration(seconds: 2), () => context.pop());
      }
    } catch (e: any) {
      setState(() {
        _status = e.response?.data['error'] ?? 'Failed to mark attendance';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mark Attendance')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.mapPin, size: 64, color: AppColors.primary),
              ),
              const SizedBox(height: 32),
              Text(
                widget.sessionTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(
                _status ?? 'Ready to mark attendance',
                textAlign: TextAlign.center,
                style: TextStyle(color: _status?.contains('Success') == true ? AppColors.primary : AppColors.muted),
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: _isLoading ? null : _markAttendance,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Confirm My Presence'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
