import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

typedef Validator<T> = String? Function(T? value);

class UserInputSelector<T> extends StatelessWidget {
  const UserInputSelector({
    super.key,
    this.value,
    required this.options,
    required this.label,
    this.title,
    this.hint,
    this.onChanged,
    this.validator,
    this.borderRadius = 12.0,
    this.style,
    this.dropdownColor,
    this.dropdownMaxHeight = 250,
    this.itemToString,
    this.padding = const EdgeInsets.all(16),
    this.enabled = true,
    this.autovalidateMode = AutovalidateMode.always,
    this.fontSize = 14,
    this.fontSizeTitle = 13,
    this.fontWeight = FontWeight.w600,
    this.color,
    this.maxLines = 1,
    this.titleSpacing = 6.0,
    this.showShadow = true,
  });

  final T? value;
  final List<T> options;
  final String label;
  final String? title;
  final String? hint;
  final ValueChanged<T?>? onChanged;
  final Validator<T>? validator;
  final double borderRadius;
  final TextStyle? style;
  final Color? dropdownColor;
  final double dropdownMaxHeight;
  final String Function(T)? itemToString;
  final EdgeInsetsGeometry? padding;
  final bool enabled;
  final AutovalidateMode? autovalidateMode;
  final double fontSize;
  final double fontSizeTitle;
  final FontWeight fontWeight;
  final Color? color;
  final int maxLines;
  final double titleSpacing;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = color ?? theme.textTheme.bodyMedium?.color;
    final effectiveTextStyle =
        style ??
        GoogleFonts.gabarito(
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: textColor,
        );

    final radius = BorderRadius.circular(borderRadius);
    final fillColor = enabled
        ? (theme.inputDecorationTheme.fillColor ?? theme.cardColor)
        : theme.disabledColor.withValues(alpha: 0.04);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title!.toUpperCase(),
            style: GoogleFonts.gabarito(
              fontWeight: FontWeight.w700,
              fontSize: fontSizeTitle,
              letterSpacing: 0.6,
              color: textColor?.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: titleSpacing),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: showShadow
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: hint ?? label,
              hintStyle: GoogleFonts.gabarito(
                fontSize: fontSize,
                fontWeight: FontWeight.w400,
                color: theme.hintColor.withValues(alpha: 0.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(
                  color: theme.dividerColor.withValues(alpha: 0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: theme.primaryColor, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(
                  color: theme.colorScheme.error.withValues(alpha: 0.8),
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(
                  color: theme.colorScheme.error,
                  width: 1.5,
                ),
              ),
              filled: true,
              fillColor: fillColor,
            ),
            style: effectiveTextStyle,
            dropdownColor: dropdownColor ?? theme.cardColor,
            menuMaxHeight: dropdownMaxHeight,
            icon: AnimatedRotation(
              turns: 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                Icons.expand_more_rounded,
                color: enabled
                    ? textColor?.withValues(alpha: 0.6)
                    : theme.disabledColor,
                size: 24,
              ),
            ),
            borderRadius: radius,
            elevation: 4,
            items: options.map((opt) {
              final isSelected = value == opt;
              final itemText = itemToString?.call(opt) ?? opt.toString();
              return DropdownMenuItem<T>(
                value: opt,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      if (isSelected)
                        Container(
                          width: 3,
                          height: 20,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          itemText,
                          overflow: TextOverflow.ellipsis,
                          maxLines: maxLines,
                          style: GoogleFonts.gabarito(
                            fontSize: fontSize,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? theme.primaryColor
                                : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                      if (isSelected)
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: theme.primaryColor,
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
            onChanged: enabled ? onChanged : null,
            validator: validator,
            autovalidateMode: autovalidateMode,
          ),
        ),
      ],
    );
  }
}
