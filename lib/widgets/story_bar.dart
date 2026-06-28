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
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: hasMyStories
                                  ? (isMyStoriesViewed ? Colors.grey[300]! : Colors.black)
                                  : Colors.grey[300]!,
                              width: hasMyStories
                                  ? (isMyStoriesViewed ? 1.5 : 3.0)
                                  : 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(3),
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor: Colors.grey[200],
                            backgroundImage: currentUser.photoUrl.isNotEmpty
                                ? CachedNetworkImageProvider(currentUser.photoUrl)
                                : null,
                            child: currentUser.photoUrl.isEmpty
                                ? const Icon(Icons.person, color: Colors.black)
                                : null,
                          ),
                        ),
                        if (!hasMyStories)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.black, width: 1.5),
                              ),
                              child: const Icon(
                                Icons.add,
                                color: Colors.black,
                                size: 14,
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
                        style: TextStyle(fontSize: 11),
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
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isViewed ? Colors.grey[300]! : Colors.black,
                        width: isViewed ? 1.5 : 3.0,
                      ),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.grey[200],
                      backgroundImage: story.userPhotoUrl.isNotEmpty
                          ? CachedNetworkImageProvider(story.userPhotoUrl)
                          : null,
                      child: story.userPhotoUrl.isEmpty
                          ? const Icon(Icons.person, color: Colors.black)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 64,
                    child: Text(
                      story.username,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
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
}