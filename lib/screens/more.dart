import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'categories.dart';
import 'meme_form.dart';
import 'notify.dart';
import 'packs.dart';

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
        const Label('App status'),
        const _StatusBox(),
        const Label('Manage'),
        Box(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            _link(context, Icons.category_rounded, 'Categories', 'Add, sort, switch on/off', C.orange, const CategoriesTab()),
            _link(context, Icons.emoji_emotions_rounded, 'Sticker packs', 'WhatsApp sticker packs', const Color(0xFFFFC83D), const PacksTab()),
            _link(context, Icons.campaign_rounded, 'Notifications', 'Send a message to all users', C.lime, const NotifyScreen()),
          ]),
        ),
        const Label('Reports from users'),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: reportsRef.orderBy('time', descending: true).limit(50).snapshots(),
          builder: (_, s) {
            if (s.hasError) return Box(child: Text(errText(s.error!), style: const TextStyle(color: C.red)));
            if (!s.hasData) return const SizedBox(height: 60);
            if (s.data!.docs.isEmpty) {
              return const Box(child: Row(children: [
                Icon(Icons.verified_rounded, color: C.lime),
                SizedBox(width: 10),
                Text('No reports. All good!', style: TextStyle(fontWeight: FontWeight.w700)),
              ]));
            }
            return Column(children: [for (final d in s.data!.docs) _report(context, d)]);
          },
        ),
        const Label('App notice'),
        const _NoticeBox(),
        const Label('Account'),
        Box(
          child: Row(children: [
            const Icon(Icons.admin_panel_settings_rounded, color: C.orange),
            const SizedBox(width: 12),
            Expanded(child: Text(FirebaseAuth.instance.currentUser?.email ?? '', style: const TextStyle(fontWeight: FontWeight.w700))),
            TextButton(
              onPressed: () async {
                if (await confirm(context, 'Log out?', 'You will need your email and password to come back.', yes: 'Log out')) {
                  await FirebaseAuth.instance.signOut();
                }
              },
              child: const Text('Log out', style: TextStyle(color: C.red, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        const Box(
          child: Text(
            'Tip: videos and stickers are stored in Cloudinary (free 25 credits per month). '
            'Check usage at cloudinary.com → Settings → Plan Details.',
            style: TextStyle(color: C.sub, height: 1.4, fontSize: 13),
          ),
        ),
        const SizedBox(height: 24),
        const Center(child: Text('Memzy Admin v2.0 · Developed by Israr', style: TextStyle(color: C.muted, fontSize: 12))),
      ]),
    );
  }

  Widget _link(BuildContext context, IconData icon, String title, String sub, Color c, Widget page) => ListTile(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: c.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: c, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub, style: const TextStyle(color: C.sub, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded, color: C.sub),
      );

  Widget _report(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final r = d.data();
    final memeId = (r['memeId'] ?? '') as String;
    final t = (r['time'] as Timestamp?)?.toDate();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Box(
        child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: memeId.isEmpty ? null : memesRef.doc(memeId).get(),
          builder: (_, ms) {
            final m = (ms.data?.exists ?? false) ? Meme(ms.data!.id, ms.data!.data()!) : null;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                MemeThumb(m?.thumb ?? '', w: 48, h: 48, emoji: m?.emoji ?? '🚩'),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m?.title ?? (ms.connectionState == ConnectionState.done ? 'Meme was deleted' : '…'),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${r['reason'] ?? 'No reason'}${t == null ? '' : ' · ${DateFormat('d MMM, h:mm a').format(t)}'}',
                        style: const TextStyle(color: C.sub, fontSize: 12)),
                  ]),
                ),
              ]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(
                  onPressed: () => reportsRef.doc(d.id).delete(),
                  child: const Text('Dismiss', style: TextStyle(color: C.sub)),
                ),
                if (m != null) ...[
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemeForm(edit: m))),
                    child: const Text('Open', style: TextStyle(color: C.blue)),
                  ),
                  if (m.enabled)
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: C.red, foregroundColor: Colors.white),
                      onPressed: () async {
                        await memesRef.doc(m.id).update({'enabled': false});
                        await reportsRef.doc(d.id).delete();
                        if (context.mounted) snack(context, 'Meme hidden');
                      },
                      child: const Text('Hide meme'),
                    ),
                ],
              ]),
            ]);
          },
        ),
      ),
    );
  }
}

/// A short message shown at the top of the user app (e.g. "New Eid memes are here!")
class _NoticeBox extends StatefulWidget {
  const _NoticeBox();
  @override
  State<_NoticeBox> createState() => _NoticeBoxState();
}

class _NoticeBoxState extends State<_NoticeBox> {
  final _text = TextEditingController();
  bool _on = false, _loaded = false, _busy = false;

  @override
  void initState() {
    super.initState();
    configRef.get().then((d) {
      final m = d.data() ?? {};
      if (!mounted) return;
      setState(() {
        _text.text = (m['notice'] ?? '') as String;
        _on = m['noticeOn'] == true;
        _loaded = true;
      });
    }).catchError((Object _) {
      if (mounted) setState(() => _loaded = true);
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await configRef.set({'notice': _text.text.trim(), 'noticeOn': _on}, SetOptions(merge: true));
      if (mounted) snack(context, 'Notice saved');
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Box(child: SizedBox(height: 40));
    return Box(
      child: Column(children: [
        TextField(controller: _text, maxLines: 2, minLines: 1, decoration: const InputDecoration(hintText: 'e.g. New Eid memes are here! 🌙')),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _on,
          onChanged: (v) => setState(() => _on = v),
          title: const Text('Show notice in the app', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.lime, foregroundColor: C.night),
            onPressed: _busy ? null : _save,
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }
}


/// Open / close the whole user app, with a message
class _StatusBox extends StatefulWidget {
  const _StatusBox();
  @override
  State<_StatusBox> createState() => _StatusBoxState();
}

class _StatusBoxState extends State<_StatusBox> {
  final _msg = TextEditingController();
  final _email = TextEditingController();
  bool _open = true, _loaded = false, _busy = false;

  @override
  void initState() {
    super.initState();
    configRef.get().then((d) {
      final m = d.data() ?? {};
      if (!mounted) return;
      setState(() {
        _open = m['appOpen'] != false;
        _msg.text = (m['closedMsg'] ?? '') as String;
        _email.text = (m['supportEmail'] ?? '') as String;
        _loaded = true;
      });
    }).catchError((Object _) {
      if (mounted) setState(() => _loaded = true);
    });
  }

  Future<void> _save({bool? open}) async {
    if (open == false &&
        !await confirm(context, 'Close the app for everyone?', 'Users will only see your message until you open it again.', yes: 'Close app')) {
      return;
    }
    setState(() {
      _busy = true;
      if (open != null) _open = open;
    });
    try {
      await configRef.set({'appOpen': _open, 'closedMsg': _msg.text.trim(), 'supportEmail': _email.text.trim()}, SetOptions(merge: true));
      if (mounted) snack(context, _open ? 'App is open for users' : 'App is closed for users');
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Box(child: SizedBox(height: 60));
    return Box(
      color: _open ? C.card : C.red.withValues(alpha: .12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: _open ? C.lime : C.red, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(_open ? 'App is OPEN' : 'App is CLOSED',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: _open ? C.lime : C.red)),
          ),
          Switch(value: _open, onChanged: _busy ? null : (v) => _save(open: v)),
        ]),
        const SizedBox(height: 4),
        const Text('When closed, users only see the message below (good for updates or maintenance).',
            style: TextStyle(color: C.sub, fontSize: 12, height: 1.35)),
        const SizedBox(height: 12),
        TextField(controller: _msg, minLines: 1, maxLines: 3, decoration: const InputDecoration(hintText: "Closed message, e.g. We'll be back in 1 hour")),
        const SizedBox(height: 10),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'Support email (shown to blocked users)'),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.lime, foregroundColor: C.night),
            onPressed: _busy ? null : () => _save(),
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }
}
