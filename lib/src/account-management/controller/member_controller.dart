import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/account-management/models/incoming_invite.dart';
import 'package:smacredit/src/account-management/models/managed_accounts_model.dart';
import 'package:smacredit/src/account-management/repository/repository.dart' as repo;
import 'package:smacredit/src/repositories/user_repository.dart';

class MemberController extends ControllerMVC {
  List<IncomingInvite> invites = [];
  List<ManagedAccountAssignment> managedAccounts = [];
  bool loadingInvites = false;
  bool loadingAccounts = false;

  Future<void> fetchInvites() async {
    loadingInvites = true;
    setState(() {});
    final res = await repo.getInvites();
    invites = res?.data ?? [];
    loadingInvites = false;
    setState(() {});
  }

  Future<bool> acceptInvite(int inviteId) async {
    final ok = await repo.acceptInvite(inviteId);
    if (ok) await fetchInvites();
    return ok;
  }

  Future<bool> declineInvite(int inviteId) async {
    final ok = await repo.declineInvite(inviteId);
    if (ok) await fetchInvites();
    return ok;
  }

  Future<void> fetchManagedAccounts() async {
    loadingAccounts = true;
    setState(() {});
    final res = await repo.getManagedAccounts();
    managedAccounts = res?.data ?? [];
    loadingAccounts = false;
    setState(() {});
  }

  /// Saves the current member token, then switches currentuser to the creator.
  /// Returns true on success.
  Future<bool> switchToCreator(int creatorId) async {
    final memberToken = currentuser.value.token;
    if (memberToken == null) return false;
    final result = await repo.switchToCreator(creatorId);
    if (result != null) {
      originalMemberToken.value = memberToken;
      currentuser.value = result;
      return true;
    }
    return false;
  }

  /// Restores the original member account using the saved refresh token.
  Future<bool> switchBack() async {
    final token = originalMemberToken.value;
    if (token == null) return false;
    final result = await repo.switchBackViaRefreshToken(token);
    if (result != null) {
      currentuser.value = result;
      originalMemberToken.value = null;
      return true;
    }
    return false;
  }
}
