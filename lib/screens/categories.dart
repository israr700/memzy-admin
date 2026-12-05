import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/cloud.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class CategoriesTab extends StatefulWidget {
  const CategoriesTab({super.key});
  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  bool _seeding = false;

  Future<void> _seed() async {
    setState(() => _seeding = true);
    try {
      await seedCategories();
      if (mounted) snack(context, '10 starter categories added');
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _seeding = false);
  }

  Future<void> _move(List<Cat> list, int i, int dir) async {
    final j = i + dir;
    if (j < 0 || j >= list.length) return;
    final b = db.batch();
    final order = [...list];
    final t = order[i];
    order[i] = order[j];
    order[j] = t;
    for (var k = 0; k < order.length; k++) {
      b.update(catsRef.doc(order[k].id), {'order': k});
    }
    try {
      await b.commit();
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.lime,
        foregroundColor: C.night,
        onPressed: () => showCatSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: catsRef.orderBy('order').snapshots(),
        builder: (_, s) {
          if (s.hasError) return EmptyBox(title: 'Could not load', body: errText(s.error!), image: 'assets/mascot_phone.webp');
          if (!s.hasData) return const Center(child: CircularProgressIndicator(color: C.lime));
          final list = s.data!.docs.map((d) => Cat(d.id, d.data())).toList();
          if (list.isEmpty) {
            return EmptyBox(
              title: 'No categories yet',
              body: 'Start with the 10 ready categories (Funny, Dosti, Love, Eid, Cricket…). Their 3D images are already inside the user app.',
              action: SizedBox(width: 260, child: BigButton('Add starter categories', icon: Icons.auto_awesome_rounded, busy: _seeding, onTap: _seed)),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final c = list[i];
              return Box(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                onTap: () => showCatSheet(context, edit: c),
                child: Row(children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: Color(c.color).withValues(alpha: .18), borderRadius: BorderRadius.circular(16)),
                    child: c.imageUrl.isNotEmpty
                        ? Image.network(c.imageUrl, width: 40, errorBuilder: (_, __, ___) => Text(c.emoji, style: const TextStyle(fontSize: 24)))
                        : Text(c.emoji, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.en, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text('${c.ur}  ·  ${c.hi}', style: const TextStyle(color: C.sub, fontSize: 12)),
                      const SizedBox(height: 4),
                      FutureBuilder<AggregateQuerySnapshot>(
                        future: memesRef.where('cat', isEqualTo: c.id).count().get(),
                        builder: (_, n) => Text('${n.data?.count ?? '–'} memes', style: const TextStyle(color: C.muted, fontSize: 12)),
                      ),
                    ]),
                  ),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    InkWell(onTap: () => _move(list, i, -1), child: const Icon(Icons.keyboard_arrow_up_rounded, color: C.sub)),
                    InkWell(onTap: () => _move(list, i, 1), child: const Icon(Icons.keyboard_arrow_down_rounded, color: C.sub)),
                  ]),
                  Switch(
                    value: c.enabled,
                    onChanged: (v) => catsRef.doc(c.id).update({'enabled': v}).catchError((Object e) {
                      if (context.mounted) snack(context, errText(e), error: true);
                    }),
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

Future<void> showCatSheet(BuildContext context, {Cat? edit}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _CatSheet(edit: edit),
  );
}

class _CatSheet extends StatefulWidget {
  final Cat? edit;
  const _CatSheet({this.edit});
  @override
  State<_CatSheet> createState() => _CatSheetState();
}

class _CatSheetState extends State<_CatSheet> {
  late final _en = TextEditingController(text: widget.edit?.en ?? '');
  late final _ur = TextEditingController(text: widget.edit?.ur ?? '');
  late final _hi = TextEditingController(text: widget.edit?.hi ?? '');
  late final _emoji = TextEditingController(text: widget.edit?.emoji ?? '😂');
  late int _color = widget.edit?.color ?? kSwatches.first;
  late String _imageUrl = widget.edit?.imageUrl ?? '';
  bool _busy = false;
  double _up = 0;

  Future<void> _pickImage() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null) return;
    setState(() => _busy = true);
    try {
      final u = await Cloud.upload(File(f.path), video: false, folder: 'memzy/categories', onProgress: (p) => setState(() => _up = p));
      setState(() => _imageUrl = u.url);
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    final en = _en.text.trim();
    if (en.isEmpty) return snack(context, 'English name is required', error: true);
    setState(() => _busy = true);
    final data = {
      'en': en,
      'ur': _ur.text.trim(),
      'hi': _hi.text.trim(),
      'emoji': _emoji.text.trim().isEmpty ? '😂' : _emoji.text.trim(),
      'color': _color,
      'imageUrl': _imageUrl,
    };
    try {
      if (widget.edit != null) {
        await catsRef.doc(widget.edit!.id).update(data);
      } else {
        var id = en.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
        if (id.isEmpty) id = 'cat${DateTime.now().millisecondsSinceEpoch}';
        if ((await catsRef.doc(id).get()).exists) id = '${id}_${DateTime.now().millisecondsSinceEpoch % 10000}';
        final n = (await catsRef.count().get()).count ?? 0;
        await catsRef.doc(id).set({...data, 'asset': '', 'order': n, 'enabled': true});
      }
      if (mounted) {
        Navigator.pop(context);
        snack(context, 'Category saved');
      }
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    final c = widget.edit!;
    final n = (await memesRef.where('cat', isEqualTo: c.id).count().get()).count ?? 0;
    if (!mounted) return;
    if (n > 0) return snack(context, 'This category has $n memes. Move or delete them first, or just switch it off.', error: true);
    if (!await confirm(context, 'Delete "${c.en}"?', 'This cannot be undone.')) return;
    try {
      await catsRef.doc(c.id).delete();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, errText(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 20),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Text(widget.edit == null ? 'New category' : 'Edit category',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
            if (widget.edit != null) IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded, color: C.red)),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _en, decoration: const InputDecoration(labelText: 'Name (English)')),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: TextField(controller: _ur, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'اردو'))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: _hi, decoration: const InputDecoration(labelText: 'हिंदी'))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            SizedBox(width: 110, child: TextField(controller: _emoji, decoration: const InputDecoration(labelText: 'Emoji'))),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.ink,
                  side: const BorderSide(color: C.line),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _busy ? null : _pickImage,
                icon: _imageUrl.isNotEmpty
                    ? ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.network(_imageUrl, width: 26, height: 26))
                    : const Icon(Icons.image_outlined),
                label: Text(_busy && _up > 0 && _up < 1 ? '${(_up * 100).round()}%' : (_imageUrl.isEmpty ? '3D image (optional)' : 'Change image')),
              ),
            ),
          ]),
          const Label('Colour'),
          SwatchPicker(value: _color, onChanged: (c) => setState(() => _color = c)),
          const SizedBox(height: 22),
          BigButton('Save', icon: Icons.check_rounded, busy: _busy, onTap: _save),
        ]),
      ),
    );
  }
}
