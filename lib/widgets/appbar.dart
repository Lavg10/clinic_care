import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:clinic_care/services/constants.dart';

class CustomAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String titleText;
  final bool showLeadingIcon;
  final VoidCallback? onLeadingIconPressed;
  final bool showNotificationIcon;
  final VoidCallback? onNotificationIconPressed;
  final bool showLogIcon;
  final VoidCallback? onLogIconPressed;
  final IconData logIcon;

  const CustomAppBar({
    super.key,
    required this.titleText,
    this.showLeadingIcon = true,
    this.onLeadingIconPressed,
    this.showNotificationIcon = false,
    this.onNotificationIconPressed,
    this.showLogIcon = false,
    this.onLogIconPressed,
    this.logIcon = Icons.settings,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  CustomAppBarState createState() => CustomAppBarState();
}

class CustomAppBarState extends State<CustomAppBar> {
  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: ApiEndpoints.nccsColor,
      title: Row(
        children: [
          Text(
            widget.titleText.toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontSize: 18.sp,
              letterSpacing: 1.w,
            ),
          ),
        ],
      ),
      leading: widget.showLeadingIcon
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: widget.onLeadingIconPressed ??
                  () {
                    Navigator.pop(context);
                  },
              iconSize: 18.w,
            )
          : null,
      actions: [
        if (widget.showNotificationIcon)
          IconButton(
            icon: Icon(Icons.notifications, color: Colors.white, size: 18.w,),
            onPressed: widget.onNotificationIconPressed,
          ),
        if (widget.showLogIcon)
          IconButton(
            icon: Icon(widget.logIcon, color: Colors.white,size: 18.w,),
            onPressed: widget.onLogIconPressed,
          ),
      ],
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
    );
  }
}
