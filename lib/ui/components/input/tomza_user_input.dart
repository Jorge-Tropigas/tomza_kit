import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:google_fonts/google_fonts.dart';

class UserInput extends StatefulWidget {
  const UserInput({
    super.key,
    required this.title,
    this.label,
    this.hint,
    this.controller,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.enabled,
    this.prefixIcon,
    this.suffixIcon,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 12.0,
    this.autovalidateMode = AutovalidateMode.always,
    this.fontSize = 14,
    this.fontSizeTitle = 13,
    this.fontWeight = FontWeight.w500,
    this.color,
    this.showShadow = true,
    this.titleSpacing = 6.0,
  });

  final String title;
  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final void Function(String)? onChanged;
  final int? maxLines;
  final int? maxLength;
  final bool? enabled;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final AutovalidateMode? autovalidateMode;
  final double fontSize;
  final double fontSizeTitle;
  final FontWeight fontWeight;
  final Color? color;
  final bool showShadow;
  final double titleSpacing;

  @override
  State<UserInput> createState() => _UserInputState();
}

class _UserInputState extends State<UserInput> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final isPasswordField = widget.obscureText;
    final theme = Theme.of(context);
    final textColor = widget.color ?? theme.textTheme.bodyMedium?.color;
    final radius = BorderRadius.circular(widget.borderRadius);
    final fillColor = (widget.enabled ?? true)
        ? (theme.inputDecorationTheme.fillColor ?? theme.cardColor)
        : theme.disabledColor.withValues(alpha: 0.04);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title.toUpperCase(),
          style: GoogleFonts.gabarito(
            fontWeight: FontWeight.w700,
            fontSize: widget.fontSizeTitle,
            letterSpacing: 0.6,
            color: textColor?.withValues(alpha: 0.7),
          ),
        ),
        SizedBox(height: widget.titleSpacing),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: widget.showShadow
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: TextFormField(
            controller: widget.controller,
            validator: widget.validator,
            autovalidateMode: widget.autovalidateMode,
            obscureText: _obscure,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.inputFormatters,
            onChanged: widget.onChanged,
            maxLines: widget.maxLines,
            maxLength: widget.maxLength,
            enabled: widget.enabled,
            decoration: InputDecoration(
              hintText: widget.hint ?? widget.label,
              hintStyle: GoogleFonts.gabarito(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w400,
                color: theme.hintColor.withValues(alpha: 0.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              prefixIcon: widget.prefixIcon,
              suffixIcon: isPasswordField
                  ? IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: textColor?.withValues(alpha: 0.5),
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscure = !_obscure;
                        });
                      },
                    )
                  : widget.suffixIcon,
              filled: true,
              fillColor: fillColor,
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
                borderSide: BorderSide(
                  color: theme.primaryColor,
                  width: 1.5,
                ),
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
            ),
            style: GoogleFonts.gabarito(
              color: textColor,
              fontSize: widget.fontSize,
              fontWeight: widget.fontWeight,
            ),
          ),
        ),
      ],
    );
  }
}
