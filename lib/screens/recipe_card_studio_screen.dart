import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/recipe.dart';
import '../theme/hearth_theme.dart';
import '../widgets/heirloom_card_view.dart';
import '../widgets/shared_widgets.dart';

class RecipeCardStudioScreen extends StatefulWidget {
  const RecipeCardStudioScreen({
    super.key,
    required this.recipe,
    required this.initialServings,
  });

  final Recipe recipe;
  final int initialServings;

  @override
  State<RecipeCardStudioScreen> createState() => _RecipeCardStudioScreenState();
}

class _RecipeCardStudioScreenState extends State<RecipeCardStudioScreen> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  CardPaperTheme _paperTheme = CardPaperTheme.linenCream;
  bool _showStory = true;
  bool _showPhoto = true;
  bool _indexCardSize = false;
  bool _isExporting = false;

  Future<void> _exportPdf() async {
    setState(() => _isExporting = true);
    try {
      final bytes = await buildHeirloomRecipePdf(
        recipe: widget.recipe,
        paperTheme: _paperTheme,
        servings: widget.initialServings,
        showStory: _showStory,
        showPhoto: _showPhoto,
        indexCardSize: _indexCardSize,
      );
      final safeName = widget.recipe.title
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      await Printing.layoutPdf(
        name: '${safeName}_recipe_card.pdf',
        onLayout: (format) async => bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportImage() async {
    setState(() => _isExporting = true);
    try {
      final boundary =
          _cardBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Card preview is not ready yet.');
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Unable to encode image.');
      }
      final pngBytes = byteData.buffer.asUint8List();
      final safeName = widget.recipe.title
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_|_$'), '');
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              pngBytes,
              mimeType: 'image/png',
              name: '${safeName}_hearth_card.png',
            ),
          ],
          text: '${widget.recipe.title} — from Hearth Family Cookbook',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Card image ready! Use Export PDF / Print if sharing is restricted on this browser.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _copyShareLink() async {
    final link = widget.recipe.toShareLink();
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Shareable recipe link copied to clipboard!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Heirloom Recipe Card'),
        actions: [
          IconButton(
            tooltip: 'Copy Shareable Link',
            icon: const Icon(Icons.link_rounded),
            onPressed: _copyShareLink,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ContentFrame(
        maxWidth: 820,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Controls card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: HearthColors.cardCream,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: HearthColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PAPER STOCK',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.4,
                          color: HearthColors.terracotta,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: CardPaperTheme.values.map((theme) {
                      final selected = _paperTheme == theme;
                      return ChoiceChip(
                        avatar: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: theme.paper,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.border, width: 1.6),
                          ),
                        ),
                        label: Text(theme.label),
                        selected: selected,
                        onSelected: (_) => setState(() => _paperTheme = theme),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: Text(
                          'Family Story',
                          style: TextStyle(
                            color: _showStory ? Colors.white : HearthColors.walnut,
                            fontWeight: _showStory ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        selected: _showStory,
                        onSelected: (v) => setState(() => _showStory = v),
                      ),
                      if (widget.recipe.imageAsset.isNotEmpty)
                        FilterChip(
                          label: Text(
                            'Dish Photo',
                            style: TextStyle(
                              color: _showPhoto ? Colors.white : HearthColors.walnut,
                              fontWeight: _showPhoto ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                          selected: _showPhoto,
                          onSelected: (v) => setState(() => _showPhoto = v),
                        ),
                      FilterChip(
                        label: Text(
                          '6×8.5" Index Card',
                          style: TextStyle(
                            color: _indexCardSize ? Colors.white : HearthColors.walnut,
                            fontWeight: _indexCardSize ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        selected: _indexCardSize,
                        onSelected: (v) => setState(() => _indexCardSize = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Live heirloom card preview wrapped in RepaintBoundary for PNG export
            RepaintBoundary(
              key: _cardBoundaryKey,
              child: HeirloomRecipeCard(
                recipe: widget.recipe,
                paperTheme: _paperTheme,
                servings: widget.initialServings,
                showStory: _showStory,
                showPhoto: _showPhoto,
                compact: _indexCardSize,
              ),
            ),
            const SizedBox(height: 22),

            // Export buttons
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _isExporting ? null : _exportPdf,
                  icon: _isExporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.picture_as_pdf_rounded, size: 19),
                  label: const Text('Print / Save PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: _isExporting ? null : _exportImage,
                  icon: const Icon(Icons.image_outlined, size: 19),
                  label: const Text('Share PNG Card'),
                ),
                OutlinedButton.icon(
                  onPressed: _copyShareLink,
                  icon: const Icon(Icons.link_rounded, size: 19),
                  label: const Text('Copy Recipe Link'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
