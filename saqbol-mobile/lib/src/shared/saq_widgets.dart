import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/strings.dart';
import 'app_theme.dart';
import 'saq_icons.dart';

/// White card of the design: 1 px border/card edge, radius 16 and a soft
/// shadow in the light theme. With [onTap] the whole card is one button.
class SaqCard extends StatelessWidget {
  const SaqCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.l),
    this.color,
    this.borderColor,
    this.radius = Radii.card,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  /// Defaults to border/card; pass [Colors.transparent] for no edge.
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: borderColor == Colors.transparent ? BorderSide.none : BorderSide(color: borderColor ?? c.borderCard),
    );
    final hasEdge = borderColor != Colors.transparent;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: hasEdge ? c.cardShadow : const [],
      ),
      child: Material(
        color: color ?? c.surfaceCard,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

enum SaqButtonKind { primary, outline, danger }

/// The three buttons of the design: primary (brand, 56), outline (brand edge
/// 1.5, 48) and danger (scam, 56). [height] gives the call screens their 64
/// and 72 pt variants.
class SaqButton extends StatelessWidget {
  const SaqButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = SaqButtonKind.primary,
    this.icon,
    this.height,
    this.loading = false,
    this.expand = true,
    this.textStyle,
    this.radius,
    this.borderWidth,
  });

  final String label;
  final VoidCallback? onPressed;
  final SaqButtonKind kind;
  final IconData? icon;
  final double? height;
  final bool loading;

  /// Full width (the default) or as wide as the label.
  final bool expand;
  final TextStyle? textStyle;
  final double? radius;
  final double? borderWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final h = height ?? (kind == SaqButtonKind.outline ? kButtonSecondaryHeight : kButtonHeight);
    final r = radius ?? (h <= kButtonSecondaryHeight ? Radii.small : (h >= kButtonAlertHeight ? Radii.tile : Radii.card));
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    final size = Size(expand ? double.infinity : 0, h);
    final foreground = switch (kind) {
      SaqButtonKind.primary => c.onBrand,
      SaqButtonKind.outline => c.brand,
      SaqButtonKind.danger => c.onVerdict,
    };

    final Widget content = loading
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: foreground))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: h >= kButtonStopHeight ? 28 : 22), const SizedBox(width: 10)],
              // One line; shrinks rather than breaking a word on a narrow phone.
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, textAlign: TextAlign.center))),
            ],
          );
    final pressed = loading ? null : onPressed;

    return switch (kind) {
      SaqButtonKind.outline => OutlinedButton(
          onPressed: pressed,
          style: OutlinedButton.styleFrom(
            minimumSize: size,
            shape: shape,
            padding: const EdgeInsets.symmetric(horizontal: Gap.s),
            textStyle: textStyle,
            side: BorderSide(color: pressed == null ? c.borderField : c.brand, width: borderWidth ?? 1.5),
          ),
          child: content,
        ),
      SaqButtonKind.primary => FilledButton(
          onPressed: pressed,
          style: FilledButton.styleFrom(minimumSize: size, shape: shape, textStyle: textStyle),
          child: content,
        ),
      SaqButtonKind.danger => FilledButton(
          onPressed: pressed,
          style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(size),
            shape: WidgetStatePropertyAll(shape),
            textStyle: textStyle == null ? null : WidgetStatePropertyAll(textStyle),
            backgroundColor: WidgetStatePropertyAll(c.scam),
            foregroundColor: WidgetStatePropertyAll(c.onVerdict),
            overlayColor: WidgetStatePropertyAll(c.onVerdict.withValues(alpha: 0.12)),
          ),
          child: content,
        ),
    };
  }
}

/// Text that wraps at spaces like any other, but when one word alone is wider
/// than the line (large text on a 320 pt phone) it gets just small enough to
/// fit, instead of being broken in the middle («Просканирова / ть»).
class WordSafeText extends StatelessWidget {
  const WordSafeText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(this.style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      if (!constraints.hasBoundedWidth) return Text(text, style: style);
      var widest = 0.0;
      for (final word in text.split(RegExp(r'\s+'))) {
        if (word.isEmpty) continue;
        final painter = TextPainter(text: TextSpan(text: word, style: style), textDirection: direction, textScaler: scaler)
          ..layout();
        widest = math.max(widest, painter.width);
        painter.dispose();
      }
      if (widest <= constraints.maxWidth) return Text(text, style: style);
      final size = style.fontSize ?? 14;
      final factor = scaler.scale(size) / size * constraints.maxWidth / widest * 0.98;
      return Text(text, style: style, textScaler: TextScaler.linear(factor));
    });
  }
}

/// An icon in a filled circle: 44 on Home tiles, 40 in lists and settings.
class IconCircle extends StatelessWidget {
  const IconCircle({
    super.key,
    required this.icon,
    required this.background,
    required this.color,
    this.size = 44,
    this.iconSize = 24,
  });

  final IconData icon;
  final Color background;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

/// The 28/800 screen title, optionally with a line of secondary text.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: text.title)),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: text.body.copyWith(color: context.saq.textSecondary)),
        ],
      ],
    );
  }
}

/// Small bold secondary label above a group: «Защита», «Сегодня», «За 7 дней».
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(label, style: Theme.of(context).textTheme.smallBold.copyWith(color: context.saq.textSecondary)),
    );
  }
}

/// «Вердикт выносит ИИ автоматически, он может ошибаться» (NFR-11): under every
/// verdict, in the history details and on the call alert.
class AiNote extends ConsumerWidget {
  const AiNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.saq;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(SaqIcons.info, size: 18, color: c.textSecondary),
        ),
        const SizedBox(width: Gap.s),
        Expanded(
          child: Text(
            ref.watch(stringsProvider).aiNote,
            style: Theme.of(context).textTheme.small.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// A tinted box with an icon and text: the iPhone status on Home and the
/// copying hint on the check screen.
class InfoBox extends StatelessWidget {
  const InfoBox({super.key, required this.icon, required this.child, this.title});

  final IconData icon;
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final iconWidget = Icon(icon, color: c.brand, size: 22);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.brandTint, borderRadius: BorderRadius.circular(Radii.card)),
      child: title == null
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.only(top: 1), child: iconWidget),
                const SizedBox(width: 10),
                Expanded(child: DefaultTextStyle.merge(style: text.small, child: child)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    iconWidget,
                    const SizedBox(width: Gap.s),
                    Expanded(child: Text(title!, style: text.bodyBold)),
                  ],
                ),
                const SizedBox(height: 6),
                DefaultTextStyle.merge(style: text.small, child: child),
              ],
            ),
    );
  }
}

/// Square 26 pt checkbox with its label; the whole row is the touch target.
class SaqCheckbox extends StatelessWidget {
  const SaqCheckbox({super.key, required this.value, required this.onChanged, required this.label});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    return Semantics(
      checked: value,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(Radii.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinTapTarget),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: value ? c.brand : c.surfaceCard,
                  borderRadius: BorderRadius.circular(7),
                  border: value ? null : Border.all(color: c.borderField, width: 1.5),
                ),
                child: value ? Icon(SaqIcons.check, size: 18, color: c.onBrand) : null,
              ),
              const SizedBox(width: Gap.m),
              Expanded(child: Text(label, style: Theme.of(context).textTheme.body)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented control of the design: options on a card with a 1 px edge, the
/// chosen one on brand/tint in bold brand text.
class SaqSegmented<T> extends StatelessWidget {
  const SaqSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.expand = false,
    this.background,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// Stretch the options over the full width instead of hugging the labels.
  final bool expand;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);

    Widget segment((T, String) option, TextScaler labelScaler) {
      final (value, label) = option;
      final on = value == selected;
      final child = Semantics(
        button: true,
        selected: on,
        child: Material(
          color: on ? c.brandTint : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onChanged(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 38),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: expand ? 6 : 12, vertical: 8),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    textScaler: labelScaler,
                    style: text.smallBold.copyWith(color: on ? c.brand : c.textSecondary),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return expand ? Expanded(child: child) : child;
    }

    Widget bar(TextScaler labelScaler) => Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: background ?? c.surfaceCard,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: c.borderCard),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 2),
                segment(options[i], labelScaler),
              ],
            ],
          ),
        );

    if (!expand) return bar(scaler);
    // Equal parts: on a narrow phone with large text every label shrinks by
    // the same amount, just enough for the longest one, instead of being cut.
    return LayoutBuilder(builder: (context, constraints) {
      final slot = (constraints.maxWidth - 8 - 2 * (options.length - 1)) / options.length - 12;
      var fit = 1.0;
      for (final (_, label) in options) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: text.smallBold),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        if (painter.width > slot) fit = math.min(fit, slot / painter.width);
        painter.dispose();
      }
      final size = text.smallBold.fontSize ?? 15;
      return bar(fit < 1 ? TextScaler.linear(scaler.scale(size) / size * fit * 0.98) : scaler);
    });
  }
}

/// A scrolling screen whose last block ([bottom], e.g. the main button) sits
/// at the bottom when the content is short and follows it when it is long
/// (large text, small phones). Only [bottom] is measured to fill the rest of
/// the screen, so the content never depends on intrinsic sizes.
class ScrollWithBottom extends StatelessWidget {
  const ScrollWithBottom({
    super.key,
    required this.items,
    this.bottom,
    this.padding = const EdgeInsets.fromLTRB(Gap.screen, Gap.m, Gap.screen, Gap.xl),
    this.gap = Gap.screen,
    this.physics,
  });

  final List<Widget> items;
  final Widget? bottom;
  final EdgeInsets padding;
  final double gap;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: physics,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(padding.left, padding.top, padding.right, 0),
          sliver: SliverList.list(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) SizedBox(height: gap),
                items[i],
              ],
            ],
          ),
        ),
        if (bottom != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(padding.left, gap, padding.right, padding.bottom),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [bottom!],
              ),
            ),
          )
        else
          SliverToBoxAdapter(child: SizedBox(height: padding.bottom)),
      ],
    );
  }
}
