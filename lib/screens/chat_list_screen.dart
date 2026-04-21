import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'chat_screen.dart';
import 'complaint_screen.dart';

class ChatListScreen extends StatefulWidget {
  final String currentUserId;

  const ChatListScreen({super.key, required this.currentUserId});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {

  final TextEditingController searchController = TextEditingController();
  String searchText = "";

  void showComplaintTypeDialog() {

    showDialog(
      context: context,
      builder: (context) {

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text("Select Complaint Type"),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              // 📡 COVERAGE
              ListTile(
                leading: const Icon(Icons.network_check, color: Colors.blue),
                title: const Text("Coverage Complaint"),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ComplaintScreen(
                        complaintType: "coverage",
                      ),
                    ),
                  );
                },
              ),

              // 📶 DATA
              ListTile(
                leading: const Icon(Icons.data_usage, color: Colors.green),
                title: const Text("Data Complaint"),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ComplaintScreen(
                        complaintType: "data",
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
  void showDataTypeDialog() {

    showDialog(
      context: context,
      builder: (context) {

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text("Select Data Issue"),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              // 🚫 NO HITS
              ListTile(
                leading: const Icon(Icons.signal_wifi_off, color: Colors.red),
                title: const Text("No Data Connectivity"),
                subtitle: const Text("No hits in event summary"),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ComplaintScreen(
                        complaintType: "data_no_hits",
                      ),
                    ),
                  );
                },
              ),

              // 🐢 SLOW DATA
              ListTile(
                leading: const Icon(Icons.speed, color: Colors.orange),
                title: const Text("Data Slow Issue"),
                onTap: () {
                  Navigator.pop(context);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ComplaintScreen(
                        complaintType: "data_slow",
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> startChat(String otherUserId, String name) async {

    final ids = [widget.currentUserId, otherUserId]..sort();
    final chatId = ids.join("_");

    final doc = FirebaseFirestore.instance.collection("conversations").doc(chatId);
    final snap = await doc.get();

    if (!snap.exists) {
      await doc.set({
        "name": name,
        "members": ids,
        "last_message": "",
        "last_message_time": FieldValue.serverTimestamp(),
        "unread_count": 0,
        "typing": false,
        "online": false,
        "pinned": false,
      });
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          chatId: chatId,
          currentUserId: widget.currentUserId,
        ),
      ),
    );
  }

  void createGroup() async {

    TextEditingController groupController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text("Create Group"),
          content: TextField(
            controller: groupController,
            decoration: InputDecoration(
              hintText: "Group Name",
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          actions: [

            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),

            ElevatedButton(
              onPressed: () async {

                final groupName = groupController.text.trim();
                if (groupName.isEmpty) return;

                final doc = FirebaseFirestore.instance.collection("conversations").doc();

                await doc.set({
                  "name": groupName,
                  "members": [widget.currentUserId],
                  "last_message": "",
                  "last_message_time": FieldValue.serverTimestamp(),
                  "is_group": true
                });

                Navigator.pop(context);

              },
              child: const Text("Create"),
            ),
          ],
        );
      },
    );
  }

  Widget buildChatTile(DocumentSnapshot chat) {

    final data = chat.data() as Map<String, dynamic>? ?? {};

    bool isPinned = data['pinned'] ?? false;
    int unread = data['unread_count'] ?? 0;
    bool isOnline = data['online'] ?? false;
    bool isTyping = data['typing'] ?? false;

    String lastMessage = data['last_message']?.toString() ?? "No messages yet";
    String name = data['name']?.toString() ?? "Chat";
    Timestamp? time = data['last_message_time'];

    return Dismissible(

      key: Key(chat.id),

      onDismissed: (direction) async {

        if (direction == DismissDirection.startToEnd) {
          await FirebaseFirestore.instance
              .collection("conversations")
              .doc(chat.id)
              .update({"pinned": !isPinned});
        } else {
          await FirebaseFirestore.instance
              .collection("conversations")
              .doc(chat.id)
              .delete();
        }
      },

      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        color: Colors.orange,
        child: const Icon(Icons.push_pin, color: Colors.white),
      ),

      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),

      child: AnimatedContainer(

        duration: const Duration(milliseconds: 200),

        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.04),
              blurRadius: 8,
              offset: const Offset(0,4),
            )
          ],
        ),

        child: ListTile(

          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),

          leading: Stack(
            children: [

              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.blue.shade100,
                child: const Icon(Icons.person, color: Colors.blue),
              ),

              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isOnline ? Colors.green : Colors.grey,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              )
            ],
          ),

          title: Row(
            children: [

              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontWeight: unread > 0 ? FontWeight.bold : FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),

              if(isPinned)
                const Icon(Icons.push_pin, size: 16, color: Colors.orange)

            ],
          ),

          subtitle: Row(
            children: [

              Expanded(
                child: isTyping
                    ? Row(
                  children: const [
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 6),
                    Text("Typing...")
                  ],
                )
                    : Text(
                  lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                  ),
                ),
              ),

              if(unread > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal:6, vertical:2),
                  margin: const EdgeInsets.only(left:6),
                  decoration: BoxDecoration(
                    color: const Color(0xff25D366),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unread.toString(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold
                    ),
                  ),
                )
            ],
          ),

          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              if (time != null)
                Text(
                  DateFormat('hh:mm a').format(time.toDate()),
                  style: const TextStyle(fontSize: 12),
                ),

              const SizedBox(height:4),

              Icon(
                Icons.done_all,
                size:16,
                color: unread > 0 ? Colors.grey : Colors.blue,
              )
            ],
          ),

          onTap: () {

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  chatId: chat.id,
                  currentUserId: widget.currentUserId,
                ),
              ),
            );

          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: Colors.grey.shade100,

      appBar: AppBar(
        elevation: 0,
        title: const Text("Chats"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xff3A7BD5),
                Color(0xff00d2ff)
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add),
            onPressed: createGroup,
          ),
        ],
      ),

      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [

          FloatingActionButton.extended(
            heroTag: "complaint",
            backgroundColor: Colors.red,
            icon: const Icon(Icons.support_agent),
            label: const Text("Complaint Tool"),
            onPressed: () {
              showComplaintTypeDialog();
            },
          ),

          const SizedBox(height: 10),

          FloatingActionButton.extended(
            heroTag: "chat",
            backgroundColor: const Color(0xff3A7BD5),
            icon: const Icon(Icons.person_add),
            label: const Text("New Chat"),
            onPressed: () {
              showSearch(
                context: context,
                delegate: UserSearch(widget.currentUserId, startChat),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [

          // 🔍 SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchController,
              onChanged: (val) {
                setState(() => searchText = val.toLowerCase());
              },
              decoration: InputDecoration(
                hintText: "Search chats...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(

              stream: FirebaseFirestore.instance
                  .collection('conversations')
                  .where('members', arrayContains: widget.currentUserId)
                  .orderBy('last_message_time', descending: true)
                  .snapshots(),

              builder: (context, snapshot) {

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var chats = snapshot.data!.docs;

                // 🔍 FILTER
                chats = chats.where((chat) {
                  final data = chat.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? "").toLowerCase();
                  return name.contains(searchText);
                }).toList();

                // 📌 PIN SORT
                chats.sort((a, b) {
                  final aPinned = (a['pinned'] ?? false) ? 1 : 0;
                  final bPinned = (b['pinned'] ?? false) ? 1 : 0;
                  return bPinned.compareTo(aPinned);
                });

                if (chats.isEmpty) {
                  return const Center(child: Text("No chats found"));
                }

                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: chats.length,
                    itemBuilder: (context, index) {
                      return buildChatTile(chats[index]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}







class UserSearch extends SearchDelegate {

  final String currentUserId;
  final Function startChat;

  UserSearch(this.currentUserId, this.startChat);

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = "",
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return buildUsers();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return buildUsers();
  }

  Widget buildUsers() {

    return StreamBuilder<QuerySnapshot>(

      stream: FirebaseFirestore.instance.collection("users").snapshots(),

      builder: (context, snapshot) {

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data!.docs.where((u) {

          final name = (u['name'] ?? "").toString().toLowerCase();
          final id = (u['employee_id'] ?? "").toString().toLowerCase();

          return name.contains(query.toLowerCase()) ||
              id.contains(query.toLowerCase());

        }).toList();

        if (users.isEmpty) {
          return Center(
            child: Text(
              "No users found",
              style: TextStyle(color: Colors.grey.shade600),
            ),
          );
        }

        return ListView.builder(

          physics: const BouncingScrollPhysics(),
          itemCount: users.length,

          itemBuilder: (context, index) {

            final user = users[index];

            final uid = user['employee_id'];
            final name = user['name'];

            if (uid == currentUserId) return const SizedBox();

            return Container(

              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.05),
                    blurRadius: 6,
                    offset: const Offset(0,3),
                  )
                ],
              ),

              child: ListTile(

                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.blue.shade100,
                  child: const Icon(Icons.person, color: Colors.blue),
                ),

                title: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                subtitle: Text(
                  "ID: $uid",
                  style: TextStyle(color: Colors.grey.shade600),
                ),

                trailing: const Icon(Icons.chat, color: Colors.blue),

                onTap: () {
                  startChat(uid, name);
                  close(context, null);
                },
              ),
            );
          },
        );
      },
    );
  }



}
