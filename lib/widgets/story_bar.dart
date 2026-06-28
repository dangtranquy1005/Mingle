import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import '../models/story_model.dart';
import '../providers/user_provider.dart';
import '../services/story_service.dart';
import '../screens/feed/story_view_screen.dart';
import '../screens/upload/upload_screen.dart';

class StoryBar extends StatelessWidget {
  final List<StoryModel> stories;

  const StoryBar({super.key, required this.stories});

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<UserProvider>().user;
    if (currentUser == null) return const SizedBox.shrink();

    // Filter stories belonging to the current user and other users
    final myStories = stories.where((s) => s.ownerId == currentUser.uid).toList();
    final otherStories = stories.where((s) => s.ownerId != currentUser.uid).toList();

    // The first item is always the current user's story or "add story" action
    final itemCount = 1 + otherStories.length;

    return SizedBox(
      height: 112,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index == 0) {
            final hasMyStories = myStories.isNotEmpty;
            final isMyStoriesViewed = hasMyStories &&
                myStories.every((story) => story.viewers.contains(currentUser.uid));

            return GestureDetector(
              onTap: () {
                if (hasMyStories) {
                  // View own story
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoryViewScreen(
                        stories: [...myStories, ...otherStories],
                        initialIndex: 0,
                      ),
                    ),
                  );
                } else {
                  // Push UploadScreen with initialTab 1 (Story)
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const UploadScreen(initialTab: 1),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        _buildStoryAvatar(
                          hasStories: hasMyStories,
                          isViewed: isMyStoriesViewed,
                          photoUrl: currentUser.photoUrl,
                        ),
                        if (!hasMyStories)
                          Positioned(
                            bottom: 1,
                            right: 1,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF5236E),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 13,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const SizedBox(
                      width: 64,
                      child: Text(
                        'Tin của bạn',
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          // Render other users' stories
          final storyIndex = index - 1;
          final story = otherStories[storyIndex];
          final isViewed = story.viewers.contains(currentUser.uid);

          return GestureDetector(
            onTap: () {
              // Mark as viewed
              StoryService().markStoryViewed(
                storyId: story.storyId,
                viewerId: currentUser.uid,
              );
              // Open story view screen starting at storyIndex
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StoryViewScreen(
                    stories: otherStories,
                    initialIndex: storyIndex,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                children: [
                  _buildStoryAvatar(
                    hasStories: true,
                    isViewed: isViewed,
                    photoUrl: story.userPhotoUrl,
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 64,
                    child: Text(
                      story.username,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStoryAvatar({
    required bool hasStories,
    required bool isViewed,
    required String photoUrl,
  }) {
    if (!hasStories) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFEFEFEF), width: 1.5),
        ),
        padding: const EdgeInsets.all(3),
        child: CircleAvatar(
          radius: 28,
          backgroundColor: const Color(0xFFF7F7F7),
          backgroundImage: photoUrl.isNotEmpty ? CachedNetworkImageProvider(photoUrl) : null,
          child: photoUrl.isEmpty ? const Icon(Icons.person, color: Colors.black54) : null,
        ),
      );
    }

    if (isViewed) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFEFEFEF), width: 1.5),
        ),
        padding: const EdgeInsets.all(3),
        child: CircleAvatar(
          radius: 28,
          backgroundColor: const Color(0xFFF7F7F7),
          backgroundImage: photoUrl.isNotEmpty ? CachedNetworkImageProvider(photoUrl) : null,
          child: photoUrl.isEmpty ? const Icon(Icons.person, color: Colors.black54) : null,
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFFF5236E),
            Color(0xFFFF5B8C),
          ],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
      ),
      padding: const EdgeInsets.all(2.5),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        padding: const EdgeInsets.all(2.5),
        child: CircleAvatar(
          radius: 28,
          backgroundColor: const Color(0xFFF7F7F7),
          backgroundImage: photoUrl.isNotEmpty ? CachedNetworkImageProvider(photoUrl) : null,
          child: photoUrl.isEmpty ? const Icon(Icons.person, color: Colors.black54) : null,
        ),
      ),
    );
  }
}