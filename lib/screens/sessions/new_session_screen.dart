import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_flutter.dart';
import '../../providers/session_provider.dart';
import '../../widgets/app_text_field.dart';
import '../../theme/app_colors.dart';

class NewSessionScreen extends ConsumerStatefulWidget {
  const NewSessionScreen({super.key});

  @override
  ConsumerState<NewSessionScreen> createState() => _NewSessionScreenState();
}

class _NewSessionScreenState extends ConsumerState<NewSessionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _titleController = TextEditingController();
  final _radiusController = TextEditingController(text: '50');
  
  Position? _currentPosition;
  bool _gettingLocation = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    // Automatically fetch location as soon as the screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) => _getLocation());
  }

  Future<void> _getLocation() async {
    setState(() {
      _gettingLocation = true;
      _locationError = null;
    });
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.deniedForever) {
        setState(() => _locationError = 'Location permissions are permanently denied.');
        return;
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        setState(() => _currentPosition = pos);
      }
    } catch (e) {
      setState(() => _locationError = 'Could not fetch location. Please ensure GPS is on.');
    } finally {
      setState(() => _gettingLocation = false);
    }
  }

  void _submit() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_currentPosition == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_locationError ?? 'Waiting for GPS signal...'),
            backgroundColor: AppColors.destructive,
          ),
        );
        return;
      }

      final success = await ref.read(sessionActionProvider.notifier).createSession(
        courseCode: _codeController.text.trim(),
        title: _titleController.text.trim(),
        lat: _currentPosition!.latitude,
        lng: _currentPosition!.longitude,
        radius: int.parse(_radiusController.text),
        startsAt: DateTime.now(),
        endsAt: DateTime.now().add(const Duration(hours: 2)),
      );

      if (success && mounted) {
        ref.invalidate(sessionsProvider);
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sessionActionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('New Session')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                label: 'Course Code',
                controller: _codeController,
                validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Session Title',
                controller: _titleController,
                validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Radius (meters)',
                controller: _radiusController,
                keyboardType: TextInputType.number,
                validator: (v) => v?.isEmpty ?? true ? 'Required' : null,
              ),
              const SizedBox(height: 24),
              Card(
                color: _currentPosition != null ? AppColors.accent : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _currentPosition != null ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            _currentPosition != null ? LucideIcons.checkCircle : LucideIcons.mapPin,
                            color: _currentPosition != null ? AppColors.primary : AppColors.muted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currentPosition != null 
                                    ? 'Classroom Location Secured' 
                                    : _gettingLocation 
                                        ? 'Fetching location...' 
                                        : 'Location Pending',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _currentPosition != null ? AppColors.primary : AppColors.foreground,
                                  ),
                                ),
                                if (_locationError != null)
                                  Text(
                                    _locationError!,
                                    style: const TextStyle(color: AppColors.destructive, fontSize: 12),
                                  ),
                                if (_currentPosition == null && !_gettingLocation && _locationError == null)
                                  const Text(
                                    'The app will automatically use your current location.',
                                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_currentPosition == null && !_gettingLocation) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _getLocation,
                          icon: const Icon(LucideIcons.refreshCw, size: 16),
                          label: const Text('Retry GPS Capture'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: state.isLoading ? null : _submit,
                child: state.isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Create Session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
