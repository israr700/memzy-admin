import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'meme_form.dart';

class MoreTab extends StatelessWidget {
  const MoreTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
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
        const Center(child: Text('Memzy Admin v1.0 · Developed by Israr', style: TextStyle(color: C.muted, fontSize: 12))),
      ]),
    );
  }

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
