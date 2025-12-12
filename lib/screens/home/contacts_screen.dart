import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/chat_service.dart';
import '../chat/chat_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final _searchCtrl = TextEditingController();
  bool _searching = false;
  List<DocumentSnapshot> _results = [];

  // ─────────────────────────────────────
  // Buscar usuario por correo o teléfono
  // ─────────────────────────────────────
  Future<void> _searchUser() async {
    final text = _searchCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _searching = true;
      _results = [];
    });

    final db = FirebaseFirestore.instance;
    QuerySnapshot query;

    if (text.contains('@')) {
      // buscar por correo
      query = await db
          .collection('users')
          .where('email', isEqualTo: text)
          .limit(10)
          .get();
    } else {
      // buscar por teléfono
      query = await db
          .collection('users')
          .where('phoneNumber', isEqualTo: text)
          .limit(10)
          .get();
    }

    setState(() {
      _searching = false;
      _results = query.docs;
    });
  }

  // ─────────────────────────────────────
  // Guardar contacto en Firestore
  // users/{miUid}/contacts/{otherUid}
  // ─────────────────────────────────────
  Future<void> _saveContact(DocumentSnapshot userDoc) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final otherUid = userDoc.id;

    final data = userDoc.data() as Map<String, dynamic>;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .doc(otherUid)
        .set(
      {
        'uid': otherUid,
        'displayName': data['displayName'] ?? '',
        'email': data['email'] ?? '',
        'phoneNumber': data['phoneNumber'] ?? '',
        'avatarUrl': data['avatarUrl'] ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  // ─────────────────────────────────────
  // Abrir chat y (opcional) guardar contacto
  // ─────────────────────────────────────
  Future<void> _openChatWith(DocumentSnapshot userDoc,
      {bool saveContact = true}) async {
    final otherUid = userDoc.id;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    if (otherUid == uid) return;

    if (saveContact) {
      await _saveContact(userDoc);
    }

    final chatId = await ChatService.createOrGetPrivateChat(otherUid);
    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Contactos')),
      body: Column(
        children: [
          // ── Barra de búsqueda ───────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Buscar por teléfono o correo',
                    ),
                    onSubmitted: (_) => _searchUser(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _searching ? null : _searchUser,
                ),
              ],
            ),
          ),

          // ── Contenido principal ─────────────────────
          if (_searching)
            const Center(child: CircularProgressIndicator())
          else if (_results.isNotEmpty)
            // Resultados de la búsqueda
            Expanded(
              child: ListView.builder(
                itemCount: _results.length,
                itemBuilder: (_, index) {
                  final doc = _results[index];
                  final data = doc.data() as Map<String, dynamic>;
                  if (doc.id == uid) {
                    return const SizedBox.shrink();
                  }
                  final avatarUrl = (data['avatarUrl'] ?? '').toString();

                  return ListTile(
                    leading: CircleAvatar(
                      child: avatarUrl.isEmpty
                          ? const Icon(Icons.person)
                          : null,
                      backgroundImage:
                          avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                    ),
                    title: Text(data['displayName'] ?? ''),
                    subtitle: Text(
                      data['email'] ??
                          data['phoneNumber'] ??
                          'Sin información de contacto',
                    ),
                    trailing: const Icon(Icons.chat),
                    onTap: () => _openChatWith(doc, saveContact: true),
                  );
                },
              ),
            )
          else
            // Lista de contactos guardados
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('contacts')
                    .orderBy('displayName')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child:
                          Text('Busca un usuario para agregarlo como contacto.'),
                    );
                  }

                  final docs = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (_, index) {
                      final doc = docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final avatarUrl = (data['avatarUrl'] ?? '').toString();
                      final otherUid = (data['uid'] ?? doc.id).toString();

                      return ListTile(
                        leading: CircleAvatar(
                          child: avatarUrl.isEmpty
                              ? const Icon(Icons.person)
                              : null,
                          backgroundImage: avatarUrl.isNotEmpty
                              ? NetworkImage(avatarUrl)
                              : null,
                        ),
                        title: Text(data['displayName'] ?? ''),
                        subtitle: Text(
                          data['email'] ??
                              data['phoneNumber'] ??
                              'Sin información de contacto',
                        ),
                        onTap: () async {
                          // Reutiliza / crea chat y abre
                          final chatId =
                              await ChatService.createOrGetPrivateChat(
                            otherUid,
                          );
                          if (!mounted) return;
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
              ),
            ),
        ],
      ),
    );
  }
}
