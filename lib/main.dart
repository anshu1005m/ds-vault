import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

void main() => runApp(const MyApp());

const bg = Color(0xFFFAF7F0);
const green = Color(0xFF3E5F4A);
const sage = Color(0xFFE3EBDD);
const cream = Color(0xFFF3EDE2);
const ink = Color(0xFF22301F);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DS Vault',
      theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: bg),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<File> files = [];
  String search = '';
  String filter = 'All Files';

  @override
  void initState() {
    super.initState();
    loadFiles();
  }

  Future<Directory> getVaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory(p.join(dir.path, 'vault'));
    if (!await vault.exists()) await vault.create(recursive: true);
    return vault;
  }

  Future<void> loadFiles() async {
    final vault = await getVaultDir();
    final list = vault.listSync().whereType<File>().toList();
    list.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    setState(() => files = list);
  }

  Future<void> addFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;
    final picked = File(result.files.single.path!);
    final vault = await getVaultDir();
    await picked.copy(p.join(vault.path, p.basename(picked.path)));
    await loadFiles();
  }

  String ext(File f) => p.extension(f.path).toLowerCase().replaceAll('.', '');
  bool isPdf(File f) => ext(f) == 'pdf';
  bool isImage(File f) => ['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext(f));
  bool isNote(File f) => !isPdf(f) && !isImage(f);

  bool matches(File f) {
    if (!p.basename(f.path).toLowerCase().contains(search.toLowerCase())) return false;
    if (filter == 'PDFs') return isPdf(f);
    if (filter == 'Images') return isImage(f);
    if (filter == 'Notes') return isNote(f);
    return true;
  }

  String sizeText(File f) {
    final kb = f.lengthSync() / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  String dateText(File f) {
    final d = f.lastModifiedSync();
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  void confirmDelete(File file) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: bg,
        title: const Text('Delete file?'),
        content: Text(p.basename(file.path)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await file.delete();
              await loadFiles();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget category(String name, IconData icon, int count, Color color) {
    final selected = filter == name;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => filter = name),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? green : Colors.transparent, width: 1.5),
          ),
          child: Column(children: [
            Icon(icon, color: green, size: 28),
            const SizedBox(height: 8),
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600, color: ink, fontSize: 13)),
            Text('$count', style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = files.where(matches).toList();
    final hour = DateTime.now().hour;
    final greet = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 54, height: 54,
                  decoration: const BoxDecoration(color: sage, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Text('DS', style: TextStyle(fontFamily: 'serif', fontSize: 22, color: green, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 14),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(greet, style: const TextStyle(color: Colors.black54)),
                  const Text('My Vault', style: TextStyle(fontFamily: 'serif', fontSize: 30, color: ink)),
                ]),
              ]),
              const SizedBox(height: 22),
              TextField(
                onChanged: (v) => setState(() => search = v),
                decoration: InputDecoration(
                  hintText: 'Search files, folders...',
                  suffixIcon: const Icon(Icons.search, color: green),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0xFFE5DED0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0xFFE5DED0))),
                ),
              ),
              const SizedBox(height: 18),
              Row(children: [
                category('All Files', Icons.folder_outlined, files.length, sage),
                category('PDFs', Icons.description_outlined, files.where(isPdf).length, cream),
                category('Images', Icons.image_outlined, files.where(isImage).length, sage),
                category('Notes', Icons.bookmark_border, files.where(isNote).length, cream),
              ]),
              const SizedBox(height: 24),
              const Text('Recent Files', style: TextStyle(fontFamily: 'serif', fontSize: 22, color: ink)),
              const SizedBox(height: 12),
              Expanded(
                child: shown.isEmpty
                    ? const Center(child: Text('No files yet.\nTap Add File below.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, height: 1.5)))
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final file = shown[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              leading: Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(color: isPdf(file) ? const Color(0xFFF7E8E2) : sage, borderRadius: BorderRadius.circular(14)),
                                child: Icon(isPdf(file) ? Icons.picture_as_pdf_outlined : isImage(file) ? Icons.image_outlined : Icons.description_outlined, color: isPdf(file) ? Colors.red.shade700 : green),
                              ),
                              title: Text(p.basename(file.path), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
                              subtitle: Text('${sizeText(file)}  •  ${dateText(file)}', style: const TextStyle(color: Colors.black45)),
                              trailing: IconButton(icon: const Icon(Icons.more_horiz, color: Colors.black45), onPressed: () => confirmDelete(file)),
                              onTap: () => OpenFilex.open(file.path),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SizedBox(
                  width: double.infinity, height: 56,
                  child: ElevatedButton.icon(
                    onPressed: addFile,
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Add File', style: TextStyle(fontSize: 17)),
                    style: ElevatedButton.styleFrom(backgroundColor: green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
