# Neo-Brutalist Redesign for Chat Screens

This plan details the changes to be made to the remaining chat-related screens in the Instagay app to finish transitioning the entire application to the Neo-Brutalist design system.

## User Review Required

> [!IMPORTANT]
> The redesign will apply the following global design tokens:
> 1. **High contrast borders**: All inputs, selection lists, switches, and buttons will feature a solid black border (`width: 2.0` or `1.5`).
> 2. **Flat shadows**: Primary containers and interactive blocks will have flat black offset shadows (`offset: Offset(4, 4)`, `blurRadius: 0`).
> 3. **Monochromatic layout**: We will replace all remaining brand blues/purples (`Colors.blue`) with stark monochromatic blacks/grays (`Colors.black`, `Colors.grey[200]`, `Colors.white`).

## Open Questions
No open questions at this point, as we are following the style decisions already established on other screens.

## Proposed Changes

### Chat Screens Component

#### [MODIFY] [select_user_screen.dart](file:///d:/Download2/Instagay/lib/screens/chat/select_user_screen.dart)
- Replace the search bar standard decoration with a square Neo-Brutalist border (thick black borders, zero radius).
- Re-style the "Tạo nhóm mới" action tile to use a black background/icon and black label instead of blue.
- Wrap user avatars in a container with a solid black border.
- Update the list divider to use a black divider.

#### [MODIFY] [create_group_screen.dart](file:///d:/Download2/Instagay/lib/screens/chat/create_group_screen.dart)
- Replace the group name text field bottom underline and the search bar with Neo-Brutalist borders (thick black border, zero radius).
- Re-style the "Tạo" top bar button to use bold black text instead of blue.
- Change checkbox check colors to black/white with a square border shape.
- Wrap group icon and member avatars in containers with solid black borders.

#### [MODIFY] [add_members_screen.dart](file:///d:/Download2/Instagay/lib/screens/chat/add_members_screen.dart)
- Re-style the search bar with thick black borders and zero radius.
- Re-style the "Thêm" top bar button to use bold black text.
- Re-style member checklist avatars and checkboxes with black active colors and square borders.

#### [MODIFY] [chat_information.dart](file:///d:/Download2/Instagay/lib/screens/chat/chat_information.dart)
- Change the Group Creator ("Trưởng nhóm") badge from a light blue capsule to a flat, light-gray box with a black border.
- Convert the circular header avatar's soft shadow to a flat offset black shadow (`offset: Offset(3, 3)`, `blurRadius: 0`) and a solid black border.
- Update the group photo camera edit button badge to be white with a black border and icon.
- Replace blue active colors on the switch list items with black.
- Ensure avatar list items feature solid black borders.

#### [MODIFY] [fullscreen_video_player.dart](file:///d:/Download2/Instagay/lib/screens/chat/fullscreen_video_player.dart)
- Change the video progress bar `playedColor` from `Colors.blue` to `Colors.white`.

## Verification Plan

### Automated Tests
- Run `flutter analyze` to make sure there are no syntax or type errors in the modified files.

### Manual Verification
- Verify that no remaining screens in the chat area contain the old blue/purple accents or gradients.
- Confirm all elements feature solid black borders and correct flat shadows.
