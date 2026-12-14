import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import '../config/app_colors.dart';
import '../config/app_localizations.dart';
import '../services/permission_service.dart';
import '../services/storage_service.dart';
import 'analysis_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  FlashMode _flashMode = FlashMode.off;
  int _totalItems = 0;
  
  // Responsive variables
  late double screenHeight;
  late double screenWidth;
  late double bottomNavBarHeight;
  late EdgeInsets viewInsets;
  late EdgeInsets viewPadding;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _loadItemCount();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isEmpty) return;

      _controller = CameraController(
        _cameras!.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();
      await _controller!.setFlashMode(_flashMode);

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      developer.log('Camera initialization error: $e', name: 'CameraScreen');
    }
  }

  void _loadItemCount() {
    setState(() {
      _totalItems = StorageService.getTotalAnalysesCount() + 
                    StorageService.getTotalNotesCount();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      final current = _controller;
      if (current == null || !current.value.isInitialized) return;
      if (mounted) {
        setState(() {
          _isInitialized = false;
        });
      }
      _controller = null;
      current.dispose();
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null) {
        _initializeCamera();
      }
      _loadItemCount(); // Reload count when app resumes
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    
    // Update responsive dimensions
    screenHeight = MediaQuery.of(context).size.height;
    screenWidth = MediaQuery.of(context).size.width;
    viewInsets = MediaQuery.of(context).viewInsets;
    viewPadding = MediaQuery.of(context).viewPadding;
    
    // Calculate bottom safe area with gesture navigation consideration
    bottomNavBarHeight = viewPadding.bottom > 0 
        ? viewPadding.bottom + 16  // Standard navigation bar + extra padding
        : 34.0; // Gesture navigation area (approximate)

    if (!_isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera Preview
          Positioned.fill(
            child: CameraPreview(_controller!),
          ),

          // Top Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 10,
                left: 16,
                right: 16,
                bottom: 10,
              ),
              decoration: const BoxDecoration(
                gradient: AppColors.darkGradient,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // History Button dengan Badge
                  _buildHistoryButton(),

                  // Title
                  Text(
                    localizations.cameraTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  // Settings Button
                  IconButton(
                    tooltip: localizations.settings,
                    icon: const Icon(Icons.settings, color: Colors.white, size: 28),
                    onPressed: () {
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute<void>(builder: (context) => const SettingsScreen()),
                      ).then((_) => _loadItemCount()); // Reload count after returning
                    },
                  ),
                ],
              ),
            ),
          ),

          // Flash Toggle - Responsive positioning
          Positioned(
            top: viewPadding.top + (screenHeight * 0.08), // 8% from top
            left: screenWidth * 0.04, // 4% from left
            child: CircleAvatar(
              radius: screenWidth * 0.06, // Responsive radius
              backgroundColor: Colors.black54,
              child: IconButton(
                tooltip: localizations.flash,
                icon: Icon(
                  _getFlashIcon(),
                  color: _flashMode == FlashMode.off ? Colors.white : Colors.yellow,
                  size: screenWidth * 0.05, // Responsive icon size
                ),
                onPressed: _toggleFlash,
              ),
            ),
          ),

          // Bottom Controls - Fully Responsive with Navigation Bar/Gesture Support
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              // Dynamic height based on device dimensions and navigation type
              height: (screenHeight * 0.15) + bottomNavBarHeight,
              decoration: const BoxDecoration(
                gradient: AppColors.darkGradient,
              ),
              child: Column(
                children: [
                  // Control buttons area
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: screenHeight * 0.02,
                        left: screenWidth * 0.05,
                        right: screenWidth * 0.05,
                        bottom: bottomNavBarHeight * 0.3,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Gallery Button
                          _buildControlButton(
                            icon: Icons.photo_library,
                            tooltip: localizations.gallery,
                            onPressed: _pickFromGallery,
                            iconSize: screenWidth * 0.07,
                            buttonSize: screenWidth * 0.14,
                          ),

                          // Shutter Button with accessible Semantics label
                          Semantics(
                            button: true,
                            label: localizations.takePhoto,
                            child: GestureDetector(
                              onTap: _takePicture,
                            child: Container(
                              // Increased touch area for better accessibility
                              width: screenWidth * 0.2,
                              height: screenWidth * 0.2,
                              padding: EdgeInsets.all(screenWidth * 0.01), // Touch padding
                              child: Container(
                                width: screenWidth * 0.18,
                                height: screenWidth * 0.18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: AppColors.primary, 
                                    width: screenWidth * 0.012,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.3),
                                      blurRadius: screenWidth * 0.03,
                                      offset: Offset(0, screenWidth * 0.015),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.camera_alt,
                                  size: screenWidth * 0.09,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            ),
                          ),

                          // Switch Camera Button
                          _buildControlButton(
                            icon: Icons.flip_camera_ios,
                            tooltip: localizations.switchCamera,
                            onPressed: _switchCamera,
                            iconSize: screenWidth * 0.07,
                            buttonSize: screenWidth * 0.14,
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Safe area for navigation bar/gesture
                  SizedBox(height: bottomNavBarHeight * 0.7),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // History Button dengan Badge Counter
  Widget _buildHistoryButton() {
    return IconButton(
      tooltip: 'History',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.history, color: Colors.white, size: 28),
          
          // Badge untuk menampilkan jumlah items
          if (_totalItems > 0)
            Positioned(
              right: -8,
              top: -8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black, width: 2),
                ),
                constraints: const BoxConstraints(
                  minWidth: 20,
                  minHeight: 20,
                ),
                child: Text(
                  _totalItems > 99 ? '99+' : '$_totalItems',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
      onPressed: () {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(builder: (context) => const HistoryScreen()),
        ).then((_) {
          // Reload count setelah kembali dari history screen
          _loadItemCount();
        });
      },
    );
  }

  // Helper method for building responsive control buttons
  Widget _buildControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    required double iconSize,
    required double buttonSize,
  }) {
    return Container(
      width: buttonSize,
      height: buttonSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white24,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: screenWidth * 0.02,
            offset: Offset(0, screenWidth * 0.01),
          ),
        ],
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(
          icon,
          color: Colors.white,
          size: iconSize,
        ),
        onPressed: onPressed,
      ),
    );
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.setFlashMode(_flashMode);
      final XFile image = await controller.takePicture();

      if (mounted) {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (context) => AnalysisScreen(imagePath: image.path),
          ),
        ).then((_) {
          if (mounted) _loadItemCount();
        });
      }
    } catch (e) {
      developer.log('Error taking picture: $e', name: 'CameraScreen');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      bool hasPermission = await PermissionService.checkStoragePermission();
      if (!hasPermission) {
        hasPermission = await PermissionService.requestStoragePermission();
        if (!hasPermission) return;
      }

      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(
            builder: (context) => AnalysisScreen(imagePath: image.path),
          ),
        ).then((_) {
          if (mounted) _loadItemCount();
        });
      }
    } catch (e) {
      developer.log('Error picking from gallery: $e', name: 'CameraScreen');
    }
  }

  Future<void> _switchCamera() async {
    final cameras = _cameras;
    final current = _controller;
    if (cameras == null || cameras.length < 2 || current == null) return;

    final newCamera = current.description == cameras.first
        ? cameras.last
        : cameras.first;

    if (mounted) {
      setState(() {
        _isInitialized = false;
        _controller = null;
      });
    } else {
      _controller = null;
    }

    await current.dispose();

    final nextController = CameraController(
      newCamera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await nextController.initialize();
    await nextController.setFlashMode(_flashMode);

    if (!mounted) {
      await nextController.dispose();
      return;
    }
    setState(() {
      _controller = nextController;
      _isInitialized = true;
    });
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    switch (_flashMode) {
      case FlashMode.off:
        _flashMode = FlashMode.auto;
        break;
      case FlashMode.auto:
        _flashMode = FlashMode.always;
        break;
      case FlashMode.always:
        _flashMode = FlashMode.off;
        break;
      default:
        _flashMode = FlashMode.off;
    }

    await controller.setFlashMode(_flashMode);
    if (mounted) {
      setState(() {});
    }
  }

  IconData _getFlashIcon() {
    switch (_flashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      default:
        return Icons.flash_off;
    }
  }
}