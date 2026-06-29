import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../services/chat_service.dart';
import '../../models/message_model.dart';
import '../../constants/colors.dart';
import '../feed/feed_screen.dart';
import '../search/search_screen.dart';
import '../upload/upload_screen.dart';
import '../chat/chat_list_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UserProvider>().loadUser();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    final screens = [
      const FeedScreen(),
      const SearchScreen(),
      const ChatListScreen(),
      ProfileScreen(userId: user?.uid ?? ''),
    ];

    return Scaffold(
      extendBody: false,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        height: 64,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.darkSlate, width: 2),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(0, Icons.home_outlined, Icons.home_rounded),
              _buildNavItem(1, Icons.search_rounded, Icons.search_rounded),
              user == null
                  ? _buildNavItem(2, Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded)
                  : StreamBuilder<List<ChatModel>>(
                      stream: ChatService().getChats(user.uid),
                      builder: (context, snapshot) {
                        final chats = snapshot.data ?? [];
                        final hasUnread = chats.any((c) => c.readBy[user.uid] != true);
                        return _buildNavItem(
                          2,
                          Icons.chat_bubble_outline_rounded,
                          Icons.chat_bubble_rounded,
                          hasBadge: hasUnread,
                        );
                      },
                    ),
              _buildNavItem(3, Icons.person_outline_rounded, Icons.person_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData inactiveIcon, IconData activeIcon, {bool hasBadge = false}) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                isActive ? activeIcon : inactiveIcon,
                color: isActive ? AppColors.coral : AppColors.darkSlate.withOpacity(0.5),
                size: isActive ? 28 : 24,
              ),
              if (hasBadge)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Container(
            height: 3,
            width: isActive ? 16 : 0,
            color: AppColors.coral,
          ),
        ],
      ),
    );
  }
}