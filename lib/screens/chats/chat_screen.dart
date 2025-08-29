import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../services/firebase_service.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseService.currentUser?.uid;
    if (uid == null) return const Center(child: Text('يرجى تسجيل الدخول'));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
              'الدردشات',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            bottom: TabBar(
              tabs: [
                Tab(icon: Icon(Iconsax.box), text: 'مقتنياتي'),
                Tab(icon: Icon(Iconsax.task_square), text: 'طلباتي'),
              ],
              labelColor: Color(0xFF5B9F91),
              unselectedLabelColor: Colors.grey,
              indicatorColor: Color(0xFF5B9F91),
            ),
          ),
          body: TabBarView(
            children: [
              _buildIncomingRequests(uid),
              _buildOutgoingRequests(uid),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingRequests(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .where('postOwnerId', isEqualTo: uid)
          .orderBy('updatedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: Color(0xFF5B9F91)),
          );
        }

        final chats = snapshot.data!.docs;
        if (chats.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.messages, size: 50, color: Colors.grey),
                SizedBox(height: 16),
                Text('لا توجد طلبات واردة', style: TextStyle(fontSize: 16)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(8),
          itemCount: chats.length,
          itemBuilder: (context, index) {
            final chat = chats[index].data() as Map<String, dynamic>;
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(chat['requesterId'])
                  .get(),
              builder: (context, userSnapshot) {
                if (!userSnapshot.hasData) {
                  return ListTile(
                    leading: CircleAvatar(child: Icon(Iconsax.user)),
                    title: Text('جاري التحميل...'),
                  );
                }

                final user = userSnapshot.data!.data() as Map<String, dynamic>;
                final userName = '${user['firstName']} ${user['secondName']}';

                return Card(
                  elevation: 2,
                  margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage: user['photoUrl'] != null
                          ? NetworkImage(user['photoUrl'])
                          : null,
                      child: user['photoUrl'] == null
                          ? Icon(Iconsax.user)
                          : null,
                    ),
                    title: Text(
                      userName,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      chat['lastMessage'] ?? 'بدون رسائل',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(Iconsax.message, color: Color(0xFF5B9F91)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          chatId: chats[index].id,
                          title: userName,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildOutgoingRequests(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .where('requesterId', isEqualTo: uid)
          .orderBy('updatedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: Color(0xFF5B9F91)),
          );
        }

        final chats = snapshot.data!.docs;
        if (chats.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.task_square, size: 50, color: Colors.grey),
                SizedBox(height: 16),
                Text('لا توجد طلبات صادرة', style: TextStyle(fontSize: 16)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.all(8),
          itemCount: chats.length,
          itemBuilder: (context, index) {
            final chat = chats[index].data() as Map<String, dynamic>;
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(chat['postOwnerId'])
                  .get(),
              builder: (context, userSnapshot) {
                if (!userSnapshot.hasData) {
                  return ListTile(
                    leading: CircleAvatar(child: Icon(Iconsax.user)),
                    title: Text('جاري التحميل...'),
                  );
                }

                final user = userSnapshot.data!.data() as Map<String, dynamic>;
                final userName = '${user['firstName']} ${user['secondName']}';

                return Card(
                  elevation: 2,
                  margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage: user['photoUrl'] != null
                          ? NetworkImage(user['photoUrl'])
                          : null,
                      child: user['photoUrl'] == null
                          ? Icon(Iconsax.user)
                          : null,
                    ),
                    title: Text(
                      userName,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      chat['lastMessage'] ?? 'بدون رسائل',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(Iconsax.message, color: Color(0xFF5B9F91)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          chatId: chats[index].id,
                          title: userName,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String title;
  const ChatScreen({super.key, required this.chatId, required this.title});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final msgC = TextEditingController();

  Future<void> _send() async {
    final text = msgC.text.trim();
    if (text.isEmpty) return;
    msgC.clear();
    final db = FirebaseFirestore.instance;
    final ref = db.collection('chats').doc(widget.chatId);
    final messages = ref.collection('messages');

    await messages.add({
      'from': FirebaseService.currentUser!.uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await ref.set({
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final msgs = db
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Icon(Iconsax.profile_circle),
              onPressed: () {
                // انتقال الى الملف الشخصي
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder(
                stream: msgs.snapshots(),
                builder: (c, s) {
                  if (!s.hasData)
                    return Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF5B9F91),
                      ),
                    );
                  final docs = s.data!.docs;
                  return ListView.builder(
                    reverse: true,
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      // ignore: unnecessary_cast
                      final d = docs[i].data() as Map<String, dynamic>;
                      final mine =
                          d['from'] == FirebaseService.currentUser!.uid;
                      return Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Align(
                          alignment: mine
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: mine
                                  ? Color(0xFF5B9F91)
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              d['text'] ?? '',
                              style: TextStyle(
                                color: mine ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: msgC,
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالة...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: Color(0xFF5B9F91)),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: Color(0xFF5B9F91),
                      child: IconButton(
                        onPressed: _send,
                        icon: Icon(Iconsax.send1, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
