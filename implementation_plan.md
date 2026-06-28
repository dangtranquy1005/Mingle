# Polish Interface to Match Instagram Style

This plan outlines details to refine the user interface to match the official Instagram layout and style as closely as possible, using our custom color palette.

## User Review Required

> [!IMPORTANT]
> - We will add **`google_fonts`** to `pubspec.yaml` to load the brush-script **Grand Hotel** font for the logo.
> - We will replace the generic profile icon in the bottom tab bar with the logged-in user's actual **profile avatar** (small CircleAvatar with active/inactive border highlights), matching Instagram's signature navigation detail.

## Proposed Changes

### Dependencies

#### [MODIFY] [pubspec.yaml](file:///d:/Download2/Instagay/pubspec.yaml)
- Add `google_fonts: ^6.2.0` to dependencies.

### Branding & Logo

#### [MODIFY] [feed_screen.dart](file:///d:/Download2/Instagay/lib/screens/feed/feed_screen.dart)
- Update "Mingle" title style to use `GoogleFonts.grandHotel(fontSize: 32, fontWeight: FontWeight.w500)` instead of italic Georgia.

#### [MODIFY] [login_screen.dart](file:///d:/Download2/Instagay/lib/screens/auth/login_screen.dart)
- Update "Mingle" logo text to use `GoogleFonts.grandHotel(fontSize: 54, fontWeight: FontWeight.w500)`.

#### [MODIFY] [register_screen.dart](file:///d:/Download2/Instagay/lib/screens/auth/register_screen.dart)
- Update "Mingle" logo text to use `GoogleFonts.grandHotel(fontSize: 54, fontWeight: FontWeight.w500)`.

### Bottom Navigation Bar

#### [MODIFY] [home_screen.dart](file:///d:/Download2/Instagay/lib/screens/home/home_screen.dart)
- Read the current user's profile image from `UserProvider`.
- Replace the profile item (`index == 4`) in `_buildNavItem` with a tiny `CircleAvatar` (radius: 12):
  - When active: Surrounded by a thin brand pink `#F5236E` border.
  - When inactive: Surrounded by a thin gray `#EFEFEF` border.
  - If no profile image: Fallback to person icon.

## Verification Plan

### Automated Tests
- Run `flutter analyze` to check for compilation or import issues.

### Manual Verification
- Check login, register, and main feed screens to confirm the handwriting logo loads correctly.
- Check the bottom tab bar to ensure the profile icon displays the user's avatar.
