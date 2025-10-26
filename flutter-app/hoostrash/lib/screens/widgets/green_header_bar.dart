import 'package:flutter/material.dart';

class GreenHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const GreenHeaderBar({
    super.key,
    required this.title,
    this.onClose,
    this.onSave,
    this.showClose = false,
    this.showSave = false,
    this.backgroundColor = const Color(0XFFCFE4AC),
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
    final textStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
      color: Colors.black,
      fontWeight: FontWeight.w700,
    );

    final linkStyle = TextStyle(
      color: linkColor,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    );

    return Material(
      color: backgroundColor,
      elevation: 0,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Center title
              Center(
                child: Text(
                  title,
                  style: textStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Leading/trailing "links"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (showClose)
                    TextButton(
                      onPressed: onClose,
                      style: TextButton.styleFrom(
                        foregroundColor: linkColor,
                        padding: EdgeInsets.zero,
                      ),
                      child: Text('Close', style: linkStyle),
                    )
                  else
                    const SizedBox(
                      width: 64,
                    ), // reserve space so title stays centered

                  if (showSave)
                    TextButton(
                      onPressed: onSave,
                      style: TextButton.styleFrom(
                        foregroundColor: linkColor,
                        padding: EdgeInsets.zero,
                      ),
                      child: Text('Save', style: linkStyle),
                    )
                  else
                    const SizedBox(width: 64),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
