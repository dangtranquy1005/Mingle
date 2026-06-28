# Refactor Story Viewer to Instagram-Style Grouped View

This implementation plan details changes to refactor the story viewing screen to behave like Instagram: grouping stories by user, using a `PageView` to swipe between user profiles, and allowing tapping on the left/right of the screen to transition between stories and users.

## User Review Required

> [!IMPORTANT]
> - **Grouping Behavior**: Stories will be grouped by user. The home feed `StoryBar` will now show each user exactly once.
> - **Story Indicators**: The border of a user's avatar in the `StoryBar` will show as black if there are unviewed stories in their group, and grey if all stories in their group have been viewed.
> - **Instagram Navigation**:
>   - Tapping the right side of the story screen advances to the next story segment of the current user. If it is their last story, it transitions to the next user in the list.
>   - Tapping the left side goes back to the previous story segment of the current user. If it is their first story, it transitions to the previous user.
>   - Swiping horizontally manually moves between different users.

## Proposed Changes

### Story Model

#### [MODIFY] [story_model.dart](file:///d:/Download2/Instagay/lib/models/story_model.dart)
- Add a `UserStoriesGroup` class to hold grouped stories for a user:
  ```dart
  class UserStoriesGroup {
    final String ownerId;
    final String username;
    final String userPhotoUrl;
    final List<StoryModel> stories;

    UserStoriesGroup({
      required this.ownerId,
      required this.username,
      required this.userPhotoUrl,
      required this.stories,
    });
  }
  ```

---

### Story Bar Widget

#### [MODIFY] [story_bar.dart](file:///d:/Download2/Instagay/lib/widgets/story_bar.dart)
- Change how stories are prepared and displayed.
- Group the raw list of `StoryModel` into lists of `UserStoriesGroup`.
- Ensure each user is only shown once in the horizontal `StoryBar`.
- Calculate if the user group has been fully viewed by checking if all stories in that group contain the current user's UID in their `viewers` list.
- When tapping a user's avatar, pass the list of all `UserStoriesGroup` and the `initialUserIndex` to `StoryViewScreen`.

---

### Story View Screen

#### [MODIFY] [story_view_screen.dart](file:///d:/Download2/Instagay/lib/screens/feed/story_view_screen.dart)
- Re-architect `StoryViewScreen` to take `final List<UserStoriesGroup> userGroups;` and `final int initialUserIndex;`.
- Implement a `PageView.builder` that takes a `PageController` initialized to `initialUserIndex`.
- Track the active story index for each page inside `StoryViewScreen`.
- Create a stateful `SingleUserStoryView` for each page which handles the animation progress bar for that user's story count.
- Update viewers list in Firebase Firestore as each story plays, marking it as viewed automatically.
- Detect gestures:
  - Long press to pause the progress and image display.
  - Left tap (< 1/3 screen width) to go back or transition to the previous user.
  - Right tap (> 1/3 screen width) to go forward or transition to the next user.

---

## Verification Plan

### Automated Tests
- Run `flutter analyze` to ensure there are no compilation or syntax errors.

### Manual Verification
- View own stories and verify they load and transition properly.
- View other users' stories. Verify that tapping on the right advances to the next story segment of the current user.
- Verify that if you reach the last story segment of a user, tapping right transitions to the next user.
- Verify that manual horizontal swiping changes the active user correctly.
- Verify that viewed stories are highlighted with a grey ring in the feed, while unviewed stories have a black ring.
