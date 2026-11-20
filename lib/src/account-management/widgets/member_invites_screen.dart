import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/account-management/controller/member_controller.dart';
import 'package:smacredit/src/account-management/models/incoming_invite.dart';
import 'package:smacredit/src/account-management/models/managed_accounts_model.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/repositories/settings_repository.dart';
import 'package:smacredit/src/theme/app_theme.dart';

class MemberInvitesScreen extends StatefulWidget {
  const MemberInvitesScreen({super.key});

  @override
  StateMVC<MemberInvitesScreen> createState() => _MemberInvitesScreenState();
}

class _MemberInvitesScreenState extends StateMVC<MemberInvitesScreen>
    with SingleTickerProviderStateMixin {
  late final MemberController _con;
  late final TabController _tabs;

  _MemberInvitesScreenState() : super(MemberController()) {
    _con = controller as MemberController;
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _con.fetchInvites();
    _con.fetchManagedAccounts();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.black : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              size: 18, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Accounts',
          style: TextStyle(
              color: textColor, fontWeight: FontWeight.bold, fontSize: 17),
        ),
        bottom: TabBar(
          controller: _tabs,
          labelColor: brandGreen,
          unselectedLabelColor: isDark ? Colors.white38 : Colors.black38,
          indicatorColor: brandGreen,
          indicatorWeight: 2,
          tabs: const [
            Tab(text: 'Invites'),
            Tab(text: 'Managed Accounts'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _InvitesTab(con: _con, isDark: isDark),
          _ManagedAccountsTab(con: _con, isDark: isDark),
        ],
      ),
    );
  }
}

// ── Invites tab ───────────────────────────────────────────────────────────────

class _InvitesTab extends StatelessWidget {
  final MemberController con;
  final bool isDark;
  const _InvitesTab({required this.con, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (con.loadingInvites) {
      return Center(child: CircularProgressIndicator(color: brandGreen));
    }
    if (con.invites.isEmpty) {
      return _EmptyState(
          icon: Icons.mail_outline, message: 'No invitations yet', isDark: isDark);
    }
    return RefreshIndicator(
      color: brandGreen,
      onRefresh: con.fetchInvites,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: con.invites.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: Colors.grey.withOpacity(0.15)),
        itemBuilder: (ctx, i) =>
            _InviteTile(invite: con.invites[i], isDark: isDark, con: con),
      ),
    );
  }
}

class _InviteTile extends StatefulWidget {
  final IncomingInvite invite;
  final bool isDark;
  final MemberController con;
  const _InviteTile(
      {required this.invite, required this.isDark, required this.con});

  @override
  State<_InviteTile> createState() => _InviteTileState();
}

class _InviteTileState extends State<_InviteTile> {
  bool _busy = false;

  Future<void> _respond(bool accept) async {
    setState(() => _busy = true);
    final ok = accept
        ? await widget.con.acceptInvite(widget.invite.id)
        : await widget.con.declineInvite(widget.invite.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ok
        ? CustomMessageHandler().showSuccessSnakeBar(
            context, accept ? 'Invitation accepted' : 'Invitation declined')
        : CustomMessageHandler()
            .showErrorSnakeBar(context, 'Something went wrong');
  }

  @override
  Widget build(BuildContext context) {
    final invite = widget.invite;
    final creator = invite.creator;
    final name = creator?.fullname ?? 'Creator #${invite.creatorId}';
    final avatar = creator?.selfie;
    final isPending = invite.status.toLowerCase() == 'pending';

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: _Avatar(url: avatar, name: name),
      title: Text(
        name,
        style: TextStyle(
          color: widget.isDark ? Colors.white : Colors.black,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            'Role: ${invite.role[0].toUpperCase()}${invite.role.substring(1)}',
            style: TextStyle(
                color: widget.isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 12),
          ),
          const SizedBox(height: 6),
          if (isPending)
            _busy
                ? const SizedBox(
                    height: 24,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              color: Color(0xFF00D285), strokeWidth: 2),
                        ),
                      ],
                    ),
                  )
                : Row(
                    children: [
                      _ActionButton(
                        label: 'Accept',
                        color: brandGreen,
                        onTap: () => _respond(true),
                      ),
                      const SizedBox(width: 8),
                      _ActionButton(
                        label: 'Decline',
                        color: Colors.redAccent,
                        onTap: () => _respond(false),
                      ),
                    ],
                  )
          else
            _StatusPill(status: invite.status),
        ],
      ),
    );
  }
}

// ── Managed accounts tab ──────────────────────────────────────────────────────

class _ManagedAccountsTab extends StatelessWidget {
  final MemberController con;
  final bool isDark;
  const _ManagedAccountsTab({required this.con, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (con.loadingAccounts) {
      return Center(child: CircularProgressIndicator(color: brandGreen));
    }
    if (con.managedAccounts.isEmpty) {
      return _EmptyState(
          icon: Icons.manage_accounts_outlined,
          message: 'No managed accounts yet',
          isDark: isDark);
    }
    return RefreshIndicator(
      color: brandGreen,
      onRefresh: con.fetchManagedAccounts,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: con.managedAccounts.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: Colors.grey.withOpacity(0.15)),
        itemBuilder: (ctx, i) => _ManagedAccountTile(
          account: con.managedAccounts[i],
          isDark: isDark,
          con: con,
        ),
      ),
    );
  }
}

class _ManagedAccountTile extends StatefulWidget {
  final ManagedAccountAssignment account;
  final bool isDark;
  final MemberController con;
  const _ManagedAccountTile(
      {required this.account, required this.isDark, required this.con});

  @override
  State<_ManagedAccountTile> createState() => _ManagedAccountTileState();
}

class _ManagedAccountTileState extends State<_ManagedAccountTile> {
  bool _switching = false;

  Future<void> _switch() async {
    setState(() => _switching = true);
    final ok = await widget.con.switchToCreator(widget.account.creatorId);
    if (!mounted) return;
    setState(() => _switching = false);
    if (ok) {
      Navigator.pushNamedAndRemoveUntil(context, '/Dashboard', (_) => false);
    } else {
      CustomMessageHandler().showErrorSnakeBar(context, 'Failed to switch account');
    }
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.account.creator;
    final name = creator?.fullname ?? 'Creator #${widget.account.creatorId}';
    final avatar = creator?.selfie;

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: _Avatar(url: avatar, name: name),
      title: Text(
        name,
        style: TextStyle(
          color: widget.isDark ? Colors.white : Colors.black,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        'Role: ${widget.account.role[0].toUpperCase()}${widget.account.role.substring(1)}',
        style: TextStyle(
            color: widget.isDark ? Colors.grey[400] : Colors.grey[600],
            fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StatusPill(status: widget.account.status),
          const SizedBox(width: 8),
          _switching
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: Color(0xFF00D285), strokeWidth: 2),
                )
              : GestureDetector(
                  onTap: _switch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: brandGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: brandGreen.withOpacity(0.5)),
                    ),
                    child: Text('Switch',
                        style: TextStyle(
                            color: brandGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
        ],
      ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String? url;
  final String name;
  const _Avatar({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 22,
      backgroundColor: brandGreen.withOpacity(0.15),
      child: url != null && url!.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: url!,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            )
          : Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                  color: brandGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 16),
            ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Text(label,
            style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status.toLowerCase()) {
      case 'active':
        color = brandGreen;
        break;
      case 'declined':
        color = Colors.redAccent;
        break;
      default:
        color = Colors.orange;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final bool isDark;
  const _EmptyState(
      {required this.icon, required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 64, color: isDark ? Colors.white24 : Colors.black12),
          const SizedBox(height: 16),
          Text(message,
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.black45,
                  fontSize: 15)),
        ],
      ),
    );
  }
}
