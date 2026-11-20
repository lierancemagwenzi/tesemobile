import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/account-management/controller/account_management_controller.dart';
import 'package:smacredit/src/account-management/models/member_response_model.dart';
import 'package:smacredit/src/account-management/models/user_search_response.dart';
import 'package:smacredit/src/helpers/Message.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/theme/app_theme.dart';

class AccountManagementScreen extends StatefulWidget {
  const AccountManagementScreen({super.key});

  @override
  StateMVC<AccountManagementScreen> createState() =>
      _AccountManagementScreenState();
}

class _AccountManagementScreenState
    extends StateMVC<AccountManagementScreen> {
  late final AccountManagementController _con;

  _AccountManagementScreenState() : super(AccountManagementController()) {
    _con = controller as AccountManagementController;
  }

  @override
  void initState() {
    super.initState();
    _con.fetchMembers();
  }

  void _openInviteSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _InviteSheet(
        onInvited: () {
          Navigator.pop(context);
          _con.fetchMembers();
        },
        con: _con,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.black : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              size: 18, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Team Members',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _openInviteSheet,
              icon: Icon(Icons.person_add_alt_1, size: 18, color: brandGreen),
              label: Text('Invite',
                  style: TextStyle(color: brandGreen, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: _con.loadingMembers
          ? Center(child: CircularProgressIndicator(color: brandGreen))
          : _con.members.isEmpty
              ? _EmptyState(onInvite: _openInviteSheet)
              : RefreshIndicator(
                  color: brandGreen,
                  onRefresh: _con.fetchMembers,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: _con.members.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: Colors.grey.withOpacity(0.15)),
                    itemBuilder: (ctx, i) => _MemberTile(
                      member: _con.members[i],
                      isDark: isDark,
                      onReminder: () async {
                        final ok = await _con.sendReminder(_con.members[i].memberId);
                        if (!context.mounted) return;
                        ok
                            ? CustomMessageHandler().showSuccessSnakeBar(context, 'Reminder sent')
                            : CustomMessageHandler().showErrorSnakeBar(context, 'Failed to send reminder');
                      },
                      onRemove: () => _con.removeMember(_con.members[i].memberId),
                    ),
                  ),
                ),
    );
  }
}

// ── Member list tile ──────────────────────────────────────────────────────────

class _MemberTile extends StatefulWidget {
  final TeamMemberAssignment member;
  final bool isDark;
  final VoidCallback onReminder;
  final Future<bool> Function() onRemove;
  const _MemberTile({
    required this.member,
    required this.isDark,
    required this.onReminder,
    required this.onRemove,
  });

  @override
  State<_MemberTile> createState() => _MemberTileState();
}

class _MemberTileState extends State<_MemberTile> {
  bool _sending = false;
  bool _removing = false;

  Future<void> _confirmRemove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Member'),
        content: const Text('Are you sure you want to remove this member from your team?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _removing = true);
    final ok = await widget.onRemove();
    if (mounted) {
      setState(() => _removing = false);
      ok
          ? CustomMessageHandler().showSuccessSnakeBar(context, 'Member removed')
          : CustomMessageHandler().showErrorSnakeBar(context, 'Failed to remove member');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.member.member;
    final name = user != null
        ? '${user.name} ${user.lastname}'.trim()
        : 'User #${widget.member.memberId}';
    final email = user?.email ?? '';
    final avatar = user?.selfie;
    final lastLogin = widget.member.lastLoginDate;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          if (email.isNotEmpty)
            Text(email,
                style: TextStyle(
                    color: widget.isDark ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 12)),
          if (lastLogin != null)
            Text(
              'Last login: ${_formatDate(lastLogin)}',
              style: TextStyle(
                  color: widget.isDark ? Colors.grey[600] : Colors.grey[400],
                  fontSize: 11),
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.member.status.toLowerCase() == 'pending')
            _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Color(0xFF00D285), strokeWidth: 2),
                  )
                : IconButton(
                    tooltip: 'Send reminder',
                    icon: const Icon(Icons.notifications_outlined,
                        size: 20, color: Color(0xFF00D285)),
                    onPressed: () async {
                      setState(() => _sending = true);
                      await Future.microtask(widget.onReminder);
                      if (mounted) setState(() => _sending = false);
                    },
                  ),
          const SizedBox(width: 4),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _RoleChip(role: widget.member.role),
              const SizedBox(height: 4),
              _StatusDot(status: widget.member.status),
            ],
          ),
          const SizedBox(width: 4),
          _removing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: Colors.redAccent, strokeWidth: 2),
                )
              : IconButton(
                  tooltip: 'Remove member',
                  icon: const Icon(Icons.person_remove_outlined,
                      size: 20, color: Colors.redAccent),
                  onPressed: _confirmRemove,
                ),
        ],
      ),
    );
  }
}

// ── Invite bottom sheet ───────────────────────────────────────────────────────

class _InviteSheet extends StatefulWidget {
  final VoidCallback onInvited;
  final AccountManagementController con;
  const _InviteSheet({required this.onInvited, required this.con});

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _searchCtrl = TextEditingController();
  String _selectedRole = 'editor';
  int? _selectedUserId;
  User? _selectedUser;
  Timer? _debounce;

  AccountManagementController get _con => widget.con;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged(String v) async {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      await _con.searchUsers(v);
      if (mounted) setState(() {});
    });
  }

  void _selectUser(User user) {
    setState(() {
      _selectedUser = user;
      _selectedUserId = user.id;
      _searchCtrl.text = '${user.name} ${user.lastname}'.trim();
      _con.searchResults = [];
    });
  }

  Future<void> _submit() async {
    if (_selectedUserId == null) return;
    final success = await _con.inviteMember(
      memberId: _selectedUserId!,
      role: _selectedRole,
    );
    if (!mounted) return;
    if (success) {
      CustomMessageHandler().showSuccessSnakeBar(context, 'Invitation sent');
      widget.onInvited();
    } else {
      CustomMessageHandler()
          .showErrorSnakeBar(context, 'Failed to send invitation');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final hintColor = isDark ? Colors.grey[500] : Colors.grey[400];
    final inputFill = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF5F5F5);

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                'Invite a Team Member',
                style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 4),

            // Search field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchCtrl,
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search by name or email…',
                  hintStyle: TextStyle(color: hintColor, fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: hintColor, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close, color: hintColor, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _selectedUser = null;
                            _selectedUserId = null;
                            _con.searchResults = [];
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: inputFill,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) {
                  _selectedUser = null;
                  _selectedUserId = null;
                  setState(() {});
                  _onSearchChanged(v);
                },
              ),
            ),

            // Search results
            if (_con.searching)
              Padding(
                padding: const EdgeInsets.all(12),
                child: CircularProgressIndicator(
                    color: brandGreen, strokeWidth: 2),
              )
            else if (_con.searchResults.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  itemCount: _con.searchResults.length,
                  itemBuilder: (ctx, i) {
                    final user = _con.searchResults[i];
                    final name = '${user.name} ${user.lastname}'.trim();
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: _Avatar(url: user.selfie, name: name, radius: 18),
                      title: Text(name,
                          style:
                              TextStyle(color: textColor, fontSize: 13)),
                      subtitle: Text(user.email??'',
                          style: TextStyle(
                              color: hintColor, fontSize: 11)),
                      onTap: () => _selectUser(user),
                    );
                  },
                ),
              ),

            // Selected user confirmation
            if (_selectedUser != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: brandGreen, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      '${_selectedUser!.name} ${_selectedUser!.lastname}'.trim(),
                      style: TextStyle(
                          color: brandGreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

            // Role selector
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Role',
                      style: TextStyle(
                          color: textColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _RoleOption(
                        label: 'Editor',
                        value: 'editor',
                        selected: _selectedRole == 'editor',
                        isDark: isDark,
                        onTap: () => setState(() => _selectedRole = 'editor'),
                      ),
                      const SizedBox(width: 12),
                      _RoleOption(
                        label: 'Viewer',
                        value: 'viewer',
                        selected: _selectedRole == 'viewer',
                        isDark: isDark,
                        onTap: () => setState(() => _selectedRole = 'viewer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Send invite button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed:
                      _selectedUserId != null && !_con.inviting ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brandGreen,
                    disabledBackgroundColor: brandGreen.withOpacity(0.4),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _con.inviting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Send Invitation',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────

String _formatDate(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day}/${dt.month}/${dt.year}';
}

class _Avatar extends StatelessWidget {
  final String? url;
  final String name;
  final double radius;
  const _Avatar({required this.url, required this.name, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: brandGreen.withOpacity(0.15),
      child: url != null && url!.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: url!,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
              ),
            )
          : Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(
                  color: brandGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: radius * 0.8),
            ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String role;
  const _RoleChip({required this.role});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (role.toLowerCase()) {
      case 'admin':
        color = Colors.deepPurple;
        break;
      case 'editor':
        color = brandGreen;
        break;
      default:
        color = Colors.blueGrey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        role[0].toUpperCase() + role.substring(1),
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final String status;
  const _StatusDot({required this.status});

  @override
  Widget build(BuildContext context) {
    final active = status.toLowerCase() == 'active';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? brandGreen : Colors.orange,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          status[0].toUpperCase() + status.substring(1),
          style: TextStyle(
              color: active ? brandGreen : Colors.orange,
              fontSize: 11),
        ),
      ],
    );
  }
}

class _RoleOption extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  const _RoleOption({
    required this.label,
    required this.value,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? brandGreen.withOpacity(0.12)
              : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF5F5F5)),
          border: Border.all(
            color: selected ? brandGreen : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? brandGreen : (isDark ? Colors.white70 : Colors.black87),
            fontWeight:
                selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onInvite;
  const _EmptyState({required this.onInvite});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.group_outlined,
              size: 64, color: isDark ? Colors.white24 : Colors.black12),
          const SizedBox(height: 16),
          Text(
            'No team members yet',
            style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black45,
                fontSize: 15),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onInvite,
            child: Text('Invite someone',
                style: TextStyle(color: brandGreen, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
