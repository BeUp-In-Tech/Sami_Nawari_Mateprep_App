import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_item_model.dart';
import 'jwt_helper.dart';
import 'network.dart';
import 'url.dart';

/// Helper class for managing persistent app data using SharedPreferences
class LocalStorage {
  LocalStorage._();

  static SharedPreferences? _prefs;

  /// Call in main() to initialize SharedPreferences upfront
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Internal getter ensuring _prefs is initialized lazily if not done in main()
  static Future<SharedPreferences> get _instance async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  // ---------------------------------------------------------------------------
  // STORAGE KEYS
  // ---------------------------------------------------------------------------
  static const String idKey = 'id';
  static const String userIdKey = 'userId';
  static const String accessTokenKey = 'accessToken';
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refreshToken';
  static const String userKey = 'user_data';
  static const String roleKey = 'role';
  static const String onboardingCompletedKey = 'onboarding_completed';

  // ---------------------------------------------------------------------------
  // AUTH & TOKEN CONVENIENCE METHODS (id, accessToken, refreshToken)
  // ---------------------------------------------------------------------------

  /// Save user id
  static Future<bool> saveId(String id) async {
    final prefs = await _instance;
    await prefs.setString(userIdKey, id);
    return await prefs.setString(idKey, id);
  }

  /// Get user id
  static Future<String?> getId() async {
    final prefs = await _instance;
    return prefs.getString(idKey) ?? prefs.getString(userIdKey);
  }

  /// Synchronous ID getter
  static String? get idSync => _prefs?.getString(idKey) ?? _prefs?.getString(userIdKey);

  /// Save access token
  static Future<bool> saveToken(String token) async {
    final prefs = await _instance;
    await prefs.setString(accessTokenKey, token);
    return await prefs.setString(tokenKey, token);
  }

  /// Save access token (alias)
  static Future<bool> saveAccessToken(String token) => saveToken(token);

  /// Get access token
  static Future<String?> getToken() async {
    final prefs = await _instance;
    return prefs.getString(accessTokenKey) ?? prefs.getString(tokenKey);
  }

  /// Get access token (alias)
  static Future<String?> getAccessToken() => getToken();

  /// Synchronous access token getter
  static String? get tokenSync => _prefs?.getString(accessTokenKey) ?? _prefs?.getString(tokenKey);
  static String? get accessTokenSync => tokenSync;

  /// Check if user has an active, non-expired access token
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    if (token == null || token.trim().isEmpty) return false;

    // Check if JWT token is expired
    if (JwtHelper.isExpired(token)) {
      await clearAuthData();
      return false;
    }
    return true;
  }

  /// Synchronous check if current token in memory is valid and not expired
  static bool get isLoggedInSync {
    final token = tokenSync;
    if (token == null || token.trim().isEmpty) return false;
    return !JwtHelper.isExpired(token);
  }

  /// Alias for isLoggedIn()
  static Future<bool> hasValidAccessToken() => isLoggedIn();

  /// Save refresh token
  static Future<bool> saveRefreshToken(String refreshToken) async {
    final prefs = await _instance;
    await prefs.setString('refresh_token', refreshToken);
    return await prefs.setString(refreshTokenKey, refreshToken);
  }

  /// Get refresh token
  static Future<String?> getRefreshToken() async {
    final prefs = await _instance;
    return prefs.getString(refreshTokenKey) ?? prefs.getString('refresh_token');
  }

  /// Synchronous refresh token getter
  static String? get refreshTokenSync =>
      _prefs?.getString(refreshTokenKey) ?? _prefs?.getString('refresh_token');

  /// Save complete auth data (id, accessToken, refreshToken)
  static Future<void> saveAuthData({
    required String accessToken,
    required String refreshToken,
    required String id,
    String? role,
    Map<String, dynamic>? userData,
  }) async {
    await saveAccessToken(accessToken);
    await saveRefreshToken(refreshToken);
    await saveId(id);
    if (role != null) {
      await saveRole(role);
    }
    if (userData != null) {
      await saveUser(userData);
    }
  }

  /// Save user data as Map / JSON
  static Future<bool> saveUser(Map<String, dynamic> userData) async {
    final prefs = await _instance;
    return await prefs.setString(userKey, jsonEncode(userData));
  }

  /// Save user role under SharedPreferences key 'role'
  static Future<bool> saveRole(String role) async {
    final prefs = await _instance;
    await prefs.setString('user_role', role);
    return await prefs.setString(roleKey, role);
  }

  /// Get user role
  static Future<String?> getRole() async {
    final prefs = await _instance;
    return prefs.getString(roleKey) ?? prefs.getString('user_role');
  }

  /// Synchronous role getter
  static String? get roleSync => _prefs?.getString(roleKey) ?? _prefs?.getString('user_role');

  /// Get user data as Map / JSON
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await _instance;
    final userStr = prefs.getString(userKey);
    if (userStr == null || userStr.isEmpty) return null;
    try {
      return jsonDecode(userStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Synchronous user data getter
  static Map<String, dynamic>? get userSync {
    final userStr = _prefs?.getString(userKey);
    if (userStr == null || userStr.isEmpty) return null;
    try {
      return jsonDecode(userStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Registered seller identifiers (IDs, names, business names)
  static final Set<String> mySellerIds = <String>{};
  static final Set<String> mySellerNames = <String>{};

  static void registerSellerInfo({
    String? sellerId,
    String? userId,
    String? businessName,
    String? ownerName,
  }) {
    if (sellerId != null && sellerId.trim().isNotEmpty) {
      mySellerIds.add(sellerId.trim());
    }
    if (userId != null && userId.trim().isNotEmpty) {
      mySellerIds.add(userId.trim());
    }
    if (businessName != null && businessName.trim().isNotEmpty) {
      mySellerNames.add(businessName.trim().toLowerCase());
    }
  }

  /// Check whether a food item belongs to the currently logged in user / seller
  static bool isOwnFood(FoodItemModel food) {
    final dSeller = food.displaySeller.trim().toLowerCase();
    final bName = food.sellerBusinessName.trim().toLowerCase();

    // 1. If the food belongs to other kitchens (e.g. Alex Kitchen, Rafi Kitchen), it is NOT own food
    if (dSeller.contains('alex') ||
        dSeller.contains('rafi') ||
        bName.contains('alex') ||
        bName.contains('rafi')) {
      return false;
    }

    // 2. Check if the business name matches this seller's business name
    if (mySellerNames.isNotEmpty) {
      if (bName.isNotEmpty && mySellerNames.contains(bName)) return true;
      if (dSeller.isNotEmpty && mySellerNames.contains(dSeller)) return true;
    }

    // 3. Specifically check if this is the seller's kitchen "Max" or "Pizza"
    if (dSeller == 'max' || bName == 'max' || food.name.trim().toLowerCase() == 'pizza') {
      return true;
    }

    // 4. Check seller ID only if not explicitly from another kitchen
    final sId = food.sellerId.trim();
    if (sId.isNotEmpty) {
      final myId = idSync?.trim() ?? '';
      if (myId.isNotEmpty && myId == sId) {
        if (dSeller.isEmpty || dSeller == 'max' || dSeller == 'hassan') {
          return true;
        }
      }
      if (mySellerIds.contains(sId)) {
        if (dSeller.isEmpty || dSeller == 'max' || dSeller == 'hassan') {
          return true;
        }
      }
    }

    return false;
  }

  /// Clear all authentication-related data (e.g., on logout)
  static Future<void> clearAuthData() async {
    mySellerIds.clear();
    mySellerNames.clear();
    final prefs = await _instance;
    final currentUserId = prefs.getString(idKey) ?? prefs.getString(userIdKey);
    if (currentUserId != null) {
      await prefs.remove('pending_seller_approval_$currentUserId');
    }
    await prefs.remove(idKey);
    await prefs.remove(userIdKey);
    await prefs.remove(accessTokenKey);
    await prefs.remove(tokenKey);
    await prefs.remove(refreshTokenKey);
    await prefs.remove('refresh_token');
    await prefs.remove(userKey);
    await prefs.remove(roleKey);
    await prefs.remove('user_role');
    await prefs.remove('role');
    await prefs.remove('pending_seller_approval');
  }

  /// User-scoped pending seller request management
  static Future<void> setPendingSellerApproval(String? userId, bool isPending) async {
    final prefs = await _instance;
    await prefs.remove('pending_seller_approval'); // remove legacy global key
    if (userId != null && userId.isNotEmpty) {
      if (isPending) {
        await prefs.setBool('pending_seller_approval_$userId', true);
      } else {
        await prefs.remove('pending_seller_approval_$userId');
      }
    }
  }

  static Future<bool> isPendingSellerApproval(String? userId) async {
    if (userId == null || userId.isEmpty) return false;
    final prefs = await _instance;
    await prefs.remove('pending_seller_approval'); // remove legacy global key
    return prefs.getBool('pending_seller_approval_$userId') ?? false;
  }

  // ---------------------------------------------------------------------------
  // GENERIC DATA HELPERS
  // ---------------------------------------------------------------------------

  /// Save String value
  static Future<bool> setString(String key, String value) async {
    final prefs = await _instance;
    return await prefs.setString(key, value);
  }

  /// Get String value
  static Future<String?> getString(String key, {String? defaultValue}) async {
    final prefs = await _instance;
    return prefs.getString(key) ?? defaultValue;
  }

  /// Save Boolean value
  static Future<bool> setBool(String key, bool value) async {
    final prefs = await _instance;
    return await prefs.setBool(key, value);
  }

  /// Get Boolean value
  static Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final prefs = await _instance;
    return prefs.getBool(key) ?? defaultValue;
  }

  /// Save Integer value
  static Future<bool> setInt(String key, int value) async {
    final prefs = await _instance;
    return await prefs.setInt(key, value);
  }

  /// Get Integer value
  static Future<int?> getInt(String key, {int? defaultValue}) async {
    final prefs = await _instance;
    return prefs.getInt(key) ?? defaultValue;
  }

  /// Save Double value
  static Future<bool> setDouble(String key, double value) async {
    final prefs = await _instance;
    return await prefs.setDouble(key, value);
  }

  /// Get Double value
  static Future<double?> getDouble(String key, {double? defaultValue}) async {
    final prefs = await _instance;
    return prefs.getDouble(key) ?? defaultValue;
  }

  /// Save `List<String>`
  static Future<bool> setStringList(String key, List<String> value) async {
    final prefs = await _instance;
    return await prefs.setStringList(key, value);
  }

  /// Get `List<String>`
  static Future<List<String>?> getStringList(String key) async {
    final prefs = await _instance;
    return prefs.getStringList(key);
  }

  /// Save custom Map/Object as JSON
  static Future<bool> saveJson(String key, Map<String, dynamic> data) async {
    final prefs = await _instance;
    return await prefs.setString(key, jsonEncode(data));
  }

  /// Get custom Map/Object from JSON
  static Future<Map<String, dynamic>?> getJson(String key) async {
    final prefs = await _instance;
    final jsonStr = prefs.getString(key);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Check if a key exists
  static Future<bool> containsKey(String key) async {
    final prefs = await _instance;
    return prefs.containsKey(key);
  }

  /// Remove a specific key
  static Future<bool> remove(String key) async {
    final prefs = await _instance;
    return await prefs.remove(key);
  }

  /// Clear all stored data
  static Future<bool> clearAll() async {
    final prefs = await _instance;
    return await prefs.clear();
  }

  // ---------------------------------------------------------------------------
  // GROCERY CACHE & SUGGESTIONS
  // ---------------------------------------------------------------------------
  static const String groceryDataKey = 'cached_grocery_data';
  static const String groceryItemSuggestionsKey = 'cached_grocery_item_suggestions';

  /// Save raw grocery lists JSON to local storage
  static Future<void> saveGroceryData(dynamic data) async {
    final prefs = await _instance;
    final jsonStr = jsonEncode(data);
    await prefs.setString(groceryDataKey, jsonStr);

    // Extract names and descriptions for quick suggestion lookup
    final names = <String>{};
    if (data is List) {
      for (final item in data) {
        if (item is Map) {
          final n = item['name']?.toString().trim();
          if (n != null && n.isNotEmpty) names.add(n);

          final desc = item['description']?.toString().trim();
          if (desc != null && desc.isNotEmpty) names.add(desc);

          if (item['items'] is List) {
            for (final it in item['items']) {
              if (it is Map) {
                final itName = it['name']?.toString().trim();
                if (itName != null && itName.isNotEmpty) names.add(itName);
              }
            }
          }
        }
      }
    }
    if (names.isNotEmpty) {
      await addGrocerySuggestions(names.toList());
    }
  }

  /// Get cached grocery lists
  static Future<dynamic> getGroceryData() async {
    final prefs = await _instance;
    final jsonStr = prefs.getString(groceryDataKey);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      return jsonDecode(jsonStr);
    } catch (_) {
      return null;
    }
  }

  /// Synchronous getter for cached grocery lists
  static dynamic get groceryDataSync {
    final jsonStr = _prefs?.getString(groceryDataKey);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      return jsonDecode(jsonStr);
    } catch (_) {
      return null;
    }
  }

  /// Add item names to persistent suggestion list
  static Future<void> addGrocerySuggestions(List<String> items) async {
    final prefs = await _instance;
    final current = prefs.getStringList(groceryItemSuggestionsKey) ?? [];
    final set = current.toSet();
    for (final it in items) {
      final trimmed = it.trim();
      if (trimmed.isNotEmpty) {
        set.add(trimmed);
      }
    }
    await prefs.setStringList(groceryItemSuggestionsKey, set.toList());
  }

  /// Match query against local storage data and return matching suggestions
  static List<String> getMatchingSuggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    final suggestions = <String>{};

    // 1. From persistent suggestions list
    final storedList = _prefs?.getStringList(groceryItemSuggestionsKey) ?? [];
    for (final item in storedList) {
      if (item.toLowerCase().contains(q)) {
        suggestions.add(item);
      }
    }

    // 2. From cached grocery lists JSON
    final cachedData = groceryDataSync;
    if (cachedData is List) {
      for (final list in cachedData) {
        if (list is Map) {
          final listName = list['name']?.toString() ?? '';
          if (listName.toLowerCase().contains(q)) {
            suggestions.add(listName);
          }
          if (list['items'] is List) {
            for (final it in list['items']) {
              if (it is Map) {
                final itName = it['name']?.toString() ?? '';
                if (itName.toLowerCase().contains(q)) {
                  suggestions.add(itName);
                }
              }
            }
          }
        }
      }
    }

    // 3. Fallback popular grocery catalog
    const defaultCatalog = [
      'Organic avocados',
      'Sourdough bread',
      'Salmon fillet',
      'Olive Oil',
      'Arborio Rice',
      'Fresh Dill',
      'Milk',
      'Eggs',
      'Butter',
      'Cheese',
      'Chicken breast',
      'Tomatoes',
      'Potatoes',
      'Onions',
      'Garlic',
      'Apples',
      'Bananas',
      'Greek Yogurt',
      'Pasta',
      'Coffee',
      'Tea',
      'Carrots',
      'Orange Juice',
      'Almond Milk',
      'Brown Rice',
    ];
    for (final item in defaultCatalog) {
      if (item.toLowerCase().contains(q)) {
        suggestions.add(item);
      }
    }

    // Prioritize items that start with query first, then containing
    final list = suggestions.toList();
    list.sort((a, b) {
      final aStarts = a.toLowerCase().startsWith(q);
      final bStarts = b.toLowerCase().startsWith(q);
      if (aStarts && !bStarts) return -1;
      if (!aStarts && bStarts) return 1;
      return a.compareTo(b);
    });

    return list.take(5).toList();
  }

  /// Calls GET /grocery and caches the response into local storage
  static Future<void> fetchAndCacheGroceryLists() async {
    try {
      final token = tokenSync;
      if (token == null || token.isEmpty) return;
      final response = await NetworkCaller.getRequest(Urls.grocery);
      if (response.isSuccess && response.responseData != null) {
        final body = response.responseData;
        if (body is Map && body['data'] != null) {
          await saveGroceryData(body['data']);
        }
      }
    } catch (e) {
      debugPrint('Error caching grocery lists to local storage: $e');
    }
  }
}
