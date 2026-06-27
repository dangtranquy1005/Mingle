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
- **Bottom Navigation (`home_screen.dart`)**: Flat white navigation bar with a thick top border and solid black indicator underlines.
- **Feed Post Cards (`post_card.dart`)**: Wrapped posts in bordered, offset-shadowed containers (`offset: Offset(4, 4)`, `blurRadius: 0`). Set action icons to pure black.
- **Story Rings & Bar (`story_bar.dart`)**: Changed gradient story rings to thick black/grey borders. Added an Instagram-style "Tin của bạn" (Your Story) item at the beginning of the bar. If the user has no active stories, their avatar is displayed with a Neo-Brutalist plus badge, clicking on which launches the story creation tab directly.
- **Upload Screen (`upload_screen.dart`)**: Reordered layout to place Media Preview at the top, caption in the middle, and full-width black buttons at the bottom.
- **Profile Headers & Actions (`profile_screen.dart`, etc.)**: Added solid borders around profile pictures, and converted buttons (edit profile, follow, save) into offset-shadowed Neo-Brutalist containers.
- **Auth Screens (`login_screen.dart`, etc.)**: Styled inputs and custom buttons to match the high-contrast Neo-Brutalist offset shadow guidelines.
