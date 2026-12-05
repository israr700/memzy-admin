import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'users.dart';

/// Send notifications to all users + history
class NotifyScreen extends StatelessWidget {
  const NotifyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.lime,
        foregroundColor: C.night,
        onPressed: () => showNotifySheet(context),
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('New', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: notifsRef.orderBy('time', descending: true).limit(100).snapshots(),
        builder: (_, s) {
          if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
          final docs = s.data!.docs;
          if (docs.isEmpty) {
            return const EmptyBox(title: 'Nothing sent yet', body: 'Tap "New" to send a message to every user. It pops up on their phone while the app is running, and stays in their bell list.');
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final t = (d['time'] as Timestamp?)?.toDate();
              return Box(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.campaign_rounded, color: C.orange),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((d['title'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text((d['body'] ?? '') as String, style: const TextStyle(color: C.sub, height: 1.35)),
                      const SizedBox(height: 4),
                      Text(t == null ? 'Sending…' : DateFormat('d MMM, h:mm a').format(t), style: const TextStyle(color: C.muted, fontSize: 11.5)),
                    ]),
                  ),
                  IconButton(
                    onPressed: () async {
                      if (await confirm(context, 'Delete?', 'Users will not see this notification anymore.')) {
                        await docs[i].reference.delete();
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded, color: C.sub),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
