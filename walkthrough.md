# Redesign Walkthrough - Neo-Brutalist Transformation

The entire Instagay app interface has successfully transitioned to a striking **Neo-Brutalist** aesthetic combined with a clean, flat layout. We replaced all gradients, soft shadows, rounded corners, and brand blues/purples with a high-contrast monochromatic style (black, white, and grays).

---

## 1. Global Configuration
- **Main Theme (`lib/main.dart`)**:
  - Set default backgrounds to pure white.
  - Implemented thick, solid black borders on `AppBar` and navigation indicators.
  - Set default input decorations to feature a `2px` black outline on focus/enabled states with zero border radius.
  - Reconfigured dividers to be solid black lines (`thickness: 2`).

---

## 2. Chat Screens Redesign (Latest Phase)
We transformed the remaining chat-related screens to conform to the design tokens:

### New Messages / Search Screen (`select_user_screen.dart`)
- **Neo-Brutalist Input**: Search bar redesigned with thick black borders, a white background, and a sharp rectangular shape.
- **Group Action**: The "Tạo nhóm mới" action tile now uses black accents and solid dividers instead of brand blue.
- **Avatar Borders**: Added `1.5px` solid black borders around user profile pictures.

### Create Group & Add Members (`create_group_screen.dart` & `add_members_screen.dart`)
- **AppBar Action**: Replaced blue "Tạo" / "Thêm" action buttons with bold, pure black typography.
- **Group Info Header**: Group avatar placeholder is wrapped in a black border and features a flat layout.
- **Inputs**: Upgraded all search and group name text fields to thick-bordered inputs.
- **Checkboxes**: Customized selection checkboxes to be sharp squares with a `2px` black border and black/white active colors.
- **User List**: Standardized list tiles with circular black-bordered profile pictures.

### Chat Detail & Settings Screen (`chat_information.dart`)
- **Group Avatar Header**: Converted the soft blurred shadow into a flat offset black shadow (`offset: Offset(4, 4)`, `blurRadius: 0`) and added a `2px` solid black border.
- **Camera Edit Badge**: Changed from blue to a white circle with a `1.5px` black border and black camera icon.
- **Group Creator Label**: Replaced the light blue rounded label with a flat, light-gray rectangular box and a black border.
- **Switches**: Updated the toggle switches to use pure black active colors instead of blue.
- **List Avatars**: Outlined all avatars with a solid black border.

### Fullscreen Video Player (`fullscreen_video_player.dart`)
- Changed progress indicator active tracks from blue to pure white.

---

## 3. Feed, Upload & Profile Screens (Previous Phases)
- **Chat Screen Back Button (`chat_screen.dart`)**:
  - Restored the missing navigation back button by moving the chat avatar and partner/group name to the `title` of the `AppBar`.
  - Converted the `leading` widget to a standard `IconButton` triggering `Navigator.pop(context)` for clean back navigation.
  - Kept the tap gesture on the partner details to open the Chat Info screen.

---

## 6. Chat List Screen Enhancements (`chat_list_screen.dart`)
- **Left-Aligned User Title**: Set `centerTitle: false` and changed the `AppBar` title to display the current user's username dynamically instead of 'Tin nhắn'.
- **Header Section**: Added a bold "Tin nhắn" section header directly above the conversation list.
- **Compacted Suggestions**: Reduced the avatar size (from 80 to 56) and overall height of the "Gợi ý cho bạn" list to make it look neat and compact.
- **Filtered Messaged Users**: Excluded any users with whom a chat history already exists from the suggested users list.

---

## 7. General Feed Components
- **Bottom Navigation (`home_screen.dart`)**: Flat white navigation bar with a thick top border and solid black indicator underlines.
- **Feed Post Cards (`post_card.dart`)**: Wrapped posts in bordered, offset-shadowed containers (`offset: Offset(4, 4)`, `blurRadius: 0`). Set action icons to pure black.
- **Story Rings & Bar (`story_bar.dart`)**: Changed gradient story rings to thick black/grey borders. Added an Instagram-style "Tin của bạn" (Your Story) item at the beginning of the bar. If the user has no active stories, their avatar is displayed with a Neo-Brutalist plus badge, clicking on which launches the story creation tab directly.
- **Upload Screen (`upload_screen.dart`)**: Reordered layout to place Media Preview at the top, caption in the middle, and full-width black buttons at the bottom.
- **Profile Headers & Actions (`profile_screen.dart`, etc.)**: Added solid borders around profile pictures, and converted buttons (edit profile, follow, save) into offset-shadowed Neo-Brutalist containers.
- **Auth Screens (`login_screen.dart`, etc.)**: Styled inputs and custom buttons to match the high-contrast Neo-Brutalist offset shadow guidelines.

---

## 9. Share Bottom Sheet Fixes (`share_bottom_sheet.dart`)
- **Targeted Loading Indicators**: Fixed a bug where clicking "Share" for one user displayed a loading spinner on *every* user in the list. By changing the global `_isSharing` boolean to a nullable string `_sharingUserId`, the spinner is now only rendered on the specific user tile currently being shared with.
- **Prevent Multiple Taps**: Disabled tap interaction across all tiles while a share operation is active (`_sharingUserId != null`).


---

## 8. Instagram-Style Story Grouping & Navigation (`story_model.dart`, `story_bar.dart`, `story_view_screen.dart`)
- **Grouped User Stories**: Added the `UserStoriesGroup` class to group stories by owner. Now, each user only appears once in the horizontal `StoryBar` on the home feed.
- **View Status Ring Borders**: Avatars in the `StoryBar` display a black border if the user has unviewed stories, and a grey border if all stories in their group have been viewed.
- **Horizontal PageView Transitions**: Re-implemented the `StoryViewScreen` to use a `PageView.builder`, allowing users to swipe horizontally between different user profiles.
- **Tapping and Boundary Navigation**:
  - Tapping the right side (> 1/3 screen width) of the screen advances to the next story segment of the current user. If it's their last story, it transitions to the next user's stories. If it's the last user's last story, the screen closes.
  - Tapping the left side (< 1/3 screen width) goes back to the previous story segment. If it's their first story, it transitions back to the previous user's last story.
- **Long Press to Pause & Hide UI**: Added gesture detection where holding down on the story screen pauses the playback timer and fades out the top progress bar and user details using an `AnimatedOpacity` transition. Releasing resumes playback and brings back the UI.
- **Automatic View Tracking**: Stories are now automatically marked as viewed in Firestore when they start playing in the active view.

---

## 10. Chat Image Zoom/Fullscreen Viewer (`chat_screen.dart`)
- **Interactive Viewer**: Implemented a pinch-to-zoom and pan enabled `FullscreenImageViewer` using Flutter's `InteractiveViewer` widget.
- **Tappable Messages**: Wrapped sent/received image messages in a `GestureDetector` to trigger the transition to the fullscreen view, styled with a black background and a simple close icon button.
- **Caching Integration**: Integrated `CachedNetworkImage` inside the fullscreen viewer to ensure smooth, efficient loading of images with loading/error feedback.

---

## 11. Feed Image Reloading & Stream Optimization (`feed_screen.dart`, `post_card.dart`, `main.dart`)
- **Cached Stream Subscriptions**: Stream instances for post feeds and active stories are now stored in `FeedScreen`'s state. When unrelated parent rebuilds occur (like saving a post), `StreamBuilder` reuses the same stream instances, preventing connection resets and screen reloading/scrolling issues.
- **Widget State Preservation**: Implemented `AutomaticKeepAliveClientMixin` in `PostCard` to retain the states of visible feed posts when navigating away to other screens (like the Story Viewer) or during scrolling.
- **Increased Memory Cache Limits**: Expanded Flutter's framework memory image cache to `100MB` and `100 images` inside `main.dart`. This ensures that heavy story media assets do not evict feed post images from memory, preventing any disk-reload flickering when popping back to the feed.

---

## 12. Notification Follow-Back Toggle & Stream Optimization (`activity_screen.dart`)
- **Direct Interactive Follow/Unfollow**: Fully implemented the follow button toggle inside the notification listing screen (`ActivityScreen`).
- **Visual Toggle States**:
  - **Theo dõi lại (Follow Back)**: Displayed as a premium bold black button with white text and a solid Neo-Brutalist drop shadow when you are not following the user.
  - **Đang theo dõi (Following)**: Displayed as a flat, shadowless, light-grey button with dark text and a subtle border when you are already following them back.
- **Firebase Integration**: Tapping the button directly invokes `followUser` or `unfollowUser` in `UserService`, updating the local state and Firestore database in real-time.
- **Cached Stream Subscription**: Converted `ActivityScreen` into a `StatefulWidget` and cached its notification stream instance. This prevents the screen from reloading, showing a spinner, or resetting scroll position when the current user's profile/following list updates upon clicking follow.

---

## 13. UI Clean-up: Removed Redundant Top Messaging Icon (`feed_screen.dart`)
- **Action**: Removed the duplicate `Icons.send_outlined` messaging button from the top `AppBar` actions list in the main Feed screen.
- **Rationale**: Since a primary, dedicated Messaging tab (`ChatListScreen`) already exists at index 3 in the bottom navigation bar, removing this top icon cleans up the top navigation space and avoids redundancy.

---

## 14. Unread Status Badges (Red Dots) for Notifications & Messages (`feed_screen.dart`, `home_screen.dart`, `chat_screen.dart`, `chat_service.dart`, `message_model.dart`, `notification_service.dart`, `activity_screen.dart`)
- **Unread Notification Badge & Auto-Clear**: 
  - Wrapped the top-right notification icon in `FeedScreen`'s `AppBar` in a `StreamBuilder` that listens to `NotificationService().getNotifications(user.uid)`. It displays a red dot badge at the top-right of the icon if any notification has `isRead == false`.
  - Added a `markAllAsRead` method using Firestore batch writes.
  - Automatically call `markAllAsRead` in `ActivityScreen`'s `initState` post-frame callback. Opening the notifications list instantly marks all notifications as read, clearing the home screen's red dot badge.
- **Unread Messages Tracking (`readBy`)**:
  - Added a `readBy` map property (`Map<String, bool>`) to `ChatModel` to record which participants have read the last message.
  - Reset `readBy` to only contain the sender when sending a text, media, or shared post message in both 1-on-1 and group chats.
  - Automatically call `markChatAsRead` to add the current user to the `readBy` map and mark individual messages as read when entering or viewing the `ChatScreen`.
- **Bottom Navigation Message Badge**: Wrapped the bottom navigation bar's messaging item in `HomeScreen` in a `StreamBuilder` listening to `ChatService().getChats(user.uid)`. It renders a red dot badge above the chat icon if any active conversation has `readBy[user.uid] != true`.

---

## 15. Instagram-Style Content Creation on Profile Screen (`home_screen.dart`, `profile_screen.dart`)
- **Bottom Bar Refactoring**: Removed the redundant post creation tab (`UploadScreen`) from the bottom navigation bar. Reduced bottom bar to 4 tabs: Home, Search, Messages (now index 2 with unread badge), and Profile (now index 3).
- **Profile Story Creation Button**: Wrapped the avatar on the owner's profile screen (`isMyProfile == true`) in a `Stack` and overlaid a custom black-and-white plus sign button (`Icons.add`). Tapping this button navigates to `UploadScreen(initialTab: 1)` to upload a new story.
- **Profile Post Creation Button**: Replaced the single full-width edit profile button with side-by-side, shadowed Neo-Brutalist buttons:
  - **CHỈNH SỬA PROFILE**: White background, black text/border, opens `EditProfileScreen`.
  - **THÊM BÀI VIẾT**: Black background, white text, black border, opens `UploadScreen(initialTab: 0)` to create a new post.

---

## 16. App Rebranding to "Mingle" (`main.dart`, `feed_screen.dart`, `login_screen.dart`, `register_screen.dart`, `notification_service.dart`, `AndroidManifest.xml`, `build.gradle`, `MainActivity.kt`)
- **UI & App Titles**: Replaced all visible "Instagay" and "Instagray" brand title strings with the new name **Mingle** across the main app initialization (`main.dart`), homepage header (`feed_screen.dart`), login header (`login_screen.dart`), and registration header (`register_screen.dart`).
- **Android Manifest & Config**: Changed the launcher label `android:label` to **Mingle** so that the installed app icon displays as "Mingle" on device home screens.
- **Android Gradle Rebranding**: Changed `namespace` and `applicationId` inside `android/app/build.gradle` from `com.example.instagay` to `com.example.mingle`.
- **Android Kotlin Package Structure**: Re-structured and created `MainActivity.kt` under the new `com.example.mingle` package folder layout, resolving all compilation namespace conflicts.
- **Push Notification Channel**: Updated android platform notification channel settings to use `mingle_channel_id` and name it "Mingle Notifications".

---

## 17. Video Preview Thumbnail Fix in Notifications (`activity_screen.dart`)
- **Issue**: Notification items for liked/commented posts containing video media URLs (e.g. `.mp4`) were failing to load inside `CachedNetworkImage` (which expects image formats), displaying a broken "X" icon.
- **Resolution**:
  - Implemented `_getThumbnailUrl` helper inside `ActivityScreen` that automatically detects Cloudinary video URLs and dynamically rewrites them to output a JPG thumbnail image (changing file extension to `.jpg`).
  - Added an `errorWidget` to `CachedNetworkImage` that displays a clean grey placeholder container with a video play icon (`Icons.play_arrow_rounded`) if the image fails to load.

---

## 18. Edit Post Functionality (`post_card.dart`, `post_service.dart`)
- **Service Integration**: Added `updatePostDescription` method to `PostService` that updates a post's description text in Firestore.
- **Ellipsis Menu Option**: Added a **Sửa bài viết** (Edit post) option to the post card's owner options menu (`PopupMenuButton`).
- **Neo-Brutalist Edit Dialog**: Created `_showEditPostDialog` which displays an input text field pre-filled with the current post description, utilizing monochromatic input borders and custom save/cancel actions. Submitting updates the database in real-time.

---

## 19. Story Deletion Functionality (`story_service.dart`, `story_view_screen.dart`)
- **Service Integration**: Added `deleteStory` to `StoryService` to delete a story document from Firestore.
- **Story Owner Delete Button**: Checked if the active viewer is the owner of the story. If true, displayed a white trash bin icon button (`Icons.delete_outline`) next to the close button in the story header.
- **Smart Progress and State Management**:
  - Automatically pause the story's progress bar when the confirmation dialog is opened.
  - If cancelled, resume story progress from where it paused.
  - If confirmed, delete the story from the database and remove it from the local list. If the user has no stories left in their group, automatically dismiss the story viewer and return to the main feed. If they have other active stories left, automatically advance to the next story and resume playback.

---

## 20. Post Card Default Avatar Theme Conflict Fix (`post_card.dart`)
- **Issue**: For users who had not set a profile picture, their post card header avatar was appearing as a solid black circle.
- **Cause**: The application's Material theme primary color is black. Consequently, `CircleAvatar` fell back to a default black background, rendering the black icon (`Icons.person`) invisible (black-on-black conflict).
- **Resolution**: Explicitly configured `backgroundColor: Colors.grey[200]` for `CircleAvatar` in the `PostCard` header, resolving the theme conflict and clearly rendering the default user profile icon.

---

## 21. Feed Screen Layout Polish (`feed_screen.dart`)
- **AppBar Bottom Border Removal**: Overrode the global theme's bottom border inside the main Feed Screen `AppBar` using `shape: const Border()`, removing the dark divider line directly below the app title "Mingle".
- **Story Bar Divider Removal**: Deleted the `Divider` sliver positioned between the horizontal story bar and the feed posts, creating a cleaner, more continuous, and distraction-free timeline.

---

## 22. Active Heart Icon Color Customization (`post_card.dart`)
- **Visual Enhancement**: Changed the like button heart icon (`Icons.favorite`) color behavior so that it dynamically renders as a vibrant red (`Colors.red`) when the post is liked by the current user, rather than remaining flat black. Unliked state remains default black border (`Icons.favorite_border`).

---

## 23. Chat List Screen Layout Polish (`chat_list_screen.dart`)
- **AppBar Bottom Border Removal**: Added `shape: const Border()` override inside the `ChatListScreen`'s `AppBar` to remove the horizontal black line below the user's username header at the top.
- **Divider Line Removal**: Replaced the prominent black `Divider(thickness: 2)` separator beneath the "Gợi ý cho bạn" (Suggested Users) list with a clean `SizedBox(height: 12)` spacing widget, giving the chat listing layout a lighter and less segmented design.
