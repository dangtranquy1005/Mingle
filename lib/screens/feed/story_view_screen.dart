import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:provider/provider.dart';
import '../../models/story_model.dart';
import '../../providers/user_provider.dart';
import '../../services/story_service.dart';

class StoryViewScreen extends StatefulWidget {
  final List<UserStoriesGroup> userGroups;
  final int initialUserIndex;

  const StoryViewScreen({
    super.key,
    required this.userGroups,
    required this.initialUserIndex,
  });

  @override
  State<StoryViewScreen> createState() => _StoryViewScreenState();
}

class _StoryViewScreenState extends State<StoryViewScreen> {
  late PageController _pageController;
  late int _currentUserIndex;
  late List<int> _userStoryIndices;

  @override
  void initState() {
    super.initState();
    _currentUserIndex = widget.initialUserIndex;
    _pageController = PageController(initialPage: widget.initialUserIndex);

    final currentUser = Provider.of<UserProvider>(context, listen: false).user;
    final currentUserId = currentUser?.uid ?? '';

    // Initialize the starting story index for each user group.
    // We default to the first unviewed story for each user, or 0 if all are viewed.
    _userStoryIndices = List.generate(widget.userGroups.length, (index) {
      final group = widget.userGroups[index];
      for (int i = 0; i < group.stories.length; i++) {
        if (!group.stories[i].viewers.contains(currentUserId)) {
          return i;
        }
      }
      return 0;
    });
  }

  void _goToNextUser() {
    if (_currentUserIndex < widget.userGroups.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      // Last story of last user, dismiss view screen
      Navigator.pop(context);
    }
  }

  void _goToPrevUser() {
    if (_currentUserIndex > 0) {
      // When going back, we want to show the last story of the previous user.
      final prevUserIndex = _currentUserIndex - 1;
      setState(() {
        _userStoryIndices[prevUserIndex] = widget.userGroups[prevUserIndex].stories.length - 1;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      // First user, first story: do nothing
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.userGroups.length,
        onPageChanged: (index) {
          setState(() {
            _currentUserIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final group = widget.userGroups[index];
          return SingleUserStoryView(
            key: ValueKey(group.ownerId),
            group: group,
            isActive: index == _currentUserIndex,
            initialStoryIndex: _userStoryIndices[index],
            onNextUser: _goToNextUser,
            onPrevUser: _goToPrevUser,
            onStoryIndexChanged: (storyIdx) {
              _userStoryIndices[index] = storyIdx;
            },
          );
        },
      ),
    );
  }
}

class SingleUserStoryView extends StatefulWidget {
  final UserStoriesGroup group;
  final bool isActive;
  final int initialStoryIndex;
  final VoidCallback onNextUser;
  final VoidCallback onPrevUser;
  final ValueChanged<int> onStoryIndexChanged;

  const SingleUserStoryView({
    super.key,
    required this.group,
    required this.isActive,
    required this.initialStoryIndex,
    required this.onNextUser,
    required this.onPrevUser,
    required this.onStoryIndexChanged,
  });

  @override
  State<SingleUserStoryView> createState() => _SingleUserStoryViewState();
}

class _SingleUserStoryViewState extends State<SingleUserStoryView>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late int _currentStoryIndex;
  late AnimationController _progressController;
  bool _isHolding = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _currentStoryIndex = widget.initialStoryIndex;
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _nextStory();
      }
    });

    if (widget.isActive) {
      _startStory();
    }
  }

  @override
  void didUpdateWidget(covariant SingleUserStoryView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.initialStoryIndex != oldWidget.initialStoryIndex) {
      _currentStoryIndex = widget.initialStoryIndex;
      if (widget.isActive) {
        _startStory();
      }
    } else if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _startStory();
      } else {
        _progressController.stop();
        setState(() {
          _isHolding = false;
        });
      }
    }
  }

  void _startStory() {
    _progressController.forward(from: 0);
    widget.onStoryIndexChanged(_currentStoryIndex);

    // Mark as viewed
    final story = widget.group.stories[_currentStoryIndex];
    final currentUser = Provider.of<UserProvider>(context, listen: false).user;
    if (currentUser != null && !story.viewers.contains(currentUser.uid)) {
      StoryService().markStoryViewed(
        storyId: story.storyId,
        viewerId: currentUser.uid,
      );
      story.viewers.add(currentUser.uid);
    }
  }

  void _nextStory() {
    if (_currentStoryIndex < widget.group.stories.length - 1) {
      setState(() {
        _currentStoryIndex++;
      });
      _startStory();
    } else {
      widget.onNextUser();
    }
  }

  void _prevStory() {
    if (_currentStoryIndex > 0) {
      setState(() {
        _currentStoryIndex--;
      });
      _startStory();
    } else {
      widget.onPrevUser();
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _deleteStoryDialog(BuildContext context, String storyId) async {
    _progressController.stop();

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          backgroundColor: Colors.white,
          title: const Text(
            'XÓA TIN',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          content: const Text(
            'Bạn có chắc chắn muốn xóa tin này không?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'HỦY',
                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                elevation: 0,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'XÓA',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await StoryService().deleteStory(storyId);
      if (mounted) {
        setState(() {
          widget.group.stories.removeAt(_currentStoryIndex);

          if (widget.group.stories.isEmpty) {
            Navigator.pop(this.context);
          } else {
            if (_currentStoryIndex >= widget.group.stories.length) {
              _currentStoryIndex = widget.group.stories.length - 1;
            }
            _startStory();
          }
        });
      }
    } else {
      _progressController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final story = widget.group.stories[_currentStoryIndex];
    final currentUser = context.watch<UserProvider>().user;

    return GestureDetector(
      onLongPressStart: (_) {
        setState(() {
          _isHolding = true;
        });
        _progressController.stop();
      },
      onLongPressEnd: (_) {
        setState(() {
          _isHolding = false;
        });
        _progressController.forward();
      },
      onTapUp: (details) {
        final screenWidth = MediaQuery.of(context).size.width;
        if (details.globalPosition.dx < screenWidth / 3) {
          _prevStory();
        } else {
          _nextStory();
        }
      },
      child: Stack(
        children: [
          // Media display
          Center(
            child: CachedNetworkImage(
              imageUrl: story.mediaUrl,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
            ),
          ),

          // Header + Progress bar (hides on long press)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: _isHolding ? 0.0 : 1.0,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Segmented progress bars
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Row(
                      children: List.generate(
                        widget.group.stories.length,
                        (index) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: index == _currentStoryIndex
                                  ? AnimatedBuilder(
                                      animation: _progressController,
                                      builder: (_, __) => LinearProgressIndicator(
                                        value: _progressController.value,
                                        backgroundColor: Colors.white.withOpacity(0.4),
                                        valueColor: const AlwaysStoppedAnimation(
                                          Colors.white,
                                        ),
                                        minHeight: 2,
                                      ),
                                    )
                                  : LinearProgressIndicator(
                                      value: index < _currentStoryIndex ? 1.0 : 0.0,
                                      backgroundColor: Colors.white.withOpacity(0.4),
                                      valueColor: const AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                      minHeight: 2,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Header with Avatar + Name + Time + Close Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundImage: story.userPhotoUrl.isNotEmpty
                              ? CachedNetworkImageProvider(story.userPhotoUrl)
                              : null,
                          child: story.userPhotoUrl.isEmpty
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          story.username,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(1, 1),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeago.format(story.timestamp.toDate(), locale: 'vi'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(1, 1),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (currentUser?.uid == story.ownerId)
                          IconButton(
                            onPressed: () => _deleteStoryDialog(context, story.storyId),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 24,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  offset: Offset(1, 1),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 24,
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                offset: Offset(1, 1),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ],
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
}