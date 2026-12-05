import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'inbox.dart';

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});
  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  final _stream = usersRef.orderBy('createdAt', descending: true).limit(1000).snapshots();
  String _q = '';
  bool _blockedOnly = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (_, s) {
          if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
          final all = s.data!.docs.map((d) => AppUser(d.id, d.data())).toList();
          final blocked = all.where((u) => u.blocked).length;
          final list = all.where((u) {
            if (_blockedOnly && !u.blocked) return false;
            if (_q.isEmpty) return true;
            return u.name.toLowerCase().contains(_q) || u.phone.contains(_q);
          }).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                decoration: const InputDecoration(hintText: 'Search name or phone', prefixIcon: Icon(Icons.search_rounded, color: C.sub)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Row(children: [
                Pill('${all.length} users', color: C.lime),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => setState(() => _blockedOnly = !_blockedOnly),
                  child: Pill(_blockedOnly ? 'Showing blocked ($blocked) ✕' : 'Blocked: $blocked', color: C.red, solid: _blockedOnly),
                ),
              ]),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyBox(title: 'No users here', body: 'People who sign up in the Memzy app show up here.')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _UserTile(user: list[i]),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final AppUser user;
  const _UserTile({required this.user});

  Future<void> _block(BuildContext context, bool v) async {
    if (v && !await confirm(context, 'Block ${user.name}?', 'They will not be able to use the app until you unblock them.', yes: 'Block')) return;
    try {
      await usersRef.doc(user.id).update({'blocked': v});
      if (context.mounted) snack(context, v ? 'User blocked' : 'User unblocked');
    } catch (e) {
      if (context.mounted) snack(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = user;
    final f = DateFormat('d MMM yyyy');
    return Box(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: (u.blocked ? C.red : C.lime).withValues(alpha: .18),
            child: Text(u.name.isEmpty ? '?' : u.name[0].toUpperCase(),
                style: TextStyle(color: u.blocked ? C.red : C.lime, fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.name.isEmpty ? 'No name' : u.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              Text(u.phone, style: const TextStyle(color: C.sub, fontSize: 13)),
            ]),
          ),
          Column(children: [
            Switch(value: u.blocked, activeTrackColor: C.red, onChanged: (v) => _block(context, v)),
            Text(u.blocked ? 'Blocked' : 'Active', style: TextStyle(color: u.blocked ? C.red : C.sub, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
        ]),
        const SizedBox(height: 4),
        Text('Joined ${u.created == null ? '–' : f.format(u.created!)}   ·   Last seen ${u.lastSeen == null ? '–' : f.format(u.lastSeen!)}',
            style: const TextStyle(color: C.muted, fontSize: 11.5)),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton.icon(
            onPressed: () => showNotifySheet(context, uid: u.id, name: u.name),
            icon: const Icon(Icons.notifications_active_rounded, size: 18, color: C.orange),
            label: const Text('Notify', style: TextStyle(color: C.orange, fontWeight: FontWeight.w700)),
          ),
          TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminChatScreen(uid: u.id, name: u.name, phone: u.phone))),
            icon: const Icon(Icons.chat_rounded, size: 18, color: C.lime),
            label: const Text('Chat', style: TextStyle(color: C.lime, fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}

/// Write a notification to everyone, or to one user
Future<void> showNotifySheet(BuildContext context, {String? uid, String name = ''}) {
  final title = TextEditingController();
  final body = TextEditingController();
  var busy = false;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Text(uid == null ? 'Notify all users' : 'Notify $name', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(uid == null ? 'Shows in every user\'s notifications (and pops up on their phone).' : 'Only this user will see it.',
              style: const TextStyle(color: C.sub, fontSize: 12.5)),
          const SizedBox(height: 14),
          TextField(controller: title, maxLength: 60, decoration: const InputDecoration(labelText: 'Title', hintText: 'New Eid memes are here! 🌙')),
          const SizedBox(height: 6),
          TextField(controller: body, minLines: 2, maxLines: 5, maxLength: 300, decoration: const InputDecoration(labelText: 'Message')),
          const SizedBox(height: 10),
          BigButton('Send', icon: Icons.send_rounded, busy: busy, onTap: () async {
            if (title.text.trim().isEmpty || body.text.trim().isEmpty) return;
            set(() => busy = true);
            try {
              await sendNotification(title.text.trim(), body.text.trim(), uid: uid);
              if (c.mounted) {
                Navigator.pop(c);
                snack(context, 'Notification sent');
              }
            } catch (e) {
              set(() => busy = false);
              if (c.mounted) snack(c, errText(e), error: true);
            }
          }),
        ]),
      ),
    ),
  );
}
