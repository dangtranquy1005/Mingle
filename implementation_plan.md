# Implementation Plan - Vibrant Color Palette for Mingle

This plan updates the application theme and visual components to adopt a newly requested color palette, enhancing the existing Neo-Brutalism style with cohesive accent and background colors.

## Color Palette Configuration
- **Living Coral (#FF6F61):** Active elements, like buttons, liked state, primary theme.
- **Turquoise (#4ECDC4):** Secondary elements, unread notifications, active story rings.
- **Sun Yellow (#FFC312):** Add-story button, special accents.
- **Dark Slate (#2C3A47):** Main high-contrast outlines/borders, offset shadows, primary typography.
- **Light Gray (#F5F6FA):** Page background (`scaffoldBackgroundColor`), input backgrounds.

---

## Proposed Changes

### [New Config Component]

#### [NEW] [colors.dart](file:///d:/Download2/Mingle/lib/constants/colors.dart)
Create a helper file declaring static constants for the new color palette.
```dart
import 'package:flutter/material.dart';

class AppColors {
  static const Color coral = Color(0xFFFF6F61);
  static const Color turquoise = Color(0xFF4ECDC4);
  static const Color yellow = Color(0xFFFFC312);
  static const Color darkSlate = Color(0xFF2C3A47);
  static const Color lightGray = Color(0xFFF5F6FA);
}
```

---

### [Application Theme]

#### [MODIFY] [main.dart](file:///d:/Download2/Mingle/lib/main.dart)
Update `ThemeData` to apply the palette:
- Configure `colorScheme` with `primary: AppColors.coral`, `secondary: AppColors.turquoise`, `tertiary: AppColors.yellow`, and `onSurface: AppColors.darkSlate`.
- Set `scaffoldBackgroundColor` to `AppColors.lightGray`.
- Update `appBarTheme` with background `Colors.white`, foreground `AppColors.darkSlate`, and a bottom border of `AppColors.darkSlate`.
- Update `tabBarTheme` and `dividerTheme` with `AppColors.darkSlate` and `AppColors.coral`.

---

### [Navigation & Main Layout]

#### [MODIFY] [home_screen.dart](file:///d:/Download2/Mingle/lib/screens/home/home_screen.dart)
- Replace borders and active line indicators with `AppColors.darkSlate` and `AppColors.coral`.
- Update active icon color to `AppColors.coral`.
- Update inactive icon color to `AppColors.darkSlate.withOpacity(0.5)`.

---

### [Login & Register Screens]

#### [MODIFY] [login_screen.dart](file:///d:/Download2/Mingle/lib/screens/auth/login_screen.dart)
- Change background color to `AppColors.lightGray`.
- Update text fields to have a border color of `AppColors.darkSlate`.
- Update the login button: use `AppColors.turquoise` (or `AppColors.coral`) as its color, with white text, `AppColors.darkSlate` border, and `AppColors.darkSlate` offset shadow.

#### [MODIFY] [register_screen.dart](file:///d:/Download2/Mingle/lib/screens/auth/register_screen.dart)
- Match `LoginScreen` style changes: use `AppColors.lightGray` background, `AppColors.darkSlate` borders/shadows, and `AppColors.coral` for the main action button.

---

### [Feeds and Custom Widgets]

#### [MODIFY] [post_card.dart](file:///d:/Download2/Mingle/lib/widgets/post_card.dart)
- Replace hardcoded `Colors.black` borders and offset shadows with `AppColors.darkSlate`.
- Make the like heart icon use `AppColors.coral`.
- Make the bookmark button use `AppColors.darkSlate`.

#### [MODIFY] [story_bar.dart](file:///d:/Download2/Mingle/lib/widgets/story_bar.dart)
- Update the active story border: replace the solid black border with a beautiful gradient border using `AppColors.coral`, `AppColors.yellow`, and `AppColors.turquoise`.
- Update the add story `+` badge color to use `AppColors.yellow` with an `AppColors.darkSlate` icon and outline.

---

## Verification Plan

### Manual Verification
- Launch the application and review the Login and Register screens.
- Check the Feed and Home screens to inspect the top app bar, bottom navigation bar, and active indicators.
- View the Story Bar at the top of the feed to verify the gradient borders and the Yellow `+` button.
- Inspect the Post cards to confirm the dark slate borders, shadows, and coral-red like states.
