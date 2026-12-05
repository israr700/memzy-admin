import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false, _hide = true;

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) return snack(context, 'Enter email and password', error: true);
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: _email.text.trim(), password: _pass.text);
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Positioned(
          top: -120,
          right: -100,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(shape: BoxShape.circle, color: C.orange.withValues(alpha: .18)),
          ),
        ),
        SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 40, 24, 24), children: [
            Center(child: Image.asset('assets/mascot_phone.webp', width: 170)),
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('Mem', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: C.ink, letterSpacing: -1)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(color: C.lime, borderRadius: BorderRadius.circular(12)),
                child: const Text('zy', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: C.night, letterSpacing: -1)),
              ),
              const SizedBox(width: 8),
              const Pill('ADMIN', color: C.orange, solid: true),
            ]),
            const SizedBox(height: 8),
            const Text('Manage memes, categories and stickers', textAlign: TextAlign.center, style: TextStyle(color: C.sub)),
            const SizedBox(height: 36),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'Admin email', prefixIcon: Icon(Icons.alternate_email_rounded, color: C.sub)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: _hide,
              onSubmitted: (_) => _login(),
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded, color: C.sub),
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: C.sub),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ),
            const SizedBox(height: 24),
            BigButton('Log in', icon: Icons.login_rounded, busy: _busy, onTap: _login),
            const SizedBox(height: 40),
            const Text('Developed by Israr', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}
