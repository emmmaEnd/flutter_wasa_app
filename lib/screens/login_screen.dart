import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pryandroid/database/user_dao.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController conUser = TextEditingController();
  final TextEditingController conPwd = TextEditingController();
  final FocusNode _focusUser = FocusNode();
  final FocusNode _focusPwd = FocusNode();

  bool isValidating = false;
  bool isKeyboardActive = false;

  final UserDao _userDao = UserDao();
  final RegExp _emailRe = RegExp(r'^[^@]+@[^@]+\.[^@]+$');

  @override
  void initState() {
    super.initState();
    // Detectar si los campos ganan o pierden foco
    _focusUser.addListener(_updateKeyboardState);
    _focusPwd.addListener(_updateKeyboardState);
  }

  void _updateKeyboardState() {
    setState(() {
      isKeyboardActive = _focusUser.hasFocus || _focusPwd.hasFocus;
    });
  }

  @override
  void dispose() {
    _focusUser.dispose();
    _focusPwd.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    final email = conUser.text.trim();
    final pwd = conPwd.text.trim();

    if (email.isEmpty) {
      Fluttertoast.showToast(msg: "Falta el correo");
      return;
    }
    if (!_emailRe.hasMatch(email)) {
      Fluttertoast.showToast(msg: "Correo inválido");
      return;
    }
    if (pwd.isEmpty) {
      Fluttertoast.showToast(msg: "Falta la contraseña");
      return;
    }

    setState(() => isValidating = true);
    final user = await _userDao.authenticate(email, pwd);
    await Future.delayed(const Duration(milliseconds: 1500));
    setState(() => isValidating = false);

    if (user != null) {
      await _userDao.touchLastAccess(user.idUsuario!);
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Fluttertoast.showToast(msg: "Usuario o contraseña incorrectos");
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final txtUser = TextField(
      focusNode: _focusUser,
      keyboardType: TextInputType.emailAddress,
      controller: conUser,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      decoration: const InputDecoration(
        hintText: 'Correo electrónico',
        hintStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );

    final txtPwd = TextField(
      focusNode: _focusPwd,
      obscureText: true,
      controller: conPwd,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      decoration: const InputDecoration(
        hintText: 'Contraseña',
        hintStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Fondo
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.cover,
                image: AssetImage("assets/quark_bottom.jpg"),
              ),
            ),
          ),

          // Título fijo
          Positioned(
            top: 200,
            child: Text(
              'Títulos chidos',
              style: TextStyle(
                fontSize: 40,
                fontFamily: 'verdana',
                color: cs.onPrimary,
              ),
            ),
          ),

          // se mueve
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            bottom: isKeyboardActive ? 30 : 80, // 
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              width: MediaQuery.of(context).size.width * 0.9,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  txtUser,
                  txtPwd,
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: _login,
                        child: const Text("acceder"),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          Navigator.pushNamed(context, '/register');
                        },
                        child: const Text("registrarte"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Lottie centrada mientras valida
          if (isValidating)
            Center(
              child: Container(
                child: Lottie.asset('assets/loading2.json', height: 160),
              ),
            ),
        ],
      ),
    );
  }
}
