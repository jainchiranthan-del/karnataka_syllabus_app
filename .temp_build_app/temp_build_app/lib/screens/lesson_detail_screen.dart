import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/pdf_web_open_html.dart' as web_pdf_open;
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
            FutureBuilder<Uint8List?>(
              future: _loadAssetBytes(resolvedAsset),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final bytes = snapshot.data;
                if (bytes != null) {
                  try {
                    debugPrint('Rendering PDF from memory for $textbookAsset');
                    // On web, use a blob+iframe-based viewer which is more reliable for large PDFs.
                    if (kIsWeb) {
                      // For large PDFs on web some viewers struggle; open in a new tab instead.
                      final url = web_pdf_open.openPdfInNewTab(bytes);
                      debugPrint('Opened PDF in new tab: $url');
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'PDF opened in a new tab. If it did not appear, check your pop-up blocker.',
                          ),
                        ),
                      );
                    }

                    // Use memory viewer on mobile/desktop
                    return SfPdfViewer.memory(bytes);
                  } catch (e, st) {
                    debugPrint('Error rendering PDF from memory: $e');
                    debugPrint('$st');
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Failed to render PDF for asset: "$textbookAsset"\nError: $e',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                }

                // If bytes couldn't be loaded, and we're running on web, try serving the
                // bundled asset through the dev server using a constructed URL.
                if (kIsWeb && resolvedAsset.isNotEmpty) {
                  try {
                    final webUrl = Uri.base.resolve(resolvedAsset).toString();
                    debugPrint('Attempting web fallback URL for PDF: $webUrl');
                    return SfPdfViewer.network(webUrl);
                  } catch (e) {
                    debugPrint('Web fallback failed: $e');
                  }
                }

                if (textbookLink.isNotEmpty) {
                  debugPrint(
                    'No asset bytes; falling back to network link: $textbookLink',
                  );
                  return SfPdfViewer.network(textbookLink);
                }
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Textbook not found as asset: "$textbookAsset"\n\nMake sure the filename matches exactly and pubspec.yaml lists assets/pdfs/ then run flutter pub get.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            ),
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
