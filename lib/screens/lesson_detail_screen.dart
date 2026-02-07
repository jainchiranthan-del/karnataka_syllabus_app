import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/all_pdfs.dart';

class LessonDetailScreen extends StatelessWidget {
  final String grade;
  final String subject;
  final String chapterTitle;
  final String chapterContent;
  final String textbookAsset; // local asset path
  final String textbookLink; // optional network pdf
  final String youtubeLink;

  const LessonDetailScreen({
    super.key,
    required this.grade,
    required this.subject,
    required this.chapterTitle,
    required this.chapterContent,
    this.textbookAsset = '',
    this.textbookLink = '',
    this.youtubeLink = '',
  });

  Future<void> _openUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<Uint8List?> _loadAssetBytes(String asset) async {
    if (asset.isEmpty) return null;
    try {
      debugPrint('Attempting to load asset: $asset');
      final data = await rootBundle.load(asset);
      final bytes = data.buffer.asUint8List();
      debugPrint('Loaded asset bytes: ${bytes.length} bytes for $asset');
      return bytes;
    } catch (_) {
      debugPrint('Failed to load asset: $asset');
      return null;
    }
  }

  // Heuristic lookup: try to find the best matching PDF from the shipped list.
  String _findBestPdfFor(String grade, String subject, String title) {
    try {
      final keywords = <String>[];
      final g = grade.toLowerCase();
      final s = subject.toLowerCase();
      final t = title.toLowerCase();

      // grade number e.g., '6' from '6th Grade' or 'Class-6'
      final gradeNumMatch = RegExp(r'([0-9]{1,2})').firstMatch(g);
      if (gradeNumMatch != null) keywords.add(gradeNumMatch.group(0)!);

      // subject keywords
      if (s.contains('math')) keywords.addAll(['math', 'maths']);
      if (s.contains('science')) keywords.add('science');
      if (s.contains('social') || s.contains('history') || s.contains('ss'))
        keywords.addAll(['social', 'social_science', 'ss']);
      if (s.contains('hindi')) keywords.add('hindi');
      if (s.contains('kannada')) keywords.add('kannada');
      if (s.contains('english')) keywords.add('english');

      // chapter title words
      keywords.addAll(
        t.split(RegExp(r'[^a-z0-9]+')).where((w) => w.length >= 3),
      );

      String best = '';
      int bestScore = 0;
      for (final asset in allPdfs) {
        final name = asset.toLowerCase();
        var score = 0;
        for (final k in keywords) {
          if (name.contains(k)) score += 1;
        }
        if (score > bestScore) {
          bestScore = score;
          best = asset;
        }
      }
      // require at least one match
      return bestScore > 0 ? best : '';
    } catch (e) {
      debugPrint('Error in _findBestPdfFor: $e');
      return '';
    }
  }

  // Build PDF viewer with proper fallback chain
  Widget _buildPdfViewer(String resolvedAsset, String textbookLink) {
    // On web: show button to open in new tab (most reliable)
    if (kIsWeb) {
      if (resolvedAsset.isNotEmpty) {
        final webUrl = Uri.base.resolve(resolvedAsset).toString();
        debugPrint('Web PDF URL: $webUrl');
        return _buildWebPdfButton(webUrl, resolvedAsset);
      }
      if (textbookLink.isNotEmpty) {
        return _buildWebPdfButton(textbookLink, 'PDF');
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'PDF not found\n\nAsset: $resolvedAsset',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    // Mobile: load from assets into memory
    return FutureBuilder<Uint8List?>(
      future: _loadAssetBytes(resolvedAsset),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final bytes = snapshot.data;
        if (bytes != null) {
          try {
            debugPrint('Rendering PDF from memory: $resolvedAsset');
            return SfPdfViewer.memory(bytes);
          } catch (e) {
            debugPrint('Error rendering PDF: $e');
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Failed to render PDF: $e'),
              ),
            );
          }
        }
        if (textbookLink.isNotEmpty) {
          return SfPdfViewer.network(textbookLink);
        }
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text('Textbook not found: $resolvedAsset'),
          ),
        );
      },
    );
  }

  // Build button to open PDF in new tab (web only)
  Widget _buildWebPdfButton(String pdfUrl, String label) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.picture_as_pdf, size: 64, color: Colors.red),
          const SizedBox(height: 24),
          Text(
            'PDF: ${label.split('/').last}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () async {
              final uri = Uri.parse(pdfUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open PDF in New Tab'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Click the button above to view the PDF.\nIf nothing happens, check your pop-up blocker.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('LessonDetailScreen textbookAsset: $textbookAsset');
    debugPrint('LessonDetailScreen textbookLink: $textbookLink');

    // If the syllabus entry doesn't specify an asset, try to find the best
    // matching PDF from the project's `allPdfs` list using grade/subject/title.
    final resolvedAsset = textbookAsset.isNotEmpty
        ? textbookAsset
        : _findBestPdfFor(grade, subject, chapterTitle);
    debugPrint('Resolved textbook asset: $resolvedAsset');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(chapterTitle),
          backgroundColor: Colors.blue,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Text'),
              Tab(text: 'Textbook'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Text(
                  chapterContent.isNotEmpty
                      ? chapterContent
                      : 'No content available yet.',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            _buildPdfViewer(resolvedAsset, textbookLink),
          ],
        ),
        floatingActionButton: youtubeLink.isNotEmpty
            ? FloatingActionButton.extended(
                onPressed: () => _openUrl(youtubeLink),
                icon: const Icon(Icons.ondemand_video),
                label: const Text('Watch Video'),
              )
            : null,
      ),
    );
  }
}
