import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DS Vault',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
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

  @override
  void initState() {
    super.initState();
    loadFiles();
  }

  Future<Directory> getVaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory(p.join(dir.path, 'vault'));
    if (!await vault.exists()) {
      await vault.create(recursive: true);
    }
    return vault;
  }

  Future<void> loadFiles() async {
    final vault = await getVaultDir();
    final list = vault.listSync().whereType<File>().toList();
    list.sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
    setState(() {
      files = list;
    });
  }

  Future<void> addFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;

    final picked = File(result.files.single.path!);
    final vault = await getVaultDir();
    final newPath = p.join(vault.path, p.basename(picked.path));
    await picked.copy(newPath);
    await loadFiles();
  }

  Future<void> deleteFile(File file) async {
    await file.delete();
    await loadFiles();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DS Vault'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: files.isEmpty
          ? const Center(child: Text('No files yet. Tap Add File.'))
          : ListView.builder(
              itemCount: files.length,
              itemBuilder: (context, index) {
                final file = files[index];
                return ListTile(
                  leading: const Icon(Icons.insert_drive_file),
                  title: Text(p.basename(file.path)),
                  onTap: () => OpenFilex.open(file.path),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => deleteFile(file),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addFile,
        icon: const Icon(Icons.add),
        label: const Text('Add File'),
      ),
    );
  }
}
