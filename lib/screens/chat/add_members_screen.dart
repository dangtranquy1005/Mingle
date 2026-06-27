import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../services/user_service.dart';
import '../../services/chat_service.dart';

class AddMembersScreen extends StatefulWidget {
  final String chatId;
  final List<String> existingParticipantIds;

  const AddMembersScreen({
    super.key,
    required this.chatId,
    required this.existingParticipantIds,
  });

  @override
  State<AddMembersScreen> createState() => _AddMembersScreenState();
}

class _AddMembersScreenState extends State<AddMembersScreen> {
  final _searchController = TextEditingController();
  List<UserModel> _allUsers = [];
  List<UserModel> _filteredUsers = [];
  final Set<String> _selectedUserIds = {};
  final Map<String, String> _selectedUserNames = {};
  bool _isLoading = true;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final currentUser = context.read<UserProvider>().user;
    if (currentUser == null) return;

    final uids = <String>{
      ...currentUser.followers.cast<String>(),
      ...currentUser.following.cast<String>(),
    }.toList();

    // Filter out users who are already in the group
    final filteredUids = uids
        .where((uid) => !widget.existingParticipantIds.contains(uid))
        .toList();

    if (filteredUids.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    final users = await UserService().getUsersByUids(filteredUids);

    if (mounted) {
      setState(() {
        _allUsers = users;
        _filteredUsers = users;
        _isLoading = false;
      });
    }
  }

  void _filterUsers(String query) {
    setState(() {
      _filteredUsers = _allUsers
          .where((user) =>
              user.username.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _addMembers() async {
    final currentUser = context.read<UserProvider>().user;
    if (currentUser == null) return;

    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 người để thêm')),
      );
      return;
    }

    setState(() => _isAdding = true);

    try {
      final newParticipantIds = _selectedUserIds.toList();
      final newParticipantNames = _selectedUserIds
          .map((id) => _selectedUserNames[id] ?? 'Thành viên')
          .toList();

      await ChatService().addParticipantsToGroupChat(
        chatId: widget.chatId,
        newParticipantIds: newParticipantIds,
        senderName: currentUser.username,
        newParticipantNames: newParticipantNames,
      );

      if (mounted) {
        Navigator.pop(context, true); // Pop back with a success flag
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAdding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi thêm thành viên: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Thêm thành viên', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          if (_isAdding)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _addMembers,
              child: const Text(
                'Thêm',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search Members Input
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _filterUsers,
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm bạn bè...',
                      prefixIcon: const Icon(Icons.search, color: Colors.black),
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colors.black, width: 2),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: Colors.black, width: 3),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const Divider(height: 2, thickness: 2, color: Colors.black),
                // Members List
                Expanded(
                  child: _filteredUsers.isEmpty
                      ? Center(
                          child: Text(
                            _allUsers.isEmpty
                                ? 'Tất cả bạn bè của bạn đã có mặt trong nhóm'
                                : 'Không tìm thấy người dùng nào',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filteredUsers.length,
                          itemBuilder: (context, index) {
                            final user = _filteredUsers[index];
                            final isSelected = _selectedUserIds.contains(user.uid);
                            return CheckboxListTile(
                              value: isSelected,
                              onChanged: (bool? val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedUserIds.add(user.uid);
                                    _selectedUserNames[user.uid] = user.username;
                                  } else {
                                    _selectedUserIds.remove(user.uid);
                                    _selectedUserNames.remove(user.uid);
                                  }
                                });
                              },
                              title: Text(
                                user.username,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              secondary: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.black, width: 1.5),
                                ),
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundImage: user.photoUrl.isNotEmpty
                                      ? NetworkImage(user.photoUrl)
                                      : null,
                                  child: user.photoUrl.isEmpty
                                      ? const Icon(Icons.person, size: 20)
                                      : null,
                                ),
                              ),
                              activeColor: Colors.black,
                              checkboxShape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.zero,
                              ),
                              side: const BorderSide(color: Colors.black, width: 2),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
