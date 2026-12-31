import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../theme/hearth_theme.dart';

/// Displays a cloud URL, inline data URI, bundled photo, or warm monogram tile.
class RecipePhoto extends StatelessWidget {
  const RecipePhoto({
    super.key,
    required this.imageAsset,
    required this.title,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  final String imageAsset;
  final String title;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (imageAsset.startsWith('http://') || imageAsset.startsWith('https://')) {
      child = Image.network(
        imageAsset,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, img, progress) =>
            progress == null ? img : _WarmPlaceholder(title: title),
        errorBuilder: (context, error, stackTrace) => _WarmPlaceholder(title: title),
      );
    } else if (imageAsset.startsWith('data:image/')) {
      try {
        final commaIdx = imageAsset.indexOf(',');
        final bytes = base64Decode(
          commaIdx >= 0 ? imageAsset.substring(commaIdx + 1) : imageAsset,
        );
        child = Image.memory(
          bytes,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) => _WarmPlaceholder(title: title),
        );
      } catch (_) {
        child = _WarmPlaceholder(title: title);
      }
    } else if (imageAsset.isNotEmpty) {
      child = Image.asset(
        imageAsset,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => _WarmPlaceholder(title: title),
      );
    } else {
      child = _WarmPlaceholder(title: title);
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }
}

class _WarmPlaceholder extends StatelessWidget {
  const _WarmPlaceholder({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final initial = title.trim().isNotEmpty ? title.trim()[0].toUpperCase() : 'K';
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [HearthColors.parchment, HearthColors.warmSand],
        ),
      ),
      child: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: HearthColors.terracotta.withValues(alpha: 0.35),
              width: 1.5,
            ),
            color: HearthColors.cardCream.withValues(alpha: 0.7),
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: HearthTheme.serifDisplay(
              fontSize: 28,
              color: HearthColors.terracotta,
            ),
          ),
        ),
      ),
    );
  }
}

class TagPill extends StatelessWidget {
  const TagPill({
    super.key,
    required this.label,
    this.background = HearthColors.parchment,
    this.foreground = HearthColors.walnut,
    this.borderColor,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3.5 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(HearthRadii.pill),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 11 : 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              color: foreground,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 15,
    this.color = HearthColors.antiqueGold,
  });

  final double rating;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final filled = rating >= index + 0.75;
        final half = !filled && rating >= index + 0.25;
        return Icon(
          filled
              ? Icons.star_rounded
              : half
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          size: size,
          color: filled || half ? color : HearthColors.divider,
        );
      }),
    );
  }
}

class EditorialDivider extends StatelessWidget {
  const EditorialDivider({
    super.key,
    this.symbol = '✦',
    this.color = HearthColors.antiqueGold,
    this.verticalPadding = 16,
  });

  final String symbol;
  final Color color;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: HearthColors.divider)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              symbol,
              style: TextStyle(fontSize: 12, color: color, height: 1),
            ),
          ),
          Expanded(child: Container(height: 1, color: HearthColors.divider)),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.headlineMedium),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(subtitle!, style: textTheme.bodySmall),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class ContributorAvatar extends StatelessWidget {
  const ContributorAvatar({
    super.key,
    required this.name,
    this.radius = 18,
    this.background = HearthColors.terracottaTint,
    this.foreground = HearthColors.terracottaDark,
  });

  final String name;
  final double radius;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final words = name
        .replaceAll(RegExp(r'[^A-Za-z0-9\s]'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final initials = words.isEmpty
        ? 'F'
        : words.length == 1
            ? words.first[0].toUpperCase()
            : '${words.first[0]}${words.last[0]}'.toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      child: Text(
        initials,
        style: HearthTheme.serifDisplay(
          fontSize: radius * 0.78,
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Constrains wide desktop/tablet screens while remaining edge-to-edge on mobile.
class ContentFrame extends StatelessWidget {
  const ContentFrame({
    super.key,
    required this.child,
    this.maxWidth = 1040,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
