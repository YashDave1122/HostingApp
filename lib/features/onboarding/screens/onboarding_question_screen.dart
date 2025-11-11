
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pre_dashboard/shared/theme/app_colors.dart';
import 'package:pre_dashboard/shared/theme/app_text_styles.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';
import '../provider/onboarding_provider.dart';

import '../widgets/custom_text_field.dart';
import '../../../shared/widgets/custom_button.dart';

class OnboardingQuestionScreen extends ConsumerStatefulWidget {
  const OnboardingQuestionScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<OnboardingQuestionScreen> createState() => _OnboardingQuestionScreenState();
}

class _OnboardingQuestionScreenState extends ConsumerState<OnboardingQuestionScreen> {

  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _audioPath;
  CameraController? _cameraController;
  VideoPlayerController? _videoPlayerController;
  bool _isCameraInitialized = false;
  XFile? _videoFile;
  String _answerText = '';
  bool _hasAudioRecording = false;
  bool _hasVideoRecording = false;
  bool _isRecordingAudio = false;
  bool _isRecordingVideo = false;
  bool _isPlayingAudio = false;
  String? _videoPath;
  List<CameraDescription>? _cameras;
  Duration? _audioDuration;


  final List<double> _waveformData = [];
  Timer? _waveformTimer;


  @override
  void initState() {

    super.initState();
    _initializeCamera();
  }
  @override
  void dispose() {
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    _waveformTimer?.cancel();
    super.dispose();
  }
  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras!.first,
          ResolutionPreset.medium,
          enableAudio: true, // Enable audio for video recording
        );

        await _cameraController!.initialize();

        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }
  Future<void> _startVideoRecording() async {
    if (!_isCameraInitialized || _cameraController == null) return;

    // Check camera and microphone permissions
    if (!await _checkCameraPermission() || !await _checkMicrophonePermission()) {
      return;
    }

    try {
      await _cameraController!.startVideoRecording();

      setState(() {
        _isRecordingVideo = true;
        _hasVideoRecording = false;
      });
    } catch (e) {
      print('Error starting video recording: $e');
      _showErrorSnackBar('Failed to start video recording');
    }
  }

  // Future<void> _stopVideoRecording() async {
  //   print("Stopping but not stopped");
  //   if (!_isCameraInitialized || _cameraController == null) return;
  //
  //   try {
  //     final videoFile = await _cameraController!.stopVideoRecording();
  //     _videoPath = videoFile.path;
  //
  //     // Initialize video player for playback
  //     _videoPlayerController = VideoPlayerController.file(videoFile as File);
  //     await _videoPlayerController!.initialize();
  //
  //     setState(() {
  //       _isRecordingVideo = false;
  //       _hasVideoRecording = true;
  //     });
  //   } catch (e) {
  //     print('Error stopping video recording: $e');
  //     _showErrorSnackBar('Failed to stop video recording');
  //   }
  // }
  Future<void> _stopVideoRecording() async {
    print("Stopping video recording");

    if (!_isCameraInitialized || _cameraController == null) {
      print("Camera not initialized or controller is null");
      return;
    }

    try {
      // Check if we're actually recording
      if (!_isRecordingVideo) {
        print("No video is currently recording");
        return;
      }

      // Stop video recording - returns XFile, not File
      final XFile videoFile = await _cameraController!.stopVideoRecording();
      print("Video recorded at: ${videoFile.path}");

      // Convert XFile to File for video player
      final File videoFileObj = File(videoFile.path);

      // Initialize video player for playback
      _videoPlayerController = VideoPlayerController.file(videoFileObj);
      await _videoPlayerController!.initialize();

      setState(() {
        _isRecordingVideo = false;
        _hasVideoRecording = true;
        _videoFile = videoFile;
      });

      print("Video recording stopped successfully");

    } catch (e) {
      print('Error stopping video recording: $e');
      _showErrorSnackBar('Failed to stop video recording');

      // Reset recording state on error
      setState(() {
        _isRecordingVideo = false;
      });
    }
  }

  Future<void> _playVideoRecording() async {
    if (_videoPlayerController == null) return;

    try {
      await _videoPlayerController!.play();
    } catch (e) {
      print('Error playing video: $e');
      _showErrorSnackBar('Failed to play video');
    }
  }

  Future<void> _pauseVideoRecording() async {
    if (_videoPlayerController == null) return;

    try {
      await _videoPlayerController!.pause();
    } catch (e) {
      print('Error pausing video: $e');
    }
  }
  void _handleTextAnswerChanged(String text) {
    setState(() {
      _answerText = text;
    });
  }


  // Future<void> _startAudioRecording() async {
  //   print("Started audio recording");
  //   // Check and request microphone permission
  //   if (!await _checkMicrophonePermission()) {
  //     return;
  //   }
  //
  //   try {
  //     // Start recording - CORRECTED FOR LATEST VERSION
  //     final isRecording = await _audioRecorder.isRecording();
  //     if (!isRecording) {
  //       // For latest versions, you need to specify a path
  //       final tempDir = await getTemporaryDirectory();
  //       final path = '${tempDir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
  //
  //       await _audioRecorder.start(
  //         RecordConfig(encoder: AudioEncoder.aacLc),
  //         path: path, // Add the path parameter
  //       );
  //
  //       setState(() {
  //         _isRecordingAudio = true;
  //         _hasAudioRecording = false;
  //       });
  //     }
  //
  //   } catch (e) {
  //     print('Error starting recording: $e');
  //     _showErrorSnackBar('Failed to start recording');
  //   }
  // }
  Future<void> _startAudioRecording() async {
    print("Started audio recording");

    if (!await _checkMicrophonePermission()) {
      return;
    }

    try {
      final isRecording = await _audioRecorder.isRecording();
      if (!isRecording) {
        final tempDir = await getTemporaryDirectory();
        final path = '${tempDir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(
          RecordConfig(encoder: AudioEncoder.aacLc),
          path: path,
        );

        // Start waveform animation
        _startWaveformAnimation();

        setState(() {
          _isRecordingAudio = true;
          _hasAudioRecording = false;
          _audioPath = path;
        });
      }

    } catch (e) {
      print('Error starting recording: $e');
      _showErrorSnackBar('Failed to start recording');
    }
  }

  // Future<void> _stopAudioRecording() async {
  //   try {
  //     // Stop recording and get the file path
  //     final path = await _audioRecorder.stop();
  //
  //     setState(() {
  //       _isRecordingAudio = false;
  //       _hasAudioRecording = true;
  //       _audioPath = path;
  //     });
  //
  //     // Get audio duration - CORRECTED METHOD
  //     if (path != null) {
  //       // Method 1: Using setSource and then getDuration
  //       await _audioPlayer.setSource(UrlSource(path));
  //       final duration = await _audioPlayer.getDuration();
  //
  //       setState(() {
  //         _audioDuration = duration;
  //       });
  //     }
  //
  //   } catch (e) {
  //     print('Error stopping recording: $e');
  //     _showErrorSnackBar('Failed to stop recording');
  //   }
  // }
  Future<void> _stopAudioRecording() async {
    try {
      // Stop waveform animation first
      _stopWaveformAnimation();

      await _audioRecorder.stop();

      setState(() {
        _isRecordingAudio = false;
        _hasAudioRecording = true;
      });

      // Get audio duration
      if (_audioPath != null) {
        await _getAudioDuration(_audioPath!);
      }

    } catch (e) {
      print('Error stopping recording: $e');
      _showErrorSnackBar('Failed to stop recording');
    }
  }
  void _startWaveformAnimation() {
    _waveformData.clear();
    // Initialize with some data
    for (int i = 0; i < 20; i++) {
      _waveformData.add(10.0);
    }

    _waveformTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (mounted) {
        setState(() {
          // Generate random waveform data for animation
          for (int i = 0; i < _waveformData.length; i++) {
            // Create a more natural waveform pattern
            final baseHeight = 10.0 + sin(i * 0.5) * 8.0;
            final randomVariation = Random().nextDouble() * 15.0;
            _waveformData[i] = baseHeight + randomVariation;
          }
        });
      }
    });
  }

  void _stopWaveformAnimation() {
    _waveformTimer?.cancel();
    _waveformTimer = null;
    if (mounted) {
      setState(() {
        _waveformData.clear();
      });
    }
  }

  // Future<void> _getAudioDuration(String path) async {
  //   try {
  //     final tempPlayer = AudioPlayer();
  //     await tempPlayer.setSource(UrlSource(path));
  //
  //     await Future.delayed(const Duration(milliseconds: 100));
  //     final duration = tempPlayer.duration;
  //
  //     if (duration != null && mounted) {
  //       setState(() {
  //         _audioDuration = duration;
  //       });
  //     }
  //     await tempPlayer.dispose();
  //   } catch (e) {
  //     print('Error getting audio duration: $e');
  //     if (mounted) {
  //       setState(() {
  //         _audioDuration = const Duration(seconds: 0);
  //       });
  //     }
  //   }
  // }
  Future<void> _getAudioDuration(String path) async {
    try {
      final tempPlayer = AudioPlayer();
      Duration? detectedDuration;

      // Listen for duration changes
      final subscription = tempPlayer.onDurationChanged.listen((duration) {
        detectedDuration = duration;
      });

      // Set the source - this will trigger duration detection
      await tempPlayer.setSource(UrlSource(path));

      // Wait for duration to be detected (with timeout)
      await Future.delayed(const Duration(milliseconds: 500));

      // Cancel the subscription
      await subscription.cancel();

      // Dispose the player
      await tempPlayer.dispose();

      if (mounted) {
        setState(() {
          _audioDuration = detectedDuration ?? const Duration(seconds: 0);
        });
      }

    } catch (e) {
      print('Error getting audio duration: $e');
      if (mounted) {
        setState(() {
          _audioDuration = const Duration(seconds: 0);
        });
      }
    }
  }
  Future<void> _playAudioRecording() async {
    if (_audioPath == null) return;

    try {
      setState(() {
        _isPlayingAudio = true;
      });

      await _audioPlayer.play(UrlSource(_audioPath!));

      // Listen for completion
      _audioPlayer.onPlayerComplete.listen((_) {
        setState(() {
          _isPlayingAudio = false;
        });
      });

    } catch (e) {
      print('Error playing audio: $e');
      _showErrorSnackBar('Failed to play recording');
      setState(() {
        _isPlayingAudio = false;
      });
    }
  }

  Future<void> _pauseAudioRecording() async {
    await _audioPlayer.pause();
    setState(() {
      _isPlayingAudio = false;
    });
  }

  // void _cancelAudioRecording() {
  //   _audioRecorder.stop();
  //   setState(() {
  //     _isRecordingAudio = false;
  //   });
  // }

  void _deleteAudioRecording() {
    setState(() {
      _hasAudioRecording = false;
      _audioPath = null;
      _audioDuration = null;
      _isPlayingAudio = false;
    });
    _audioPlayer.stop();
  }

  Future<bool> _checkMicrophonePermission() async {
    try {
      // Check current status first
      final status = await Permission.microphone.status;

      if (status.isGranted) {
        return true;
      } else if (status.isDenied) {
        // Request permission
        final newStatus = await Permission.microphone.request();
        return newStatus.isGranted;
      } else if (status.isPermanentlyDenied) {
        // Show dialog to guide user to app settings
        _showPermissionDeniedDialog('camera');
        return false;
      }

      return false;
    } catch (e) {
      print('Permission check error: $e');
      // If permission handler fails, try to proceed anyway (for development)
      // In production, you might want to handle this differently
      return true;
    }
  }

  // void _showPermissionDeniedDialog() {
  //   showDialog(
  //     context: context,
  //     builder: (BuildContext context) => AlertDialog(
  //       title: const Text('Microphone Permission Required'),
  //       content: const Text(
  //         'This app needs microphone access to record audio. '
  //             'Please enable it in your app settings.',
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.of(context).pop(),
  //           child: const Text('Cancel'),
  //         ),
  //         TextButton(
  //           onPressed: () {
  //             Navigator.of(context).pop();
  //             openAppSettings();
  //           },
  //           child: const Text('Open Settings'),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  void _showPermissionDeniedDialog(String permission) {
    showDialog(
      context: context,
      builder: (BuildContext context) =>
          AlertDialog(
            title: Text('$permission Permission Required'),
            content: Text(
              'This app needs $permission access to record video. '
                  'Please enable it in your app settings.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  openAppSettings();
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }


  void _deleteVideoRecording() {
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    _videoPath = null;

    setState(() {
      _hasVideoRecording = false;
    });
  }

  Future<bool> _checkCameraPermission() async {
    try {
      final status = await Permission.camera.status;

      if (status.isGranted) {
        return true;
      } else if (status.isDenied) {
        final newStatus = await Permission.camera.request();
        return newStatus.isGranted;
      } else if (status.isPermanentlyDenied) {
        _showPermissionDeniedDialog('Camera');
        return false;
      }

      return false;
    } catch (e) {
      print('Camera permission error: $e');
      return false;
    }
  }

  // void _handleNextPressed() {
  //   // Log the state and proceed
  //   print('Answer text: $_answerText');
  //   print('Has audio: $_hasAudioRecording');
  //   print('Has video: $_hasVideoRecording');
  //
  //   // Navigate to next screen or submit
  // }

  @override
  Widget build(BuildContext context) {
    var Width = MediaQuery.of(context).size.width;
    var Height = MediaQuery.of(context).size.height;
    final hasRecordings = _hasAudioRecording || _hasVideoRecording;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.arrow_back_ios, size: 20, color: AppColors.darkTextPrimary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
               SizedBox(height: Height*0.041),


              Text(
                'Why do you want to host with us ?',
                style: AppTextStyles.darkHeadline,
              ),
               SizedBox(height: Height*0.00012),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tell us about your intent and what motivates you to create experiences',
                        style: AppTextStyles.darkBodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                       SizedBox(height:Height*0.0002),

                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.darkSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.darkBorder),
                        ),
                        child: TextField(
                          onChanged: _handleTextAnswerChanged,
                          controller: TextEditingController(text: _answerText)
                            ..selection = TextSelection.collapsed(offset: _answerText.length),
                          maxLines: 6,
                          maxLength: 600,
                          style: AppTextStyles.darkBodyLarge.copyWith(color: AppColors.darkTextPrimary),
                          decoration: InputDecoration(
                            hintText: 'Share your thoughts, experience, and what you\'ll bring to the community...',
                            hintStyle: AppTextStyles.darkBodySmall.copyWith(color: AppColors.darkTextSecondary),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                            counterText: '',
                            counterStyle: AppTextStyles.darkBodySmall,
                          ),
                        ),
                      ),
                       SizedBox(height: Height*0.03),

                      // Audio Recording Section
                      if (_isRecordingAudio)
                        _buildAudioRecordingUI()
                      else if (_hasAudioRecording)
                        _buildRecordedAudioUI()
                      else
                        _buildAudioRecordingButton(),

                       SizedBox(height: Height*0.021),

                      // Video Recording Section
                      if (_isRecordingVideo)
                        _buildVideoRecordingUI()
                      else if (_hasVideoRecording)
                        _buildRecordedVideoUI()
                      else
                        _buildVideoRecordingButton(),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),


            ],
          ),
        ),
      ),
    );
  }


  Widget _buildAudioRecordingButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _startAudioRecording,
        icon: const Icon(Icons.mic_none, size: 20, color: AppColors.darkTextPrimary),
        label: const Text('Record Audio Answer', style: TextStyle(color: AppColors.darkTextPrimary)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          side: BorderSide(color: AppColors.darkBorder),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }


  // Widget _buildAudioRecordingUI() {
  //   return Container(
  //     width: double.infinity,
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: AppColors.darkSurface,
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: AppColors.darkBorder),
  //     ),
  //     child: Column(
  //       children: [
  //         // Recording indicator
  //         const Icon(Icons.mic, color: Colors.red, size: 40),
  //         const SizedBox(height: 16),
  //         Text(
  //           'Recording...',
  //           style: AppTextStyles.darkBodyLarge.copyWith(color: Colors.red),
  //         ),
  //         const SizedBox(height: 16),
  //
  //         // Stop button
  //         SizedBox(
  //           width: double.infinity,
  //           child: ElevatedButton(
  //             onPressed: _stopAudioRecording,
  //             style: ElevatedButton.styleFrom(
  //               backgroundColor: Colors.red,
  //               foregroundColor: Colors.white,
  //             ),
  //             child: const Text('Stop Recording'),
  //           ),
  //         ),
  //         const SizedBox(height: 8),
  //
  //         // Cancel button
  //         SizedBox(
  //           width: double.infinity,
  //           child: OutlinedButton(
  //             onPressed: _cancelAudioRecording,
  //             style: OutlinedButton.styleFrom(
  //               foregroundColor: AppColors.darkTextPrimary,
  //               side: BorderSide(color: AppColors.darkBorder),
  //             ),
  //             child: const Text('Cancel'),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  Widget _buildAudioRecordingUI() {
    var Width = MediaQuery.of(context).size.width;
    var Height = MediaQuery.of(context).size.height;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Column(
        children: [
          // Recording indicator with pulse animation
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Pulsing red dot
              Container(
                width: Width*0.021,
                height: Height*0.025,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
               SizedBox(width: Width*0.021),
              // Pulse animation
              TweenAnimationBuilder(
                tween: Tween(begin: 0.5, end: 1.0),
                duration: const Duration(milliseconds: 1000),
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Container(
                      width: Width*0.021,
                      height: Height*0.021,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(1.0 - value),
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                },
                // repeat: true,
              ),
               SizedBox(width: Width*0.02),
              Text(
                'Recording...',
                style: AppTextStyles.darkBodyLarge.copyWith(color: Colors.red),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Waveform Animation
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: _buildWaveform(),
            ),
          ),

          const SizedBox(height: 24),

          // Stop button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _stopAudioRecording,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Stop Recording'),
            ),
          ),
          const SizedBox(height: 8),

          // Cancel button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _cancelAudioRecording,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.darkTextPrimary,
                side: BorderSide(color: AppColors.darkBorder),
              ),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }
  void _cancelAudioRecording() {
    _stopWaveformAnimation();
    _audioRecorder.stop();
    setState(() {
      _isRecordingAudio = false;
    });
  }
  Color _getWaveformColor(int index, double height) {
    // Create a gradient-like effect from left to right
    final baseColor = AppColors.darkAccent;
    final maxHeight = 35.0;
    final normalizedHeight = height / maxHeight;

    // Make taller bars more opaque
    return baseColor.withOpacity(0.3 + normalizedHeight * 0.7);
  }
  Widget _buildWaveform() {
    if (_waveformData.isEmpty) {
      return Container(
        height: 40,
        child: Center(
          child: Text(
            'Starting recording...',
            style: AppTextStyles.darkBodySmall,
          ),
        ),
      );
    }

    return Container(
      height: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: _waveformData.asMap().entries.map((entry) {
          final index = entry.key;
          final height = entry.value;

          return Container(
            width: 3,
            height: height.clamp(8.0, 35.0),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: _getWaveformColor(index, height),
              borderRadius: BorderRadius.circular(1.5),
            ),
          );
        }).toList(),
      ),
    );
  }



  Widget _buildRecordedAudioUI() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _isPlayingAudio ? _pauseAudioRecording : _playAudioRecording,
            icon: Icon(
              _isPlayingAudio ? Icons.pause : Icons.play_arrow,
              color: AppColors.darkAccent,
              size: 30,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Audio recording',
                  style: AppTextStyles.darkBodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _audioDuration != null
                      ? 'Duration: ${_audioDuration!.inSeconds} seconds'
                      : 'Tap to play',
                  style: AppTextStyles.darkBodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _deleteAudioRecording,
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }

  // Widget _buildVideoRecordingButton() {
  //   return SizedBox(
  //     width: double.infinity,
  //     child: OutlinedButton.icon(
  //       onPressed: _startVideoRecording,
  //       icon: const Icon(Icons.videocam_outlined, size: 20, color: AppColors.darkTextPrimary),
  //       label: const Text('Record Video Answer', style: TextStyle(color: AppColors.darkTextPrimary)),
  //       style: OutlinedButton.styleFrom(
  //         foregroundColor: AppColors.darkTextPrimary,
  //         side: BorderSide(color: AppColors.darkBorder),
  //         padding: const EdgeInsets.symmetric(vertical: 16),
  //         shape: RoundedRectangleBorder(
  //           borderRadius: BorderRadius.circular(12),
  //         ),
  //       ),
  //     ),
  //   );
  // }
  Widget _buildVideoRecordingButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _startVideoRecording,
        icon: const Icon(Icons.videocam_outlined, size: 20, color: AppColors.darkTextPrimary),
        label: const Text('Record Video Answer', style: TextStyle(color: AppColors.darkTextPrimary)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          side: BorderSide(color: AppColors.darkBorder),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // Widget _buildVideoRecordingUI() {
  //   return Container(
  //     width: double.infinity,
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: AppColors.darkSurface,
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: AppColors.darkBorder),
  //     ),
  //     child: Column(
  //       children: [
  //         Container(
  //           height: 200,
  //           decoration: BoxDecoration(
  //             color: AppColors.darkBackground,
  //             borderRadius: BorderRadius.circular(8),
  //             border: Border.all(color: AppColors.darkBorder),
  //           ),
  //           child: const Center(
  //             child: Column(
  //               mainAxisAlignment: MainAxisAlignment.center,
  //               children: [
  //                 Icon(Icons.videocam, size: 40, color: AppColors.darkAccent),
  //                 SizedBox(height: 8),
  //                 Text('Recording video...', style: TextStyle(color: AppColors.darkTextPrimary)),
  //               ],
  //             ),
  //           ),
  //         ),
  //         const SizedBox(height: 16),
  //         SizedBox(
  //           width: double.infinity,
  //           child: OutlinedButton(
  //             onPressed: () {
  //               setState(() {
  //                 _isRecordingVideo = false;
  //               });
  //             },
  //             style: OutlinedButton.styleFrom(
  //               foregroundColor: AppColors.darkTextPrimary,
  //               side: BorderSide(color: AppColors.darkBorder),
  //             ),
  //             child: const Text('Cancel'),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  Widget _buildVideoRecordingUI() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Column(
        children: [
          // Camera preview
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.darkBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.darkBorder),
            ),
            child: _isCameraInitialized && _cameraController != null
                ? CameraPreview(_cameraController!)
                : const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.videocam, size: 40, color: AppColors.darkAccent),
                  SizedBox(height: 8),
                  Text('Initializing camera...', style: TextStyle(color: AppColors.darkTextPrimary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Recording indicator and stop button
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text('Recording...', style: TextStyle(color: Colors.red)),
              const Spacer(),
              ElevatedButton(
                onPressed: _stopVideoRecording,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Stop Recording'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Cancel button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                _cameraController?.stopVideoRecording();
                setState(() {
                  _isRecordingVideo = false;
                });
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.darkTextPrimary,
                side: BorderSide(color: AppColors.darkBorder),
              ),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildRecordedVideoUI() {
  //   return Container(
  //     width: double.infinity,
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: AppColors.darkSurface,
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: AppColors.darkBorder),
  //     ),
  //     child: Row(
  //       children: [
  //         Container(
  //           width: 60,
  //           height: 60,
  //           decoration: BoxDecoration(
  //             color: AppColors.darkBackground,
  //             borderRadius: BorderRadius.circular(8),
  //             border: Border.all(color: AppColors.darkBorder),
  //           ),
  //           child: const Icon(Icons.play_arrow, color: AppColors.darkAccent),
  //         ),
  //         const SizedBox(width: 12),
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 'Video recording',
  //                 style: AppTextStyles.darkBodyLarge.copyWith(
  //                   fontWeight: FontWeight.w600,
  //                 ),
  //               ),
  //               Text(
  //                 'Tap to play',
  //                 style: AppTextStyles.darkBodySmall,
  //               ),
  //             ],
  //           ),
  //         ),
  //         IconButton(
  //           onPressed: _deleteVideoRecording,
  //           icon: const Icon(Icons.delete_outline, color: Colors.red),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  Widget _buildRecordedVideoUI() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.darkBorder),
      ),
      child: Column(
        children: [
          // Video preview
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.darkBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.darkBorder),
            ),
            child: _videoPlayerController != null && _videoPlayerController!.value.isInitialized
                ? VideoPlayer(_videoPlayerController!)
                : const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.videocam, size: 40, color: AppColors.darkAccent),
                  SizedBox(height: 8),
                  Text('Video preview', style: TextStyle(color: AppColors.darkTextPrimary)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Video controls
          Row(
            children: [
              IconButton(
                onPressed: _videoPlayerController != null && _videoPlayerController!.value.isPlaying
                    ? _pauseVideoRecording
                    : _playVideoRecording,
                icon: Icon(
                  _videoPlayerController != null && _videoPlayerController!.value.isPlaying
                      ? Icons.pause
                      : Icons.play_arrow,
                  color: AppColors.darkAccent,
                  size: 30,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Video recording',
                      style: AppTextStyles.darkBodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Tap to play',
                      style: AppTextStyles.darkBodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _deleteVideoRecording,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }
}