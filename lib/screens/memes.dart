import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'meme_form.dart';

class MemesTab extends StatefulWidget {
  const MemesTab({super.key});
  @override
  State<MemesTab> createState() => _MemesTabState();
}

class _MemesTabState extends State<MemesTab> {
  String _status = 'all'; // all / live / hidden
  String _cat = '';
  String _lang = '';
  String _q = '';

  Future<void> _toggle(Meme m, bool v) async {
    try {
      await memesRef.doc(m.id).update({'enabled': v});
      if (mounted) snack(context, v ? 'Now visible to users' : 'Hidden from users');
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Memes')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.lime,
        foregroundColor: C.night,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemeForm())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Upload', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: catsRef.orderBy('order').snapshots(),
        builder: (_, cs) {
          final cats = {for (final d in cs.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) d.id: Cat(d.id, d.data())};
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                decoration: const InputDecoration(hintText: 'Search by title', prefixIcon: Icon(Icons.search_rounded, color: C.sub)),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                for (final s in const [('all', 'All'), ('live', 'Live'), ('hidden', 'Hidden')])
                  _chip(s.$2, _status == s.$1, () => setState(() => _status = s.$1)),
                const SizedBox(width: 10),
                for (final l in kLangs.entries) _chip(l.value, _lang == l.key, () => setState(() => _lang = _lang == l.key ? '' : l.key)),
              ]),
            ),
            SizedBox(
              height: 42,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                _chip('All categories', _cat.isEmpty, () => setState(() => _cat = '')),
                for (final c in cats.values) _chip('${c.emoji} ${c.en}', _cat == c.id, () => setState(() => _cat = c.id)),
              ]),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: memesRef.orderBy('createdAt', descending: true).limit(500).snapshots(),
                builder: (_, s) {
                  if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
                  if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
                  var list = s.data!.docs.map((d) => Meme(d.id, d.data())).toList();
                  list = list.where((m) {
                    if (_status == 'live' && !m.enabled) return false;
                    if (_status == 'hidden' && m.enabled) return false;
                    if (_cat.isNotEmpty && m.cat != _cat) return false;
                    if (_lang.isNotEmpty && m.lang != _lang) return false;
                    if (_q.isNotEmpty && !m.title.toLowerCase().contains(_q)) return false;
                    return true;
                  }).toList();
                  if (list.isEmpty) {
                    return const EmptyBox(title: 'No memes here', body: 'Upload videos or images, then switch them on to show them to users.');
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final m = list[i];
                      final c = cats[m.cat];
                      return Box(
                        padding: const EdgeInsets.all(10),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemeForm(edit: m))),
                        child: Row(children: [
                          Stack(children: [
                            MemeThumb(m.thumb, w: 70, h: 86, emoji: m.emoji),
                            if (m.type == 'video')
                              const Positioned(right: 4, bottom: 4, child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 20)),
                          ]),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.25)),
                              const SizedBox(height: 6),
                              Wrap(spacing: 6, runSpacing: 4, children: [
                                Pill(c == null ? m.cat : '${c.emoji} ${c.en}', color: c == null ? C.sub : Color(c.color)),
                                Pill(kLangs[m.lang] ?? m.lang, color: C.blue),
                                if (m.featured) const Pill('★ Featured', color: C.orange),
                                if (m.sound) const Pill('🔊 Sound sticker', color: C.lime),
                              ]),
                              const SizedBox(height: 6),
                              Text('♥ ${compact(m.likes)}   👁 ${compact(m.views)}   ↗ ${compact(m.shares)}',
                                  style: const TextStyle(color: C.muted, fontSize: 12)),
                            ]),
                          ),
                          Switch(value: m.enabled, onChanged: (v) => _toggle(m, v)),
                        ]),
                      );
                    },
                  );
                },
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _chip(String text, bool sel, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 6),
      child: ChoiceChip(
        label: Text(text),
        selected: sel,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: C.lime,
        backgroundColor: C.card,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: TextStyle(color: sel ? C.night : C.ink, fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}
