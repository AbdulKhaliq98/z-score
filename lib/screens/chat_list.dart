import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'chat_screen.dart';

class ChatList extends StatelessWidget {
  final String currentUserId;
  const ChatList({required this.currentUserId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .where('members', arrayContains: currentUserId)
          .orderBy('last_message_time', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return CircularProgressIndicator();
        final chats = snapshot.data!.docs;
        return ListView.builder(
          itemCount: chats.length,
          itemBuilder: (context, index) {
            final chat = chats[index];
            return ListTile(
              title: Text(chat['name']),
              subtitle: Text(chat['last_message'] ?? ""),
              trailing: Text(chat['last_message_time'] != null
                  ? chat['last_message_time'].toDate().toString()
                  : ""),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ChatScreen(
                            chatId: chat.id,
                            currentUserId: currentUserId)));
              },
            );
          },
        );
      },
    );
  }
}