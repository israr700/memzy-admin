import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'categories.dart';
import 'meme_form.dart';
import 'packs.dart';
import 'users.dart';

class DashboardTab extends StatefulWidget {
  final ValueChanged<int> onTab;
  const DashboardTab({super.key, required this.onTab});
  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  late Future<List<int>> _stats = _load();

  Future<List<int>> _load() async {
    Future<int> count(Query q) async => (await q.count().get()).count ?? 0;
    return Future.wait([
      count(memesRef),
      count(memesRef.where('enabled', isEqualTo: true)),
      count(usersRef),
      count(packsRef),
      count(reportsRef),
    ]);
  }

  Future<void> _refresh() async {
    setState(() => _stats = _load());
    await _stats.catchError((_) => <int>[]);
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return SafeArea(
      child: RefreshIndicator(
        color: C.lime,
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Welcome back 👋', style: TextStyle(color: C.sub)),
                const SizedBox(height: 4),
                const Text('Memzy Admin', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: C.ink, letterSpacing: -.6)),
                const SizedBox(height: 2),
                Text(email, style: const TextStyle(color: C.muted, fontSize: 12)),
              ]),
            ),
            Image.asset('assets/mascot_laugh.webp', width: 86),
          ]),
          const SizedBox(height: 18),
          FutureBuilder<List<int>>(
            future: _stats,
            builder: (_, s) {
              if (s.hasError) {
                return Box(
                  color: C.red.withValues(alpha: .12),
                  child: Text(errText(s.error!), style: const TextStyle(color: C.red, height: 1.4)),
                );
              }
              final v = s.data ?? [0, 0, 0, 0, 0];
              final loading = !s.hasData;
              return GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
                children: [
                  _stat('Total memes', v[0], Icons.smart_display_rounded, C.lime, loading, () => widget.onTab(1)),
                  _stat('Live for users', v[1], Icons.visibility_rounded, C.blue, loading, () => widget.onTab(1)),
                  _stat('Users', v[2], Icons.people_rounded, C.orange, loading, () => widget.onTab(3)),
                  _stat('Sticker packs', v[3], Icons.emoji_emotions_rounded, const Color(0xFFFFC83D), loading,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PacksTab()))),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          BigButton('Upload memes', icon: Icons.cloud_upload_rounded, onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const MemeForm()));
            _refresh();
          }),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _quick(Icons.campaign_rounded, 'Notify all', C.orange, () => showNotifySheet(context))),
            const SizedBox(width: 10),
            Expanded(
              child: _quick(Icons.category_rounded, 'Categories', C.blue,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesTab()))),
            ),
            const SizedBox(width: 10),
            Expanded(child: _quick(Icons.forum_rounded, 'Inbox', C.lime, () => widget.onTab(2))),
          ]),
          FutureBuilder<List<int>>(
            future: _stats,
            builder: (_, s) {
              final r = (s.data != null && s.data!.length > 4) ? s.data![4] : 0;
              if (r == 0) return const SizedBox();
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Box(
                  color: C.red.withValues(alpha: .12),
                  onTap: () => widget.onTab(4),
                  child: Row(children: [
                    const Icon(Icons.flag_rounded, color: C.red),
                    const SizedBox(width: 12),
                    Expanded(child: Text('$r report${r == 1 ? '' : 's'} waiting', style: const TextStyle(fontWeight: FontWeight.w700))),
                    const Icon(Icons.chevron_right_rounded, color: C.sub),
                  ]),
                ),
              );
            },
          ),
          const Label('Most liked'),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: memesRef.orderBy('likes', descending: true).limit(5).snapshots(),
            builder: (_, s) {
              if (!s.hasData) return const SizedBox(height: 80);
              final list = s.data!.docs.map((d) => Meme(d.id, d.data())).toList();
              if (list.isEmpty) {
                return const Box(child: Text('No memes yet. Tap "Upload memes" to add your first one.', style: TextStyle(color: C.sub)));
              }
              return Column(children: [
                for (var i = 0; i < list.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Box(
                      padding: const EdgeInsets.all(10),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemeForm(edit: list[i]))),
                      child: Row(children: [
                        SizedBox(
                          width: 30,
                          child: Text('${i + 1}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.lime)),
                        ),
                        MemeThumb(list[i].thumb, w: 52, h: 52, emoji: list[i].emoji),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(list[i].title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        const Icon(Icons.favorite_rounded, color: C.red, size: 16),
                        const SizedBox(width: 4),
                        Text(compact(list[i].likes), style: const TextStyle(color: C.sub, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 6),
                      ]),
                    ),
                  ),
              ]);
            },
          ),
        ]),
      ),
    );
  }

  Widget _quick(IconData icon, String label, Color c, VoidCallback onTap) => Box(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [
          Icon(icon, color: c),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
      );

  Widget _stat(String label, int value, IconData icon, Color c, bool loading, VoidCallback onTap) {
    return Box(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: c.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: c, size: 20),
        ),
        const Spacer(),
        Text(loading ? '–' : compact(value), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.ink)),
        Text(label, style: const TextStyle(color: C.sub, fontSize: 12)),
      ]),
    );
  }
}
