import '../../models/group_model.dart';

abstract class GroupsRepository {
  bool get lastLoadFromCache;

  Future<List<GroupModel>> getMyGroups();

  Future<GroupModel> createGroup({
    required String name,
    String? adminPlayerName,
  });

  Future<GroupModel> updateGroup(GroupModel group);

  Future<GroupModel> updateGroupTeamStyles(
    String groupId, {
    required String left,
    required String right,
  });

  Future<void> deleteGroup(String groupId);
}
