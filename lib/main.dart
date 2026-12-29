import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DS Vault',
      theme: ThemeData.dark(useMaterial3: true),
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

  @override
  void initState() {
    super.initState();
    loadFiles();
  }

  Future<Directory> vaultDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final vault = Directory(p.join(dir.path, 'vault'));
    if (!await vault.exists()) await vault.create(recursive: true);
    return vault;
  }

  Future<void> loadFiles() async {
    final dir = await vaultDir();
    final list = dir.listSync().whereType<File>().toList();
    list.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    setState(() => files = list);
  }

  Future<void> addFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;
    final picked = File(result.files.single.path!);
    final dir = await vaultDir();
    await picked.copy(p.join(dir.path, p.basename(picked.path)));
    loadFiles();
  }

  IconData iconFor(String name) {
    name = name.toLowerCase();
    if (name.endsWith('.pdf')) return Icons.picture_as_pdf;
    if (name.endsWith('.csv') || name.endsWith('.xlsx')) return Icons.table_chart;
    if (name.endsWith('.py') || name.endsWith('.ipynb')) return Icons.code;
    if (name.endsWith('.png') || name.endsWith('.jpg')) return Icons.image;
    return Icons.insert_drive_file;
  }

  @override
  Widget build(BuildContext context) {
    final shown = files.where((f) => p.basename(f.path).toLowerCase().contains(search.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('DS Vault')),
      floatingActionButton: FloatingActionButton.extended(
  onPressed: addFile,
  icon: Icon(Icons.add),
  label: Text('Add File'),
);
