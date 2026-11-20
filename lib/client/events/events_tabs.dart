import 'package:flutter/material.dart';
import 'package:smacredit/client/events/all_live_events.dart';
import 'package:smacredit/client/events/events.dart';
import 'package:smacredit/src/theme/app_theme.dart';

/// Client-facing Events entry point: two TikTok-style button tabs —
/// "Explore" (all_live_events.dart, browsable without login) and
/// "My Events" (events.dart, the signed-in user's live/upcoming/past events).
class ClientEventsTabScreen extends StatefulWidget {
  const ClientEventsTabScreen({super.key});

  @override
  State<ClientEventsTabScreen> createState() => _ClientEventsTabScreenState();
}

class _ClientEventsTabScreenState extends State<ClientEventsTabScreen> {
  static const int _explore = 0;
  static const int _myEvents = 1;
  int _tabIndex = _explore;

  final Color brandGreen = const Color(0xFF00D285);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _buildTabSwitcher(isDark),
            ),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: const [
                  ClientLiveEventsWidget(showAppBar: false),
                  LiveEventsWidget(showAppBar: false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: brandRed,
            radius: 25,
            child: const Icon(Icons.sensors, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 15),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Live Events",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Text(
                "Join live sessions with creators",
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitcher(bool isDark) {
    Widget tab(String label, int index) {
      final bool selected = _tabIndex == index;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            if (_tabIndex != index) setState(() => _tabIndex = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? brandGreen : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white54 : Colors.black54),
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.grey[100],
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          tab("Explore", _explore),
          tab("My Events", _myEvents),
        ],
      ),
    );
  }
}
