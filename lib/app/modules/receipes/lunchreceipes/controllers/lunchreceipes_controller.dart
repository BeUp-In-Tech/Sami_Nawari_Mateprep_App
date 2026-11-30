import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daily_meal_and_grocery_app/app/data/network/network.dart';
import 'package:daily_meal_and_grocery_app/app/data/network/url.dart';
import '../../../../../core/utils/app_assets.dart';

class LunchreceipesController extends GetxController {
  final isLoading = true.obs;
  final tags = ['All', 'Light', 'Quick', 'Hearty', 'Salads'];
  final selectedTagIndex = 0.obs;

  final searchController = TextEditingController();
  final searchQuery = ''.obs;
  Timer? _debounceTimer;

  final RxList<Map<String, dynamic>> recipes = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchRecipes();
  }

  @override
  void onClose() {
    _debounceTimer?.cancel();
    searchController.dispose();
    super.onClose();
  }

  void onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      searchQuery.value = query.trim();
      fetchRecipes(searchTerm: query.trim());
    });
  }

  void onSearchSubmitted(String query) {
    _debounceTimer?.cancel();
    searchQuery.value = query.trim();
    fetchRecipes(searchTerm: query.trim());
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    _debounceTimer?.cancel();
    fetchRecipes();
  }

  /// Fetches recipes from backend API for lunch category
  Future<void> fetchRecipes({String? searchTerm}) async {
    isLoading.value = true;
    try {
      final term = searchTerm ?? searchQuery.value;
      final queryParams = <String, dynamic>{};
      if (term.isNotEmpty) {
        queryParams['searchTerm'] = term;
      }
      if (selectedTagIndex.value > 0 && selectedTagIndex.value < tags.length) {
        final tag = tags[selectedTagIndex.value];
        queryParams['subcategory'] = tag.toUpperCase().replaceAll(' ', '_');
      }

      // 1. Fetch from /food/recipe/LUNCH or /foods/recipe/LUNCH
      var response = await NetworkCaller.getRequest(
        '${Urls.foodRecipe}/LUNCH',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );
      if (!response.isSuccess) {
        response = await NetworkCaller.getRequest(
          '${Urls.foodRecipes}/LUNCH',
          queryParameters: queryParams.isNotEmpty ? queryParams : null,
        );
      }

      List<Map<String, dynamic>> parsedList = [];
      if (response.isSuccess && response.responseData != null) {
        parsedList = _parseRecipeItems(response.responseData);
      }

      // 2. If empty, check /foods?category=LUNCH
      if (parsedList.isEmpty) {
        final fallbackParams = <String, dynamic>{'category': 'LUNCH'};
        if (term.isNotEmpty) {
          fallbackParams['searchTerm'] = term;
        }
        final foodsResponse = await NetworkCaller.getRequest(
          Urls.foods,
          queryParameters: fallbackParams,
        );
        if (foodsResponse.isSuccess && foodsResponse.responseData != null) {
          parsedList = _parseRecipeItems(foodsResponse.responseData);
        }
      }

      recipes.assignAll(parsedList);
    } catch (e) {
      debugPrint('Error fetching lunch recipes: $e');
      recipes.clear();
    } finally {
      isLoading.value = false;
    }
  }

  List<Map<String, dynamic>> _parseRecipeItems(dynamic rawResponse) {
    try {
      dynamic rawData;
      if (rawResponse is Map) {
        rawData = rawResponse['data'];
        if (rawData is Map && rawData['data'] is List) {
          rawData = rawData['data'];
        }
      }
      if (rawData is List) {
        return rawData.map<Map<String, dynamic>>((item) {
          final map = item as Map<String, dynamic>;
          List<String> imgList = [];
          if (map['images'] is List) {
            imgList = (map['images'] as List)
                .map((e) => e?.toString() ?? '')
                .where((e) => e.isNotEmpty)
                .toList();
          }

          final subcategory = map['subcategory']?.toString() ?? '';
          List<String> tagsList = [];
          if (subcategory.isNotEmpty) {
            tagsList.add(subcategory.capitalizeFirst ?? subcategory);
          }
          if (tagsList.isEmpty) {
            tagsList = ['Quick', 'Hearty'];
          }

          return {
            'id': map['id']?.toString() ?? map['_id']?.toString() ?? '',
            'imagePath': imgList.isNotEmpty
                ? imgList.first
                : AppAssets.homeLunchCardImage,
            'tags': tagsList,
            'title': map['name']?.toString() ?? 'Recipe',
            'time': map['preparationTime']?.toString() ?? '20 min',
            'calories': map['calories']?.toString() ?? '420 kcal',
            'rating': (map['rating'] as num?)?.toDouble() ?? 4.8,
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('Error parsing lunch recipe items: $e');
    }
    return [];
  }

  List<Map<String, dynamic>> get filteredRecipes {
    if (selectedTagIndex.value == 0) return recipes;
    final selectedTag = tags[selectedTagIndex.value].toLowerCase();
    return recipes.where((recipe) {
      final recipeTags = (recipe['tags'] as List)
          .map((t) => t.toString().toLowerCase())
          .toList();
      return recipeTags.any((t) => t.contains(selectedTag) || selectedTag.contains(t));
    }).toList();
  }

  void onTagSelected(int index) {
    selectedTagIndex.value = index;
    fetchRecipes(searchTerm: searchQuery.value);
  }
}
