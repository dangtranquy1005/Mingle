import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../providers/user_provider.dart';
import '../../services/post_service.dart';
import '../../services/story_service.dart';
import '../home/home_screen.dart';

class UploadScreen extends StatefulWidget {
  final int initialTab;
  const UploadScreen({super.key, this.initialTab = 0});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<File> _imageFiles = []; // Hỗ trợ nhiều ảnh
  File? _videoFile;
  VideoPlayerController? _videoController;
  final _captionController = TextEditingController();
  bool _isLoading = false;
  bool _isVideo = false;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _captionController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _pickMultipleImages() async {
    final picked = await _picker.pickMultiImage(imageQuality: 90);
    if (picked.isNotEmpty) {
      setState(() {
        _imageFiles = picked.map((e) => File(e.path)).toList();
        _videoFile = null;
        _isVideo = false;
        _videoController?.dispose();
        _videoController = null;
      });
    }
  }

  // Chụp ảnh bằng camera
  Future<void> _pickCamera() async {
    final picked = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() {
        _imageFiles = [File(picked.path)];
        _videoFile = null;
        _isVideo = false;
      });
    }
  }

  // Chọn video
  Future<void> _pickVideo(ImageSource source) async {
    final picked = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 3), // Giới hạn 3 phút
    );
    if (picked != null) {
      final file = File(picked.path);
      _videoController?.dispose();
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      setState(() {
        _videoFile = file;
        _imageFiles = [];
        _isVideo = true;
        _videoController = controller;
      });
    }
  }

  Future<void> _uploadPost() async {
    if (_imageFiles.isEmpty && _videoFile == null) {
      _showSnackBar('Vui lòng chọn ảnh hoặc video');
      return;
    }

    final user = context.read<UserProvider>().user;
    if (user == null) return;

    setState(() => _isLoading = true);

    final result = await PostService().uploadPost(
      mediaFiles: _isVideo ? [_videoFile!] : _imageFiles,
      mediaType: _isVideo ? 'video' : 'image',
      description: _captionController.text.trim(),
      userId: user.uid,
      username: user.username,
      userPhotoUrl: user.photoUrl,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (result == 'success') {
        setState(() {
          _imageFiles = [];
          _videoFile = null;
          _videoController?.dispose();
          _videoController = null;
          _isVideo = false;
        });
        _captionController.clear();
        _showSnackBar('Đăng bài thành công! 🎉');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      } else {
        _showSnackBar('Lỗi: $result');
      }
    }
  }

  Future<void> _uploadStory() async {
    if (_imageFiles.isEmpty) {
      _showSnackBar('Vui lòng chọn ảnh cho story');
      return;
    }
    final user = context.read<UserProvider>().user;
    if (user == null) return;

    setState(() => _isLoading = true);
    final result = await StoryService().uploadStory(
      imageFile: _imageFiles.first,
      userId: user.uid,
      username: user.username,
      userPhotoUrl: user.photoUrl,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (result == 'success') {
        setState(() => _imageFiles = []);
        _showSnackBar('Story đã được đăng! ✨');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
      } else {
        _showSnackBar('Lỗi: $result');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Đăng tải',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.black,
          labelColor: Colors.black,
          unselectedLabelColor: Colors.grey,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorWeight: 2,
          dividerColor: Colors.grey[200],
          tabs: const [
            Tab(text: 'Bài đăng'),
            Tab(text: 'Story'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPostTab(),
          _buildStoryTab(),
        ],
      ),
    );
  }

  Widget _buildPostTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Preview is at the top
          _buildPreview(),

          const SizedBox(height: 24),

          // Caption (viết chú thích)
          TextField(
            controller: _captionController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Viết chú thích...',
              fillColor: Colors.white,
              filled: true,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
              contentPadding: const EdgeInsets.all(12),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: Colors.black, width: 2.5),
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: Colors.black, width: 2.5),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: Colors.black, width: 3),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Submit button
          GestureDetector(
            onTap: _isLoading ? null : _uploadPost,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _isLoading ? Colors.grey[300] : Colors.white,
                border: Border.all(color: Colors.black, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black,
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.black,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'ĐĂNG BÀI VIẾT',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    Widget mediaWidget;

    if (_isVideo && _videoController != null && _videoController!.value.isInitialized) {
      mediaWidget = Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _videoController!.value.isPlaying
                    ? _videoController!.pause()
                    : _videoController!.play();
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: const BoxDecoration(
                color: Colors.black,
              ),
              child: Text(
                _formatDuration(_videoController!.value.duration),
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      );
    } else if (_imageFiles.isNotEmpty) {
      if (_imageFiles.length == 1) {
        mediaWidget = Image.file(
          _imageFiles.first,
          height: 300,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } else {
        mediaWidget = Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Đã chọn ${_imageFiles.length} ảnh',
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemCount: _imageFiles.length,
              itemBuilder: (_, index) => Image.file(
                _imageFiles[index],
                fit: BoxFit.cover,
              ),
            ),
          ],
        );
      }
    } else {
      // Placeholder when no media selected
      return GestureDetector(
        onTap: _showMediaSelectionOptions,
        child: Container(
          height: 250,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black,
                offset: Offset(4, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_photo_alternate_outlined,
                size: 48,
                color: Colors.black,
              ),
              SizedBox(height: 12),
              Text(
                'CHẠM ĐỂ CHỌN ẢNH HOẶC VIDEO',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Wrap selected media preview with a Neo-Brutalist container
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black,
                offset: Offset(4, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: mediaWidget,
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: _showMediaSelectionOptions,
          icon: const Icon(Icons.sync, size: 16, color: Colors.black),
          label: const Text(
            'Chọn phương tiện khác',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildStoryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GestureDetector(
            onTap: _showStoryImageOptions,
            child: Container(
              height: 350,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black,
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: _imageFiles.isNotEmpty
                  ? Image.file(_imageFiles.first, fit: BoxFit.cover)
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 48,
                          color: Colors.black,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'CHẠM ĐỂ CHỌN ẢNH STORY',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (_imageFiles.isNotEmpty) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _showStoryImageOptions,
              icon: const Icon(Icons.sync, size: 16, color: Colors.black),
              label: const Text(
                'Chọn ảnh khác',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Story sẽ tự động biến mất sau 24 giờ',
            style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: _isLoading ? null : _uploadStory,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _isLoading ? Colors.grey[300] : Colors.white,
                border: Border.all(color: Colors.black, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black,
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.black,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'ĐĂNG STORY',
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMediaSelectionOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Colors.black),
              title: const Text('Chọn ảnh từ thư viện'),
              onTap: () {
                Navigator.pop(context);
                _pickMultipleImages();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Colors.black),
              title: const Text('Chụp ảnh mới'),
              onTap: () {
                Navigator.pop(context);
                _pickCamera();
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.video_library_outlined, color: Colors.black),
              title: const Text('Chọn video từ thư viện'),
              subtitle: const Text('Tối đa 3 phút', style: TextStyle(fontSize: 12, color: Colors.grey)),
              onTap: () {
                Navigator.pop(context);
                _pickVideo(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam_outlined, color: Colors.black),
              title: const Text('Quay video mới'),
              onTap: () {
                Navigator.pop(context);
                _pickVideo(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showStoryImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Colors.black),
              title: const Text('Chọn ảnh từ thư viện'),
              onTap: () {
                Navigator.pop(context);
                _pickMultipleImages();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Colors.black),
              title: const Text('Chụp ảnh mới'),
              onTap: () {
                Navigator.pop(context);
                _pickCamera();
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}