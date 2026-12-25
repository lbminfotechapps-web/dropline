abstract class AreaRepository {
  Future<void> storeAreaData(Map<String, dynamic> jsonData);
  Future<void> updateMainArea(Map<String, dynamic> jsonData);

  Future<void> updateSubArea(Map<String, dynamic> jsonData);
  Future<void> updateSmallerArea(Map<String, dynamic> jsonData);
  Future<void> updateSmallesttArea(Map<String, dynamic> jsonData);

  Future<void> deleteMainArea(Map<String, dynamic> jsonData);
  Future<void> deleteSubArea(Map<String, dynamic> jsonData);
  Future<void> deleteSmallerArea(Map<String, dynamic> jsonData);
  Future<void> deleteSmallesttArea(Map<String, dynamic> jsonData);
}
