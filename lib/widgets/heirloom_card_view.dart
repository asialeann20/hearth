import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/recipe.dart';
import '../theme/hearth_theme.dart';

enum CardPaperTheme {
  linenCream(
    label: 'Linen Cream',
    paper: Color(0xFFFFFCF6),
    border: Color(0xFFB54D32),
    innerBorder: Color(0xFFD6B98C),
    accent: Color(0xFFB54D32),
    ink: Color(0xFF2B211B),
    muted: Color(0xFF6B584A),
  ),
  agedParchment(
    label: 'Parchment',
    paper: Color(0xFFF5EBDC),
    border: Color(0xFF7D5A3B),
    innerBorder: Color(0xFFC2A37E),
    accent: Color(0xFF7D5A3B),
    ink: Color(0xFF2E2218),
    muted: Color(0xFF6A5745),
  ),
  sageNote(
    label: 'Sage Note',
    paper: Color(0xFFF3F6F1),
    border: Color(0xFF566B54),
    innerBorder: Color(0xFFB2C2AE),
    accent: Color(0xFF475C45),
    ink: Color(0xFF243023),
    muted: Color(0xFF566655),
  ),
  rosewoodPress(
    label: 'Terracotta',
    paper: Color(0xFFFBF2EE),
    border: Color(0xFF8F3923),
    innerBorder: Color(0xFFD8ABA0),
    accent: Color(0xFF8F3923),
    ink: Color(0xFF331D16),
    muted: Color(0xFF785348),
  );

  const CardPaperTheme({
    required this.label,
    required this.paper,
    required this.border,
    required this.innerBorder,
    required this.accent,
    required this.ink,
    required this.muted,
  });

  final String label;
  final Color paper;
  final Color border;
  final Color innerBorder;
  final Color accent;
  final Color ink;
  final Color muted;
}

/// Print-ready double-bordered heirloom recipe card widget.
class HeirloomRecipeCard extends StatelessWidget {
  const HeirloomRecipeCard({
    super.key,
    required this.recipe,
    required this.paperTheme,
    required this.servings,
    this.showStory = true,
    this.showPhoto = true,
    this.compact = false,
  });

  final Recipe recipe;
  final CardPaperTheme paperTheme;
  final int servings;
  final bool showStory;
  final bool showPhoto;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scale = servings / recipe.baseServings;
    return Container(
      decoration: BoxDecoration(
        color: paperTheme.paper,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3A281A).withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: EdgeInsets.all(compact ? 10 : 14),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: paperTheme.border, width: 1.5),
          borderRadius: BorderRadius.circular(6),
        ),
        padding: const EdgeInsets.all(5),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: paperTheme.innerBorder, width: 0.9),
            borderRadius: BorderRadius.circular(4),
          ),
          padding: EdgeInsets.fromLTRB(
            compact ? 14 : 22,
            compact ? 14 : 20,
            compact ? 14 : 22,
            compact ? 14 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Monogram crest & kicker
              Center(
                child: Text(
                  'FROM THE FAMILY ARCHIVE  •  ${recipe.category.toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: paperTheme.accent,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                recipe.title,
                textAlign: TextAlign.center,
                style: HearthTheme.serifDisplay(
                  fontSize: compact ? 22 : 26,
                  color: paperTheme.ink,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                recipe.attributionLine,
                textAlign: TextAlign.center,
                style: HearthTheme.storyStyle(
                  fontSize: 12.5,
                  color: paperTheme.muted,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _metaItem('SERVES', '$servings', paperTheme),
                  _dot(paperTheme),
                  _metaItem('PREP', formatMinutes(recipe.prepMinutes), paperTheme),
                  _dot(paperTheme),
                  _metaItem('COOK', formatMinutes(recipe.cookMinutes), paperTheme),
                ],
              ),
              if (showPhoto && recipe.imageAsset.isNotEmpty) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.asset(recipe.imageAsset, fit: BoxFit.cover),
                  ),
                ),
              ],
              if (showStory && recipe.story.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: paperTheme.innerBorder),
                      bottom: BorderSide(color: paperTheme.innerBorder),
                    ),
                  ),
                  child: Text(
                    '"${recipe.story}"',
                    textAlign: TextAlign.center,
                    style: HearthTheme.storyStyle(
                      fontSize: 12.5,
                      color: paperTheme.muted,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // Two-column layout when not compact
              LayoutBuilder(
                builder: (context, constraints) {
                  final useTwoCol = !compact && constraints.maxWidth > 420;
                  final ingredientsCol = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeading('INGREDIENTS', paperTheme),
                      const SizedBox(height: 8),
                      for (final ing in recipe.ingredients)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 5, right: 6),
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: paperTheme.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  ing.formatted(scale: scale),
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: paperTheme.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );

                  final directionsCol = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeading('DIRECTIONS', paperTheme),
                      const SizedBox(height: 8),
                      for (var i = 0; i < recipe.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. ',
                                style: HearthTheme.serifDisplay(
                                  fontSize: 12.5,
                                  color: paperTheme.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  recipe.steps[i].title.isNotEmpty
                                      ? '${recipe.steps[i].title} — ${recipe.steps[i].instruction}'
                                      : recipe.steps[i].instruction,
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    height: 1.42,
                                    color: paperTheme.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );

                  if (useTwoCol) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: ingredientsCol),
                        Container(
                          width: 0.8,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: paperTheme.innerBorder,
                        ),
                        Expanded(flex: 7, child: directionsCol),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ingredientsCol,
                      const SizedBox(height: 14),
                      Divider(color: paperTheme.innerBorder),
                      const SizedBox(height: 14),
                      directionsCol,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              Divider(color: paperTheme.innerBorder, height: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hearth Family Cookbook',
                    style: HearthTheme.storyStyle(
                      fontSize: 10.5,
                      color: paperTheme.muted,
                    ),
                  ),
                  Text(
                    recipe.occasionTags.take(2).join(' • '),
                    style: TextStyle(
                      fontSize: 10,
                      color: paperTheme.accent,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeading(String text, CardPaperTheme theme) {
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.innerBorder, width: 0.9)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: theme.accent,
        ),
      ),
    );
  }

  Widget _metaItem(String label, String value, CardPaperTheme theme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: theme.muted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: HearthTheme.serifDisplay(
            fontSize: 13.5,
            color: theme.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _dot(CardPaperTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        width: 3.5,
        height: 3.5,
        decoration: BoxDecoration(color: theme.innerBorder, shape: BoxShape.circle),
      ),
    );
  }
}

/// Builds a print-ready heirloom PDF document for a recipe.
Future<Uint8List> buildHeirloomRecipePdf({
  required Recipe recipe,
  required CardPaperTheme paperTheme,
  required int servings,
  required bool showStory,
  required bool showPhoto,
  bool indexCardSize = false,
}) async {
  final doc = pw.Document();
  final scale = servings / recipe.baseServings;

  final bgPdf = PdfColor.fromInt(paperTheme.paper.toARGB32());
  final borderPdf = PdfColor.fromInt(paperTheme.border.toARGB32());
  final innerBorderPdf = PdfColor.fromInt(paperTheme.innerBorder.toARGB32());
  final accentPdf = PdfColor.fromInt(paperTheme.accent.toARGB32());
  final inkPdf = PdfColor.fromInt(paperTheme.ink.toARGB32());
  final mutedPdf = PdfColor.fromInt(paperTheme.muted.toARGB32());

  pw.ImageProvider? photo;
  if (showPhoto && recipe.imageAsset.isNotEmpty) {
    try {
      final data = await rootBundle.load(recipe.imageAsset);
      photo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      photo = null;
    }
  }

  final format = indexCardSize
      ? const PdfPageFormat(6 * PdfPageFormat.inch, 8.5 * PdfPageFormat.inch, marginAll: 18)
      : PdfPageFormat.letter.copyWith(marginTop: 28, marginBottom: 28, marginLeft: 32, marginRight: 32);

  doc.addPage(
    pw.Page(
      pageFormat: format,
      build: (context) {
        return pw.Container(
          color: bgPdf,
          padding: const pw.EdgeInsets.all(10),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderPdf, width: 1.5),
            ),
            padding: const pw.EdgeInsets.all(4),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: innerBorderPdf, width: 0.8),
              ),
              padding: const pw.EdgeInsets.all(18),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Text(
                    'FROM THE FAMILY ARCHIVE  •  ${recipe.category.toUpperCase()}',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      letterSpacing: 1.5,
                      color: accentPdf,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    recipe.title,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: indexCardSize ? 19 : 25,
                      font: pw.Font.timesBold(),
                      color: inkPdf,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    recipe.attributionLine,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      font: pw.Font.timesItalic(),
                      color: mutedPdf,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text(
                        'Serves $servings   •   Prep ${formatMinutes(recipe.prepMinutes)}   •   Cook ${formatMinutes(recipe.cookMinutes)}',
                        style: pw.TextStyle(fontSize: 9.5, color: inkPdf),
                      ),
                    ],
                  ),
                  if (photo != null) ...[
                    pw.SizedBox(height: 12),
                    pw.Center(
                      child: pw.Container(
                        height: indexCardSize ? 115 : 185,
                        width: double.infinity,
                        child: pw.Image(photo, fit: pw.BoxFit.cover),
                      ),
                    ),
                  ],
                  if (showStory && recipe.story.isNotEmpty) ...[
                    pw.SizedBox(height: 10),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(vertical: 7, horizontal: 10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border(
                          top: pw.BorderSide(color: innerBorderPdf),
                          bottom: pw.BorderSide(color: innerBorderPdf),
                        ),
                      ),
                      child: pw.Text(
                        '"${recipe.story}"',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          font: pw.Font.timesItalic(),
                          color: mutedPdf,
                          lineSpacing: 2,
                        ),
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 12),
                  pw.Expanded(
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          flex: 5,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'INGREDIENTS',
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  fontWeight: pw.FontWeight.bold,
                                  letterSpacing: 1.3,
                                  color: accentPdf,
                                ),
                              ),
                              pw.Divider(color: innerBorderPdf, height: 6),
                              pw.SizedBox(height: 3),
                              for (final ing in recipe.ingredients)
                                pw.Padding(
                                  padding: const pw.EdgeInsets.only(bottom: 3.5),
                                  child: pw.Text(
                                    '• ${ing.formatted(scale: scale)}',
                                    style: pw.TextStyle(
                                      fontSize: indexCardSize ? 8.2 : 9.5,
                                      color: inkPdf,
                                      lineSpacing: 1.5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        pw.SizedBox(width: 14),
                        pw.Expanded(
                          flex: 7,
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'DIRECTIONS',
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  fontWeight: pw.FontWeight.bold,
                                  letterSpacing: 1.3,
                                  color: accentPdf,
                                ),
                              ),
                              pw.Divider(color: innerBorderPdf, height: 6),
                              pw.SizedBox(height: 3),
                              for (var i = 0; i < recipe.steps.length; i++)
                                pw.Padding(
                                  padding: const pw.EdgeInsets.only(bottom: 5),
                                  child: pw.Text(
                                    '${i + 1}. ${recipe.steps[i].title.isNotEmpty ? "${recipe.steps[i].title} — " : ""}${recipe.steps[i].instruction}',
                                    style: pw.TextStyle(
                                      fontSize: indexCardSize ? 8 : 9.3,
                                      color: inkPdf,
                                      lineSpacing: 1.6,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Divider(color: innerBorderPdf, height: 10),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Hearth Family Cookbook',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          font: pw.Font.timesItalic(),
                          color: mutedPdf,
                        ),
                      ),
                      pw.Text(
                        recipe.occasionTags.take(2).join('  •  '),
                        style: pw.TextStyle(fontSize: 8, color: accentPdf),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  return doc.save();
}
