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
  Size get preferredSize => Size.fromHeight(height);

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
        children: [
          SafeArea(
            bottom: false,
            child: SizedBox(
              height: height,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left action
                  SizedBox(
                    width: 80,
                    child: showClose
                        ? TextButton(
                            onPressed: onClose,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: linkColor,
                            ),
                            child: Text("Close", style: linkStyle),
                          )
                        : const SizedBox(),
                  ),

                  // Title
                  Expanded(
                    child: Center(
                      child: Text(
                        title,
                        style: titleStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),

                  // Right action
                  SizedBox(
                    width: 80,
                    child: showSave
                        ? TextButton(
                            onPressed: onSave,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: linkColor,
                            ),
                            child: Text("Save", style: linkStyle),
                          )
                        : const SizedBox(),
                  ),
                ],
              ),
            ),
          ),

          if (bottomDivider)
            const Divider(thickness: 2, color: Color(0xFFE5E7EB),),
        ],
      ),
    );
  }
}
