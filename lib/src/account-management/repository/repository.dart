import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:global_configuration/global_configuration.dart';
import 'package:http/http.dart' as http;
import 'package:smacredit/src/account-management/models/incoming_invite.dart';
import 'package:smacredit/src/auth/controller/shared_preferences_helper.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/account-management/models/managed_accounts_model.dart';
import 'package:smacredit/src/account-management/models/member_invite_response.dart';
import 'package:smacredit/src/account-management/models/member_response_model.dart';
import 'package:smacredit/src/account-management/models/user_search_response.dart';
import 'package:smacredit/src/auth/repository/inteceptor.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

final http.Client _client = RetryClient(http.Client());

String get _base => '${GlobalConfiguration().getValue('api_base_url')}';

Map<String, String> get _authHeaders => {
      'Authorization': 'Bearer ${currentuser.value.token}',
      'Content-Type': 'application/json',
    };

Future<CreatorMemberResponse?> getMembers() async {
  final url = Uri.parse('$_base/creator/members');
  try {
    final res = await _client.get(url, headers: _authHeaders);
    if (kDebugMode) print('[Members] GET $url → ${res.statusCode}');
    if (res.statusCode == 200) {
      return CreatorMemberResponse.fromJson(json.decode(res.body));
    }
  } catch (e) {
    if (kDebugMode) print('[Members] getMembers error: $e');
  }
  return null;
}

Future<UserSearchResponse?> searchUsers(String query) async {
  final url = Uri.parse('$_base/creator/members/search?q=${Uri.encodeQueryComponent(query)}');
  try {
    final res = await _client.get(url, headers: _authHeaders);
    if (kDebugMode) print('[Members] SEARCH $url → ${res.statusCode}');
    if (res.statusCode == 200) {
      return UserSearchResponse.fromJson(json.decode(res.body));
    }
  } catch (e) {
    if (kDebugMode) print('[Members] searchUsers error: $e');
  }
  return null;
}

// ── Account switching ─────────────────────────────────────────────────────────

Future<UserModel?> switchToCreator(int creatorId) async {
  final url = Uri.parse('$_base/member/switch/$creatorId');
  if (kDebugMode) print('[Switch] POST $url');
  try {
    // Save the member's current token to SharedPreferences before overwriting it.
    final memberToken = currentuser.value.token;
    if (memberToken != null) {
      await TokenService.setOriginalMemberToken(memberToken);
    }
    final res = await _client.post(url, headers: _authHeaders);
    if (kDebugMode) print('[Switch] → ${res.statusCode} ${res.body}');
    if (res.statusCode == 200) {
      final creatorModel = UserModel.fromJson(json.decode(res.body));
      // Store creator's token as active authToken so the interceptor uses it.
      if (creatorModel.token != null) {
        await TokenService.setToken(creatorModel.token!);
      }
      return creatorModel;
    }
    // Switch failed — remove the saved original token.
    await TokenService.clearOriginalMemberToken();
  } catch (e) {
    await TokenService.clearOriginalMemberToken();
    if (kDebugMode) print('[Switch] switchToCreator error: $e');
  }
  return null;
}

Future<UserModel?> switchBackViaRefreshToken(String originalToken) async {
  final url = Uri.parse('${GlobalConfiguration().getValue('api_base_url')}/auth/renew-token');
  if (kDebugMode) print('[Switch] renew-token for switch-back');
  try {
    final res = await _client.post(url, headers: {
      'Authorization': 'Bearer $originalToken',
      'Content-Type': 'application/json',
    });
    if (kDebugMode) print('[Switch] renew → ${res.statusCode}');
    if (res.statusCode == 200) {
      final memberModel = UserModel.fromJson(json.decode(res.body));
      // Restore the member's token as the active authToken.
      if (memberModel.token != null) {
        await TokenService.setToken(memberModel.token!);
      }
      await TokenService.clearOriginalMemberToken();
      return memberModel;
    }
  } catch (e) {
    if (kDebugMode) print('[Switch] switchBack error: $e');
  }
  return null;
}

// ── Member-side endpoints ─────────────────────────────────────────────────────

Future<InvitesResponseModel?> getInvites() async {
  final url = Uri.parse('$_base/member/invites');
  try {
    final res = await _client.get(url, headers: _authHeaders);
    if (kDebugMode) print('[Member] GET invites → ${res.statusCode}');
    if (res.statusCode == 200) {
      return InvitesResponseModel.fromJson(json.decode(res.body));
    }
  } catch (e) {
    if (kDebugMode) print('[Member] getInvites error: $e');
  }
  return null;
}

Future<bool> acceptInvite(int inviteId) async {
  final url = Uri.parse('$_base/member/invites/$inviteId/accept');
  try {
    final res = await _client.post(url, headers: _authHeaders);
    if (kDebugMode) print('[Member] accept $inviteId → ${res.statusCode}');
    return res.statusCode == 200;
  } catch (e) {
    if (kDebugMode) print('[Member] acceptInvite error: $e');
  }
  return false;
}

Future<bool> declineInvite(int inviteId) async {
  final url = Uri.parse('$_base/member/invites/$inviteId/decline');
  try {
    final res = await _client.post(url, headers: _authHeaders);
    if (kDebugMode) print('[Member] decline $inviteId → ${res.statusCode}');
    return res.statusCode == 200;
  } catch (e) {
    if (kDebugMode) print('[Member] declineInvite error: $e');
  }
  return false;
}

Future<ManagedAccountsModel?> getManagedAccounts() async {
  final url = Uri.parse('$_base/member/managed-accounts');
  try {
    final res = await _client.get(url, headers: _authHeaders);
    if (kDebugMode) print('[Member] GET managed-accounts → ${res.statusCode}');
    if (res.statusCode == 200) {
      return ManagedAccountsModel.fromJson(json.decode(res.body));
    }
  } catch (e) {
    if (kDebugMode) print('[Member] getManagedAccounts error: $e');
  }
  return null;
}

// ── Creator-side endpoints ────────────────────────────────────────────────────

Future<bool> removeMember(int memberId) async {
  final url = Uri.parse('$_base/creator/members/$memberId');
  if (kDebugMode) print('[Members] DELETE $url');
  try {
    final res = await _client.delete(url, headers: _authHeaders);
    if (kDebugMode) print('[Members] remove → ${res.statusCode}');
    return res.statusCode == 200;
  } catch (e) {
    if (kDebugMode) print('[Members] removeMember error: $e');
  }
  return false;
}

Future<bool> sendReminder(int memberId) async {
  final url = Uri.parse('$_base/creator/members/$memberId/reminder');
  if (kDebugMode) print('[Members] POST $url');
  try {
    final res = await _client.post(url, headers: _authHeaders);
    if (kDebugMode) print('[Members] reminder → ${res.statusCode} ${res.body}');
    return res.statusCode == 200 || res.statusCode == 201;
  } catch (e) {
    if (kDebugMode) print('[Members] sendReminder error: $e');
  }
  return false;
}

Future<MemberInviteResponse?> inviteMember({
  required int memberId,
  required String role,
}) async {
  final url = Uri.parse('$_base/creator/members/invite');
  final body = json.encode({'member_id': memberId, 'role': role});
  if (kDebugMode) print('[Members] POST $url body=$body');
  try {
    final res = await _client.post(url, headers: _authHeaders, body: body);
    if (kDebugMode) print('[Members] invite → ${res.statusCode} ${res.body}');
    if (res.statusCode == 200 || res.statusCode == 201) {
      return MemberInviteResponse.fromJson(json.decode(res.body));
    }
  } catch (e) {
    if (kDebugMode) print('[Members] inviteMember error: $e');
  }
  return null;
}
