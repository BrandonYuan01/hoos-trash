import 'package:flutter/material.dart';

class GreenHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const GreenHeaderBar({
    super.key,
    required this.title,
    this.onClose,
    this.onSave,
    this.showClose = false,
    this.showSave = false,
    this.backgroundColor = Colors.white,
    this.linkColor = const Color(0XFF759EBD),
    this.height = 64,
    this.bottomDivider = true,
  });

  final String title;
  final VoidCallback? onClose;
  final VoidCallback? onSave;
  final bool showClose;
  final bool showSave;
  final Color backgroundColor;
  final Color linkColor;
  final double height;
  final bool bottomDivider;

  @override
  Size get preferredSize => Size.fromHeight(height + (bottomDivider ? 2 : 0));

  @override
  Widget build(BuildContext context) {
    final titleStyle = const TextStyle(
      color: Colors.black,
      fontSize: 20,
      fontWeight: FontWeight.w600,
    );

    final linkStyle = TextStyle(
      color: linkColor,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    return Material(
      color: backgroundColor,
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Center Title
                  Center(
                    child: Text(
                      title,
                      style: titleStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Left + Right Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      showClose
                          ? TextButton(
                              onPressed: onClose,
                              style: TextButton.styleFrom(
                                foregroundColor: linkColor,
                                padding: EdgeInsets.zero,
                              ),
                              child: Text('Close', style: linkStyle),
                            )
                          : const SizedBox(width: 64),

                      showSave
                          ? TextButton(
                              onPressed: onSave,
                              style: TextButton.styleFrom(
                                foregroundColor: linkColor,
                                padding: EdgeInsets.zero,
                              ),
                              child: Text('Save', style: linkStyle),
                            )
                          : const SizedBox(width: 64),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (bottomDivider)
            const Divider(thickness: 2, height: 2, color: Color(0xFFE5E7EB)),
        ],
      ),
    );
  }
}
