import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// All support chats from users, newest first
class InboxTab extends StatelessWidget {
  const InboxTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inbox')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: chatsRef.orderBy('lastTime', descending: true).limit(300).snapshots(),
        builder: (_, s) {
          if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
          final docs = s.data!.docs;
          if (docs.isEmpty) {
            return const EmptyBox(title: 'No messages yet', body: 'When users chat with you or report a bug, it shows up here.', image: 'assets/mascot_phone.webp');
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final unread = ((d['unreadAdmin'] ?? 0) as num).toInt();
              final t = (d['lastTime'] as Timestamp?)?.toDate();
              final name = (d['name'] ?? 'User') as String;
              final last = (d['lastMsg'] ?? '') as String;
              return Box(
                padding: const EdgeInsets.all(12),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AdminChatScreen(uid: docs[i].id, name: name, phone: (d['phone'] ?? '') as String)),
                ),
                child: Row(children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: C.lime.withValues(alpha: .16),
                    child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: const TextStyle(color: C.lime, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: TextStyle(fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w600, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text('${d['lastFrom'] == 'admin' ? 'You: ' : ''}$last',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: unread > 0 ? C.ink : C.sub, fontSize: 13)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(t == null ? '' : _when(t), style: const TextStyle(color: C.muted, fontSize: 11)),
                    const SizedBox(height: 4),
                    if (unread > 0) Pill('$unread', color: C.lime, solid: true),
                    if (last.startsWith('🐞')) const Padding(padding: EdgeInsets.only(top: 2), child: Text('🐞')),
                  ]),
                ]),
              );
            },
          );
        },
      ),
    );
  }

  static String _when(DateTime t) {
    final n = DateTime.now();
    if (n.difference(t).inHours < 24 && n.day == t.day) return DateFormat('h:mm a').format(t);
    return DateFormat('d MMM').format(t);
  }
}

class AdminChatScreen extends StatefulWidget {
  final String uid, name, phone;
  const AdminChatScreen({super.key, required this.uid, required this.name, this.phone = ''});
  @override
  State<AdminChatScreen> createState() => _AdminChatScreenState();
}

class _AdminChatScreenState extends State<AdminChatScreen> {
  final _text = TextEditingController();
  late final _chat = chatsRef.doc(widget.uid);
  late final _stream = _chat.collection('messages').orderBy('time', descending: true).limit(300).snapshots();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _chat.set({'unreadAdmin': 0}, SetOptions(merge: true)).catchError((Object _) {});
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _chat.collection('messages').add({'text': t, 'from': 'admin', 'kind': 'chat', 'time': FieldValue.serverTimestamp()});
      await _chat.set({
        'lastMsg': t,
        'lastFrom': 'admin',
        'lastTime': FieldValue.serverTimestamp(),
        'unreadUser': FieldValue.increment(1),
        'unreadAdmin': 0,
      }, SetOptions(merge: true));
      _text.clear();
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.name.isEmpty ? 'User' : widget.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (widget.phone.isNotEmpty) Text(widget.phone, style: const TextStyle(color: C.sub, fontSize: 12)),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _stream,
            builder: (_, s) {
              if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
              if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
              final docs = s.data!.docs;
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final m = docs[i].data();
                  final mine = m['from'] == 'admin';
                  final bug = m['kind'] == 'bug';
                  final t = (m['time'] as Timestamp?)?.toDate() ?? DateTime.now();
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: GestureDetector(
                      onLongPress: () async {
                        if (await confirm(context, 'Delete message?', 'It will be removed for both of you.')) {
                          await docs[i].reference.delete();
                        }
                      },
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                        decoration: BoxDecoration(
                          color: mine ? C.orange : (bug ? C.red.withValues(alpha: .15) : C.card),
                          borderRadius: BorderRadius.circular(20),
                          border: bug && !mine ? Border.all(color: C.red.withValues(alpha: .5)) : null,
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (bug) const Text('🐞 Problem report', style: TextStyle(color: C.red, fontWeight: FontWeight.w800, fontSize: 12)),
                          Text((m['text'] ?? '') as String, style: TextStyle(color: mine ? C.night : C.ink, fontSize: 15, height: 1.35)),
                          const SizedBox(height: 3),
                          Text(DateFormat('d MMM, h:mm a').format(t), style: TextStyle(color: mine ? C.night.withValues(alpha: .6) : C.muted, fontSize: 10.5)),
                        ]),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Reply…'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: C.lime, foregroundColor: C.night, minimumSize: const Size(52, 52)),
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
