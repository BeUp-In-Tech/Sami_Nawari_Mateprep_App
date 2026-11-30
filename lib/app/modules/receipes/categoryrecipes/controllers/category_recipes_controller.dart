import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daily_meal_and_grocery_app/app/data/network/network.dart';
import 'package:daily_meal_and_grocery_app/app/data/network/url.dart';
import '../../../../../core/utils/app_assets.dart';

class CategoryConfig {
  final String category;
  final String pageTitle;
  final String searchHint;
  final List<String> tags;
  final String defaultImage;

  const CategoryConfig({
    required this.category,
    required this.pageTitle,
    required this.searchHint,
    required this.tags,
    required this.defaultImage,
  });

  static CategoryConfig fromCategory(String rawCategory) {
    final cat = rawCategory.trim().toUpperCase();
    switch (cat) {
      case 'BREAKFAST':
        return const CategoryConfig(
          category: 'BREAKFAST',
          pageTitle: 'Breakfast Recipes',
          searchHint: 'Search breakfast recipes...',
          tags: ['All', 'Healthy', 'Quick', 'Traditional', 'High Protein'],
          defaultImage: AppAssets.homeBreakfastCardImage,
        );
      case 'LUNCH':
        return const CategoryConfig(
          category: 'LUNCH',
          pageTitle: 'Lunch Recipes',
          searchHint: 'Search lunch recipes...',
          tags: ['All', 'Light', 'Quick', 'Hearty', 'Salads'],
          defaultImage: AppAssets.homeLunchCardImage,
        );
      case 'DINNER':
        return const CategoryConfig(
          category: 'DINNER',
          pageTitle: 'Dinner Recipes',
          searchHint: 'Search dinner recipes...',
          tags: ['All', 'Family', 'Quick', 'Special', 'Comfort'],
          defaultImage: AppAssets.homeDinnerCardImage,
        );
      case 'SNACKS':
        return const CategoryConfig(
          category: 'SNACKS',
          pageTitle: 'Snacks Recipes',
          searchHint: 'Search snacks recipes...',
          tags: ['All', 'Sweet', 'Savory', 'Quick', 'Healthy'],
          defaultImage: AppAssets.homeSnacksCardImage,
        );
      case 'DRINKS':
        return const CategoryConfig(
          category: 'DRINKS',
          pageTitle: 'Drinks Recipes',
          searchHint: 'Search drinks recipes...',
          tags: ['All', 'Healthy', 'Quick', 'Special', 'Sweet'],
          defaultImage: AppAssets.homeRecipeCardImage1,
        );
      case 'SMOOTHIES':
        return const CategoryConfig(
          category: 'SMOOTHIES',
          pageTitle: 'Smoothies Recipes',
          searchHint: 'Search smoothies recipes...',
          tags: ['All', 'Healthy', 'Quick', 'High Protein', 'Sweet'],
          defaultImage: AppAssets.homeRecipeCardImage2,
        );
      case 'DESSERT':
        return const CategoryConfig(
          category: 'DESSERT',
          pageTitle: 'Dessert Recipes',
          searchHint: 'Search dessert recipes...',
          tags: ['All', 'Sweet', 'Special', 'Comfort', 'Traditional'],
          defaultImage: AppAssets.homeRecipeCardImage3,
        );
      case 'SANDWICH':
        return const CategoryConfig(
          category: 'SANDWICH',
          pageTitle: 'Sandwich Recipes',
          searchHint: 'Search sandwich recipes...',
          tags: ['All', 'Quick', 'Healthy', 'Light', 'High Protein'],
          defaultImage: AppAssets.homeLunchCardImage,
        );
      default:
        final formatted = cat.isEmpty
            ? 'Food'
            : (cat[0] + cat.substring(1).toLowerCase());
        return CategoryConfig(
          category: cat,
          pageTitle: '$formatted Recipes',
          searchHint: 'Search $formatted recipes...',
          tags: const ['All', 'Quick', 'Healthy', 'Special'],
          defaultImage: AppAssets.homeRecipeCardImage1,
        );
    }
  }
}

class CategoryRecipesController extends GetxController {
  late final CategoryConfig config;

  final isLoading = true.obs;
  final selectedTagIndex = 0.obs;

  final searchController = TextEditingController();
  final searchQuery = ''.obs;
  Timer? _debounceTimer;

  final RxList<Map<String, dynamic>> recipes = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    String cat = '';
    if (args is Map && args['category'] != null) {
      cat = args['category'].toString();
    } else if (args is String && args.isNotEmpty) {
      cat = args;
    }

    if (cat.isEmpty) {
      final currentRoute = Get.currentRoute.toLowerCase();
      if (currentRoute.contains('breakfast')) {
        cat = 'BREAKFAST';
      } else if (currentRoute.contains('lunch')) {
        cat = 'LUNCH';
      } else if (currentRoute.contains('dinner')) {
        cat = 'DINNER';
      } else if (currentRoute.contains('snack')) {
        cat = 'SNACKS';
      } else if (currentRoute.contains('drink')) {
        cat = 'DRINKS';
      } else if (currentRoute.contains('smoothie')) {
        cat = 'SMOOTHIES';
      } else if (currentRoute.contains('dessert')) {
        cat = 'DESSERT';
      } else if (currentRoute.contains('sandwich')) {
        cat = 'SANDWICH';
      } else {
        cat = 'BREAKFAST';
      }
    }

    config = CategoryConfig.fromCategory(cat);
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

  void onTagSelected(int index) {
    selectedTagIndex.value = index;
    fetchRecipes(searchTerm: searchQuery.value);
  }

  /// Fetches recipes from backend API for this category
  Future<void> fetchRecipes({String? searchTerm}) async {
    isLoading.value = true;
    try {
      final term = searchTerm ?? searchQuery.value;
      final queryParams = <String, dynamic>{};
      if (term.isNotEmpty) {
        queryParams['searchTerm'] = term;
      }
      if (selectedTagIndex.value > 0 && selectedTagIndex.value < config.tags.length) {
        final tag = config.tags[selectedTagIndex.value];
        queryParams['subcategory'] = tag.toUpperCase().replaceAll(' ', '_');
      }

      // 1. Fetch from /food/recipe/:category or /foods/recipe/:category
      var response = await NetworkCaller.getRequest(
        '${Urls.foodRecipe}/${config.category}',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );
      if (!response.isSuccess) {
        response = await NetworkCaller.getRequest(
          '${Urls.foodRecipes}/${config.category}',
          queryParameters: queryParams.isNotEmpty ? queryParams : null,
        );
      }

      List<Map<String, dynamic>> parsedList = [];
      if (response.isSuccess && response.responseData != null) {
        parsedList = _parseRecipeItems(response.responseData);
      }

      // 2. Fallback to /food or /foods?category=:category
      if (parsedList.isEmpty) {
        final fallbackParams = <String, dynamic>{'category': config.category};
        if (term.isNotEmpty) {
          fallbackParams['searchTerm'] = term;
        }
        if (selectedTagIndex.value > 0 && selectedTagIndex.value < config.tags.length) {
          final tag = config.tags[selectedTagIndex.value];
          fallbackParams['subcategory'] = tag.toUpperCase().replaceAll(' ', '_');
        }
        var foodsResponse = await NetworkCaller.getRequest(
          '/food',
          queryParameters: fallbackParams,
        );
        if (!foodsResponse.isSuccess) {
          foodsResponse = await NetworkCaller.getRequest(
            Urls.foods,
            queryParameters: fallbackParams,
          );
        }
        if (foodsResponse.isSuccess && foodsResponse.responseData != null) {
          parsedList = _parseRecipeItems(foodsResponse.responseData);
        }
      }

      recipes.assignAll(parsedList);
    } catch (e) {
      debugPrint('Error fetching ${config.category} recipes: $e');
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
            tagsList = ['Quick'];
          }

          return {
            'id': map['id']?.toString() ?? map['_id']?.toString() ?? '',
            'imagePath': imgList.isNotEmpty
                ? imgList.first
                : config.defaultImage,
            'tags': tagsList,
            'title': map['name']?.toString() ?? 'Recipe',
            'time': map['preparationTime']?.toString() ?? '15 min',
            'calories': map['calories']?.toString() ?? '380 kcal',
            'rating': (map['rating'] as num?)?.toDouble() ?? 4.8,
            ...map,
          };
        }).toList();
      }
    } catch (e) {
      debugPrint('Error parsing recipe items: $e');
    }
    return [];
  }

  List<Map<String, dynamic>> get filteredRecipes {
    if (selectedTagIndex.value == 0) return recipes;
    final selectedTag = config.tags[selectedTagIndex.value].toLowerCase().replaceAll('_', ' ');
    return recipes.where((recipe) {
      final recipeTags = (recipe['tags'] as List)
          .map((t) => t.toString().toLowerCase().replaceAll('_', ' '))
          .toList();
      return recipeTags.any((t) => t.contains(selectedTag) || selectedTag.contains(t));
    }).toList();
  }
}
