# Task Checklist - Instagram-Style Story Grouping & Navigation

- [x] Add `UserStoriesGroup` class to `lib/models/story_model.dart`
- [x] Refactor `lib/widgets/story_bar.dart` to group stories and pass grouped data
- [x] Refactor `lib/screens/feed/story_view_screen.dart` with horizontal PageView and tapping navigation

# Task Checklist - Unread Badges for Notifications & Messages

- [x] Implement unread notification badge (red dot) in `FeedScreen`'s top AppBar
- [x] Implement `readBy` field in `ChatModel` & database update logic in `ChatService`
- [x] Implement marking messages & chats as read upon viewing `ChatScreen`
- [x] Implement unread message badge (red dot) in `HomeScreen`'s bottom navigation bar
- [x] Auto-clear notification red dot badge when entering `ActivityScreen`

# Task Checklist - Instagram-Style Content Creation on Profile

- [x] Remove the central Add Post tab (`UploadScreen`) from the bottom navigation bar in `HomeScreen`
- [x] Adjust active screen tab indexes in bottom bar items
- [x] Overlay a plus sign button (`Icons.add`) on the current user's profile avatar to upload stories
- [x] Replace "Edit Profile" button with side-by-side "Edit Profile" and "Add Post" buttons

# Task Checklist - Rebrand App to Mingle

- [x] Change title in `MaterialApp` inside `main.dart`
- [x] Change app name in `FeedScreen` title and welcome message
- [x] Change app name in login and registration screens
- [x] Change notification channel ID and name inside `NotificationService`
- [x] Change android:label to "Mingle" in `AndroidManifest.xml`
- [x] Change Android application package namespace to `com.example.mingle` in `build.gradle` and update MainActivity.kt folder path

# Task Checklist - Video Preview Fix in Notifications

- [x] Create `_getThumbnailUrl` to dynamically rewrite Cloudinary video URLs to `.jpg` format
- [x] Integrate `errorWidget` with `Icons.play_arrow_rounded` as a fallback video placeholder

# Task Checklist - Edit Post Functionality

- [x] Create `updatePostDescription` method in `PostService`
- [x] Add "Sửa bài viết" to `PopupMenuButton` in `PostCard`
- [x] Build `_showEditPostDialog` in `PostCard` to input new description text

# Task Checklist - Delete Story Functionality

- [x] Create `deleteStory` method in `StoryService`
- [x] Add "delete" icon button to `SingleUserStoryView` header when owner of story
- [x] Implement `_deleteStoryDialog` inside `SingleUserStoryView` to pause progress bar, delete story, update local state, or close viewer

# Task Checklist - Post Card Default Avatar Theme Conflict Fix

- [x] Configure explicit `backgroundColor: Colors.grey[200]` for `CircleAvatar` in `PostCard` header to resolve theme conflict

# Task Checklist - Feed Screen Layout Polish

- [x] Remove bottom border line under the Mingle App Bar title in `FeedScreen`
- [x] Remove the divider line between the stories bar and post cards in `FeedScreen`

# Task Checklist - Active Heart Icon Color Customization

- [x] Configure heart icon button in `PostCard` to dynamically render `Colors.red` when liked

# Task Checklist - Chat List Screen Layout Polish

- [x] Remove bottom border line under the App Bar title in `ChatListScreen`
- [x] Remove the divider line beneath the suggested users section in `ChatListScreen`
