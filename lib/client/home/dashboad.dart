import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/client/downloads/widgets/downloads.dart';
import 'package:smacredit/client/events/events_tabs.dart';
import 'package:smacredit/client/home/home.dart';
import 'package:smacredit/client/home/music_home.dart';
import 'package:smacredit/client/libary/library_widget.dart';
import 'package:smacredit/client/profile/client_pofile.dart';
import 'package:smacredit/client/search/search_widget.dart';
import 'package:smacredit/src/account-management/repository/repository.dart' as memberRepo;
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../src/models/UserModel.dart';
import '../shorts/shorts_screen.dart';

// Note: Ensure your local paths for these imports are correct
// import 'package:smacredit/src/home/controller/client_controller.dart';
// import 'package:smacredit/src/models/UserModel.dart';

// --- DUMMY MODELS ---

// --- DASHBOARD WIDGET ---

class ClientDashboardWidget extends StatefulWidget {
  final int? index;
  const ClientDashboardWidget({super.key, this.index});

  @override
  _ClientDashboardWidgetState createState() => _ClientDashboardWidgetState();
}

class _ClientDashboardWidgetState extends StateMVC<ClientDashboardWidget> {
  // Dummy data initialization

  int currentIndex = 0;
  _ClientDashboardWidgetState()
    : super(null); // Passing null here since ClientController is external

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    if (widget.index != null) {
      currentIndex = widget.index!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        extendBody: true,
        bottomNavigationBar: currentIndex == 3 ? null : _buildFloatingNav(isDark),
        body: Column(
          children: [
            ValueListenableBuilder<UserModel>(
              valueListenable: currentuser,
              builder: (_, user, __) {
                if (user.user?.inManagement != true) return const SizedBox.shrink();
                return SafeArea(
                  bottom: false,
                  child: _ManagementBanner(
                    creatorName: user.user?.fullname ?? 'Creator',
                    onSwitchBack: () async {
                      final token = originalMemberToken.value;
                      if (token == null) return;
                      final result = await memberRepo.switchBackViaRefreshToken(token);
                      if (result != null) {
                        currentuser.value = result;
                        originalMemberToken.value = null;
                        if (context.mounted) {
                          Navigator.pushNamedAndRemoveUntil(
                              context, '/Dashboard', (_) => false);
                        }
                      }
                    },
                  ),
                );
              },
            ),
            Expanded(
              child: [
                ClientHomeWidget(),
                MusicHomeWidget(),
                ClientEventsTabScreen(),
                ShortsScreen(onExit: () => changeScreen(0)),
                ClientProfileScreen(),
              ][currentIndex],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingNav(bool isDark) {
    final navColor = isDark
        ? const Color(0xFF1C1C1E).withValues(alpha: 0.55)
        : Colors.white.withValues(alpha: 0.55);
    final unselected = isDark ? Colors.grey.shade500 : Colors.grey.shade400;

    final items = [
      (LucideIcons.home, 0),
      (LucideIcons.music, 1),
      (Icons.sensors, 2),
      (LucideIcons.flame, 3),
      (LucideIcons.user, 4),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(35),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: navColor,
          borderRadius: BorderRadius.circular(35),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.5 : 0.15),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: items.map((item) {
            final icon = item.$1;
            final index = item.$2;
            final selected = currentIndex == index;
            final isLive = index == 2;
            return GestureDetector(
              onTap: () => changeScreen(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? (isLive ? brandRed : brandGreen).withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  icon,
                  size: 26,
                  color: selected
                      ? (isLive ? brandRed : brandGreen)
                      : unselected,
                ),
              ),
            );
          }).toList(),
        ),
      ),
        ),
      ),
    );
  }

  void changeScreen(int index) {
    setState(() {
      currentIndex = index;
    });
  }
}

class _ManagementBanner extends StatefulWidget {
  final String creatorName;
  final Future<void> Function() onSwitchBack;
  const _ManagementBanner(
      {required this.creatorName, required this.onSwitchBack});

  @override
  State<_ManagementBanner> createState() => _ManagementBannerState();
}

class _ManagementBannerState extends State<_ManagementBanner> {
  bool _switching = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFF00D285),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.manage_accounts, color: Colors.black, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Managing: ${widget.creatorName}',
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _switching
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: Colors.black, strokeWidth: 2),
                )
              : GestureDetector(
                  onTap: () async {
                    setState(() => _switching = true);
                    await widget.onSwitchBack();
                    if (mounted) setState(() => _switching = false);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Switch Back',
                      style: TextStyle(
                          color: Color(0xFF00D285),
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
