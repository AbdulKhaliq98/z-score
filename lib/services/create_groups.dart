import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> createDefaultGroups() async {
  final firestore = FirebaseFirestore.instance;

  // Get all users
  final allUsersSnapshot = await firestore.collection('users').get();
  final allUserIds = allUsersSnapshot.docs.map((e) => e.id).toList();

  if (allUserIds.isEmpty) {
    print("⚠ No users found, group not created");
    return;
  }

  // All CC group
  await firestore.collection('conversations').doc('all_cc').set({
    'type': 'group',
    'name': 'All CC',
    'members': allUserIds,
    'last_message': '',
    'last_message_time': FieldValue.serverTimestamp(),
    'last_sender': null,
    'unread_counts': {for (var id in allUserIds) id: 0},
  });

  print("✅ All CC group created!");
}