import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../auth/profile_setup_screen.dart';
import '../../services/auth_service.dart';


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.signOut();
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .snapshots(),
        builder: (context, snapshot) {
          // Mientras carga el documento
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Intentamos leer los datos del documento
          final data = snapshot.data!.data() as Map<String, dynamic>?;

          // Si el documento NO existe o está vacío, mandamos al setup de perfil
          if (data == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileSetupScreen(),
                ),
              );
            });

            // Mientras hace la navegación mostramos un loader
            return const Center(child: CircularProgressIndicator());
          }

          // Si hay datos, mostramos la info del perfil
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  child: Icon(Icons.person, size: 40),
                ),
                const SizedBox(height: 16),
                Text(
                  data['displayName'] ?? '',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(data['email'] ?? ''),
                const SizedBox(height: 8),
                Text('Rol: ${data['role'] ?? ''}'),
                const SizedBox(height: 8),
                Text('Carrera: ${data['carrera'] ?? ''}'),
                const SizedBox(height: 8),
                Text('Semestre: ${data['semestre'] ?? ''}'),
              ],
            ),
          );
        },
      ),
    );
  }
}
