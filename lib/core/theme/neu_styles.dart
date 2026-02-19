import 'package:flutter/material.dart';

class NeuStyles {
  static const Color backgroundColor = Color(0xFFE0E5EC);
  static const Color lightShadow = Color(0xFFFFFFFF);
  static const Color darkShadow = Color(0xFFA3B1C6);
  
  static BoxDecoration convex({
    Color? backgroundColor,
    double radius = 16,
    double blurRadius = 8,
    double offset = 4,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: lightShadow,
          offset: Offset(-offset, -offset),
          blurRadius: blurRadius,
        ),
        BoxShadow(
          color: darkShadow,
          offset: Offset(offset, offset),
          blurRadius: blurRadius,
        ),
      ],
    );
  }

  static BoxDecoration concave({
    Color? backgroundColor,
    double radius = 16,
    double blurRadius = 8,
    double offset = 4,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: darkShadow,
          offset: Offset(-offset, -offset),
          blurRadius: blurRadius,
        ),
        BoxShadow(
          color: lightShadow,
          offset: Offset(offset, offset),
          blurRadius: blurRadius,
        ),
      ],
    );
  }

  static BoxDecoration pressed({
    Color? backgroundColor,
    double radius = 16,
    double blurRadius = 8,
    double offset = 2,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: darkShadow.withValues(alpha: 0.5),
          offset: Offset(offset, offset),
          blurRadius: blurRadius,
          spreadRadius: 1,
        ),
        BoxShadow(
          color: lightShadow.withValues(alpha: 0.5),
          offset: Offset(-offset, -offset),
          blurRadius: blurRadius,
          spreadRadius: 1,
        ),
      ],
    );
  }

  static BoxDecoration flat({
    Color? backgroundColor,
    double radius = 16,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
    );
  }

  static BoxDecoration circle({
    Color? backgroundColor,
    double blurRadius = 8,
    double offset = 4,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: lightShadow,
          offset: Offset(-offset, -offset),
          blurRadius: blurRadius,
        ),
        BoxShadow(
          color: darkShadow,
          offset: Offset(offset, offset),
          blurRadius: blurRadius,
        ),
      ],
    );
  }

  static BoxDecoration card({
    Color? backgroundColor,
    double radius = 20,
    double blurRadius = 10,
    double offset = 5,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration button({
    Color? backgroundColor,
    double radius = 12,
    double blurRadius = 6,
    double offset = 3,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration input({
    Color? backgroundColor,
    double radius = 12,
    double blurRadius = 6,
    double offset = 3,
  }) {
    return concave(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration iconButton({
    Color? backgroundColor,
    double radius = 14,
    double blurRadius = 5,
    double offset = 3,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration chip({
    Color? backgroundColor,
    double radius = 20,
    double blurRadius = 4,
    double offset = 2,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration listItem({
    Color? backgroundColor,
    double radius = 16,
    double blurRadius = 6,
    double offset = 3,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration bottomNav({
    Color? backgroundColor,
    double radius = 0,
    double blurRadius = 10,
    double offset = 5,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      boxShadow: [
        BoxShadow(
          color: darkShadow,
          offset: Offset(0, -offset),
          blurRadius: blurRadius,
        ),
      ],
    );
  }

  static BoxDecoration appBar({
    Color? backgroundColor,
    double blurRadius = 10,
    double offset = 5,
  }) {
    final bg = backgroundColor ?? NeuStyles.backgroundColor;
    return BoxDecoration(
      color: bg,
      boxShadow: [
        BoxShadow(
          color: darkShadow,
          offset: Offset(0, offset),
          blurRadius: blurRadius,
        ),
      ],
    );
  }

  static BoxDecoration floatingButton({
    Color? backgroundColor,
    double radius = 28,
    double blurRadius = 8,
    double offset = 5,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration tab({
    Color? backgroundColor,
    double radius = 10,
    double blurRadius = 5,
    double offset = 3,
  }) {
    return convex(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }

  static BoxDecoration tabSelected({
    Color? backgroundColor,
    double radius = 10,
    double blurRadius = 5,
    double offset = 2,
  }) {
    return pressed(
      backgroundColor: backgroundColor,
      radius: radius,
      blurRadius: blurRadius,
      offset: offset,
    );
  }
}

class NeuContainer extends StatelessWidget {
  final Widget child;
  final BoxDecoration? decoration;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;

  const NeuContainer({
    super.key,
    required this.child,
    this.decoration,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.alignment,
  });

  factory NeuContainer.convex({
    Key? key,
    required Widget child,
    Color? backgroundColor,
    double radius = 16,
    double blurRadius = 8,
    double offset = 4,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    double? width,
    double? height,
    AlignmentGeometry? alignment,
  }) {
    return NeuContainer(
      key: key,
      decoration: NeuStyles.convex(
        backgroundColor: backgroundColor,
        radius: radius,
        blurRadius: blurRadius,
        offset: offset,
      ),
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      alignment: alignment,
      child: child,
    );
  }

  factory NeuContainer.concave({
    Key? key,
    required Widget child,
    Color? backgroundColor,
    double radius = 16,
    double blurRadius = 8,
    double offset = 4,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    double? width,
    double? height,
    AlignmentGeometry? alignment,
  }) {
    return NeuContainer(
      key: key,
      decoration: NeuStyles.concave(
        backgroundColor: backgroundColor,
        radius: radius,
        blurRadius: blurRadius,
        offset: offset,
      ),
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      alignment: alignment,
      child: child,
    );
  }

  factory NeuContainer.card({
    Key? key,
    required Widget child,
    Color? backgroundColor,
    double radius = 20,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    double? width,
    double? height,
  }) {
    return NeuContainer(
      key: key,
      decoration: NeuStyles.card(
        backgroundColor: backgroundColor,
        radius: radius,
      ),
      padding: padding ?? const EdgeInsets.all(16),
      margin: margin,
      width: width,
      height: height,
      child: child,
    );
  }

  factory NeuContainer.button({
    Key? key,
    required Widget child,
    Color? backgroundColor,
    double radius = 12,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    double? width,
    double? height,
  }) {
    return NeuContainer(
      key: key,
      decoration: NeuStyles.button(
        backgroundColor: backgroundColor,
        radius: radius,
      ),
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      margin: margin,
      width: width,
      height: height,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: decoration,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      alignment: alignment,
      child: child,
    );
  }
}

class NeuButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Color? backgroundColor;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool isPressed;

  const NeuButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.backgroundColor,
    this.radius = 12,
    this.padding,
    this.isPressed = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        decoration: isPressed
            ? NeuStyles.pressed(backgroundColor: backgroundColor, radius: radius)
            : NeuStyles.button(backgroundColor: backgroundColor, radius: radius),
        padding: padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: child,
      ),
    );
  }
}

class NeuIconButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final Color? iconColor;
  final Color? backgroundColor;
  final double size;
  final double iconSize;

  const NeuIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.iconColor,
    this.backgroundColor,
    this.size = 48,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: NeuStyles.iconButton(backgroundColor: backgroundColor),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }
}

class NeuTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int? maxLines;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  final Color? backgroundColor;

  const NeuTextField({
    super.key,
    this.controller,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: NeuStyles.input(backgroundColor: backgroundColor),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        maxLines: maxLines,
        onChanged: onChanged,
        onTap: onTap,
        readOnly: readOnly,
        decoration: InputDecoration(
          hintText: hintText,
          labelText: labelText,
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}

class NeuCard extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const NeuCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.radius = 20,
    this.padding,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: NeuStyles.card(
          backgroundColor: backgroundColor,
          radius: radius,
        ),
        padding: padding ?? const EdgeInsets.all(16),
        margin: margin,
        child: child,
      ),
    );
  }
}

class NeuChip extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final bool selected;
  final VoidCallback? onTap;

  const NeuChip({
    super.key,
    required this.child,
    this.backgroundColor,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: selected
            ? NeuStyles.pressed(backgroundColor: backgroundColor, radius: 20)
            : NeuStyles.chip(backgroundColor: backgroundColor),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: child,
      ),
    );
  }
}
