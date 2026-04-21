import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String currentUserId;

  const ChatScreen({required this.chatId, required this.currentUserId, super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {

  final TextEditingController _controller = TextEditingController();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  bool isTyping = false;

  void sendMessage(String text) async {

    if (text.trim().isEmpty) return;

    final msg = {
      'sender_id': widget.currentUserId,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'text',
    };

    await firestore
        .collection('conversations')
        .doc(widget.chatId)
        .collection('messages')
        .add(msg);

    await firestore.collection('conversations').doc(widget.chatId).update({
      'last_message': text,
      'last_message_time': FieldValue.serverTimestamp(),
      'last_sender': widget.currentUserId,
    });

    _controller.clear();
  }

  Widget buildMessage(Map<String, dynamic> msg) {

    bool isMe = msg['sender_id'] == widget.currentUserId;

    Timestamp? ts = msg['timestamp'];
    DateTime? time = ts?.toDate();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [

          Container(
            constraints: const BoxConstraints(maxWidth: 280),

            padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10
            ),

            decoration: BoxDecoration(

              color: isMe
                  ? const Color(0xffDCF8C6)
                  : Colors.white,

              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft:
                isMe ? const Radius.circular(18) : const Radius.circular(4),
                bottomRight:
                isMe ? const Radius.circular(4) : const Radius.circular(18),
              ),

              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(.05),
                  blurRadius: 4,
                )
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [

                Text(
                  msg['text']?.toString() ?? "",
                  style: const TextStyle(
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height:4),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    if(time != null)
                      Text(
                        "${time.hour}:${time.minute.toString().padLeft(2,'0')}",
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),

                    const SizedBox(width:4),

                    if(isMe)
                      const Icon(
                        Icons.done_all,
                        size: 16,
                        color: Colors.blue,
                      )

                  ],
                )

              ],
            ),
          )
        ],
      ),
    );
  }

  Widget buildHeader() {

    String otherUser = widget.chatId
        .split("_")
        .firstWhere((id) => id != widget.currentUserId);

    return FutureBuilder<DocumentSnapshot>(

      future: firestore
          .collection('users')
          .doc(otherUser)
          .get(),

      builder: (context, snapshot) {

        if (!snapshot.hasData) return const SizedBox();

        final user = snapshot.data!;

        final data = user.data() as Map<String, dynamic>? ?? {};

        bool isOnline = data['online'] ?? false;
        String lastSeen = data['last_seen']?.toString() ?? "Offline";
        String name = data['name']?.toString() ?? "User";

        return Container(

          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),

          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff3A7BD5), Color(0xff00d2ff)],
            ),
          ),

          child: Row(
            children: [

              Stack(
                children: [

                  const CircleAvatar(
                    radius: 22,
                    child: Icon(Icons.person),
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

              const SizedBox(width:12),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height:2),

                  Text(
                    isOnline ? "Online" : "Last seen $lastSeen",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  )

                ],
              ),

              const Spacer(),

              const Icon(Icons.videocam, color: Colors.white),
              const SizedBox(width:12),
              const Icon(Icons.call, color: Colors.white),

            ],
          ),
        );
      },
    );
  }

  Widget buildInputArea(){

    return Container(

      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 8,
      ),

      color: Colors.grey[100],

      child: Row(
        children: [

          Expanded(

            child: Container(

              padding: const EdgeInsets.symmetric(horizontal: 12),

              decoration: BoxDecoration(

                color: Colors.white,

                borderRadius: BorderRadius.circular(30),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(.05),
                    blurRadius: 5,
                  )
                ],
              ),

              child: Row(
                children: [

                  const Icon(Icons.emoji_emotions_outlined,
                      color: Colors.grey),

                  const SizedBox(width:6),

                  Expanded(

                    child: TextField(

                      controller: _controller,

                      decoration: const InputDecoration(
                        hintText: "Type a message",
                        border: InputBorder.none,
                      ),

                    ),

                  ),

                  const Icon(Icons.attach_file, color: Colors.grey),

                  const SizedBox(width:6),

                  const Icon(Icons.camera_alt, color: Colors.grey),

                ],
              ),
            ),
          ),

          const SizedBox(width:6),

          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xff3A7BD5),

            child: IconButton(

              icon: const Icon(Icons.send, color: Colors.white),

              onPressed: (){
                sendMessage(_controller.text);
              },

            ),
          )

        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: const Color(0xffECE5DD),

      body: SafeArea(

        child: Column(
          children: [

            buildHeader(),

            Expanded(

              child: StreamBuilder<QuerySnapshot>(

                stream: firestore
                    .collection('conversations')
                    .doc(widget.chatId)
                    .collection('messages')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),

                builder: (context, snapshot) {

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final msgs = snapshot.data!.docs;

             return     ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.only(top:10, bottom:10),

                    itemCount: msgs.length,

                    itemBuilder: (context, index) {

                      return buildMessage(
                          msgs[index].data() as Map<String, dynamic>
                      );

                    },

                  );
                },
              ),
            ),

            buildInputArea(),

          ],
        ),
      ),
    );
  }
}