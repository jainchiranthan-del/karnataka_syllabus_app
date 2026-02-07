// All PDFs screen removed per project configuration. The file is retained as
// a placeholder to avoid missing-import errors during incremental edits. The
// UI no longer navigates to an AllPdfsScreen.

import 'package:flutter/material.dart';

class AllPdfsScreen extends StatelessWidget {
  const AllPdfsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All PDFs (removed)')),
      body: const Center(child: Text('All PDFs view has been removed.')),
    );
  }
}
