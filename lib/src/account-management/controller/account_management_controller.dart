import 'package:mvc_pattern/mvc_pattern.dart';
import 'package:smacredit/src/account-management/models/member_response_model.dart';
import 'package:smacredit/src/account-management/models/user_search_response.dart';
import 'package:smacredit/src/account-management/repository/repository.dart' as repo;
import 'package:smacredit/src/models/UserModel.dart';

class AccountManagementController extends ControllerMVC {
  List<TeamMemberAssignment> members = [];
  List<User> searchResults = [];
  bool loadingMembers = false;
  bool searching = false;
  bool inviting = false;

  Future<void> fetchMembers() async {
    loadingMembers = true;
    setState(() {});
    final res = await repo.getMembers();
    members = res?.data ?? [];
    loadingMembers = false;
    setState(() {});
  }

  Future<void> searchUsers(String query) async {
    if (query.trim().isEmpty) {
      searchResults = [];
      setState(() {});
      return;
    }
    searching = true;
    setState(() {});
    final res = await repo.searchUsers(query);
    searchResults = res?.data ?? [];
    searching = false;
    setState(() {});
  }

  Future<bool> sendReminder(int memberId) async {
    return await repo.sendReminder(memberId);
  }

  Future<bool> removeMember(int memberId) async {
    final ok = await repo.removeMember(memberId);
    if (ok) await fetchMembers();
    return ok;
  }

  Future<bool> inviteMember({required int memberId, required String role}) async {
    inviting = true;
    setState(() {});
    final res = await repo.inviteMember(memberId: memberId, role: role);
    inviting = false;
    setState(() {});
    return res?.success == true;
  }
}
