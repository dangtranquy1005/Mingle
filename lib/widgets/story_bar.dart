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

    // Sort own stories ascending by time
    myStories.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // Group other users' stories by ownerId
    final Map<String, UserStoriesGroup> otherGroupsMap = {};
    for (var story in otherStories) {
      if (!otherGroupsMap.containsKey(story.ownerId)) {
        otherGroupsMap[story.ownerId] = UserStoriesGroup(
          ownerId: story.ownerId,
          username: story.username,
          userPhotoUrl: story.userPhotoUrl,
          stories: [],
        );
      }
      otherGroupsMap[story.ownerId]!.stories.add(story);
    }
    final otherGroups = otherGroupsMap.values.toList();
    for (var group in otherGroups) {
      group.stories.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    }

    // Combine them into a list of all user stories groups
    final List<UserStoriesGroup> allGroups = [];
    if (myStories.isNotEmpty) {
      allGroups.add(UserStoriesGroup(
        ownerId: currentUser.uid,
        username: 'Tin của bạn',
        userPhotoUrl: currentUser.photoUrl,
        stories: myStories,
      ));
    }
    allGroups.addAll(otherGroups);

    // The first item is always the current user's story or "add story" action
    final itemCount = 1 + otherGroups.length;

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
                        userGroups: allGroups,
                        initialUserIndex: 0,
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
          final groupIndex = index - 1;
          final group = otherGroups[groupIndex];
          final isViewed = group.stories.every((story) => story.viewers.contains(currentUser.uid));

          return GestureDetector(
            onTap: () {
              final initialUserIndex = allGroups.indexOf(group);
              // Open story view screen starting at initialUserIndex
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StoryViewScreen(
                    userGroups: allGroups,
                    initialUserIndex: initialUserIndex,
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
                      backgroundImage: group.userPhotoUrl.isNotEmpty
                          ? CachedNetworkImageProvider(group.userPhotoUrl)
                          : null,
                      child: group.userPhotoUrl.isEmpty
                          ? const Icon(Icons.person, color: Colors.black)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 64,
                    child: Text(
                      group.username,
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