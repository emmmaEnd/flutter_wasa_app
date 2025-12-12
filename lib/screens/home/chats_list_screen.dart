import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../chat/chat_screen.dart';
import 'group_create_screen.dart';
import '../../services/auth_service.dart';
import '../../models/app_user.dart';

class ChatsListScreen extends StatelessWidget {
  const ChatsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          FutureBuilder<AppUser?>(
            future: AuthService.getCurrentAppUser(),
            builder: (context, snapshot) {
              final user = snapshot.data;
              final isProf = user?.role == 'profesor';

              return IconButton(
                icon: Icon(
                  Icons.group_add,
                  // gris y “pálido” si no es profe
                  color: isProf ? null : Colors.grey.withOpacity(0.4),
                ),
                onPressed: isProf
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GroupCreateScreen(),
                          ),
                        );
                      }
                    : null, // deshabilitado para alumnos
              );
            },
          ),
        ],
      ),

            body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('members', arrayContains: uid)
            // quitamos el orderBy para no requerir índice compuesto
            .snapshots(),
        builder: (_, snapshot) {
          // si hay error, lo mostramos en pantalla en lugar de spinner infinito
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error cargando chats:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No hay conversaciones todavía'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final chatId = doc.id;
              final isGroup = data['isGroup'] ?? false;
              final groupName = data['groupName'] ?? 'Grupo';
              final lastMessage = data['lastMessage'] ?? '';

              // lista de miembros del chat
              final members = List<String>.from(data['members'] ?? []);
              // uid actual (lo capturamos del build de arriba)
              final uid = FirebaseAuth.instance.currentUser!.uid;
              // uid del "otro" en un chat privado
              final otherUid = members.firstWhere(
                (id) => id != uid,
                orElse: () => uid,
              );

              if (isGroup) {
                // Grupos: mostramos el nombre del grupo tal cual
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.group)),
                  title: Text(groupName),
                  subtitle: Text(lastMessage),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(chatId: chatId),
                      ),
                    );
                  },
                );
              }

              // Chats individuales: buscamos el usuario en la colección `users`
              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(otherUid)
                    .get(),
                builder: (_, userSnap) {
                  String titleText = 'Chat individual';

                  if (userSnap.hasData && userSnap.data!.exists) {
                    final userData =
                        userSnap.data!.data() as Map<String, dynamic>;
                    titleText = userData['displayName'] ??
                        userData['email'] ??
                        userData['phoneNumber'] ??
                        'Chat individual';
                  }

                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(titleText),
                    subtitle: Text(lastMessage),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(chatId: chatId),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );

        },
      ),

    );
  }
}
